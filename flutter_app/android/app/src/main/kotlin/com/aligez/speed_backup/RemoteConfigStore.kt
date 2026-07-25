package com.aligez.speed_backup

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

object RemoteConfigStore {
    private const val PREFS = "speed_backup_remote"
    private const val KEY_ALIAS = "speed_backup_remote_credentials"

    data class Config(
        val type: String,
        val url: String,
        val username: String,
        val password: String,
        val stream: Boolean,
        val keepLocal: Boolean,
    )

    fun publicConfig(context: Context): Map<String, Any?> {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val type = prefs.getString("type", "").orEmpty()
        return mapOf(
            "type" to type,
            "url" to prefs.getString("url", ""),
            "username" to prefs.getString("username", ""),
            "hasPassword" to !prefs.getString("password", "").isNullOrEmpty(),
            "stream" to (type.isNotEmpty() && prefs.getBoolean("stream", true)),
            "keepLocal" to prefs.getBoolean("keep_local", false),
        )
    }

    fun save(
        context: Context,
        type: String,
        url: String,
        username: String,
        password: String?,
        stream: Boolean,
        keepLocal: Boolean,
    ) {
        require(type in setOf("", "webdav", "smb")) { "Unsupported remote type" }
        require(url.length <= 2048 && username.length <= 256) { "Remote value is too long" }
        require(url.none { it == '\n' || it == '\r' } && username.none { it == '\n' || it == '\r' }) {
            "Remote values cannot contain line breaks"
        }
        if (type == "webdav") require(url.startsWith("https://") || url.startsWith("http://")) {
            "WebDAV address must start with https:// or http://"
        }
        if (type == "smb") require(url.startsWith("smb://")) {
            "SMB address must start with smb://"
        }
        val editor = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString("type", type)
            .putString("url", url.trimEnd('/'))
            .putString("username", username)
            .putBoolean("stream", stream)
            .putBoolean("keep_local", keepLocal)
        if (password != null) {
            require(password.length <= 1024 && password.none { it == '\n' || it == '\r' }) {
                "Password is invalid"
            }
            editor.putString("password", encrypt(password))
        }
        editor.apply()
    }

    fun materialize(context: Context, engineDir: File) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val type = prefs.getString("type", "").orEmpty()
        val url = prefs.getString("url", "").orEmpty()
        val username = prefs.getString("username", "").orEmpty()
        val password = decrypt(prefs.getString("password", "").orEmpty())
        val config = File(engineDir, "backup_settings.conf")
        var text = config.readText()
        text = setLine(text, "remote_type", type)
        // An empty remote type is an explicit local-only mode. Do not leave
        // the engine's streaming flag enabled when no remote endpoint exists.
        val effectiveStream = type.isNotEmpty() && prefs.getBoolean("stream", true)
        text = setLine(text, "remote_stream", if (effectiveStream) "1" else "0")
        text = setLine(text, "remote_keep_local", if (prefs.getBoolean("keep_local", false)) "1" else "0")
        val prefix = if (type == "smb") "smb" else "webdav"
        text = setLine(text, "${prefix}_url", url)
        text = setLine(text, "${prefix}_remote_user", username)
        text = setLine(text, "${prefix}_remote_pass", password)
        config.writeText(text)
    }

    fun clearMaterializedPassword(engineDir: File) {
        val config = File(engineDir, "backup_settings.conf")
        if (!config.isFile) return
        var text = config.readText()
        text = setLine(text, "smb_remote_pass", "")
        text = setLine(text, "webdav_remote_pass", "")
        config.writeText(text)
    }

    private fun setLine(text: String, key: String, value: String): String {
        val line = "$key=${shellQuote(value)}"
        val pattern = Regex("(?m)^${Regex.escape(key)}=.*$")
        return if (pattern.containsMatchIn(text)) text.replace(pattern, line) else "$text\n$line\n"
    }

    private fun shellQuote(value: String): String = "'${value.replace("'", "'\\''")}'"

    private fun encrypt(value: String): String {
        if (value.isEmpty()) return ""
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, secretKey())
        val payload = cipher.iv + cipher.doFinal(value.toByteArray(Charsets.UTF_8))
        return Base64.encodeToString(payload, Base64.NO_WRAP)
    }

    private fun decrypt(value: String): String {
        if (value.isEmpty()) return ""
        return runCatching {
            val payload = Base64.decode(value, Base64.NO_WRAP)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(
                Cipher.DECRYPT_MODE,
                secretKey(),
                GCMParameterSpec(128, payload.copyOfRange(0, 12)),
            )
            String(cipher.doFinal(payload.copyOfRange(12, payload.size)), Charsets.UTF_8)
        }.getOrDefault("")
    }

    private fun secretKey(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(KEY_ALIAS, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        generator.init(
            KeyGenParameterSpec.Builder(
                KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build(),
        )
        return generator.generateKey()
    }
}
