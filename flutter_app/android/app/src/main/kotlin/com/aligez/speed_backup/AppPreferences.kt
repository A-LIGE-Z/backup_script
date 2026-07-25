package com.aligez.speed_backup

import android.content.Context
import java.io.File

object AppPreferences {
    const val DEFAULT_OUTPUT_PATH = "/storage/emulated/0/SpeedBackup"

    private const val FILE_NAME = "speed_backup"
    private const val KEY_OUTPUT_PATH = "output_path"
    private const val KEY_OUTPUT_TREE_URI = "output_tree_uri"

    data class EngineSettings(
        val backupMode: Boolean,
        val userData: Boolean,
        val obbData: Boolean,
        val media: Boolean,
        val recoveryMode: Boolean,
        val mediaRecovery: Boolean,
        val ignoreRunning: Boolean,
    )

    fun outputPath(context: Context): String = preferences(context)
        .getString(KEY_OUTPUT_PATH, DEFAULT_OUTPUT_PATH)
        ?.takeIf { it.startsWith("/storage/") }
        ?: DEFAULT_OUTPUT_PATH

    fun saveOutputDirectory(context: Context, path: String, treeUri: String) {
        preferences(context).edit()
            .putString(KEY_OUTPUT_PATH, path)
            .putString(KEY_OUTPUT_TREE_URI, treeUri)
            .apply()
    }

    fun engineSettings(context: Context): EngineSettings {
        val prefs = preferences(context)
        return EngineSettings(
            backupMode = prefs.getBoolean("backup_mode", true),
            userData = prefs.getBoolean("backup_user_data", true),
            obbData = prefs.getBoolean("backup_obb_data", true),
            media = prefs.getBoolean("backup_media", false),
            recoveryMode = prefs.getBoolean("recovery_mode", false),
            mediaRecovery = prefs.getBoolean("media_recovery", false),
            ignoreRunning = prefs.getBoolean("ignore_running", false),
        )
    }

    fun saveEngineSettings(context: Context, values: Map<String, Any?>) {
        preferences(context).edit()
            .putBoolean("backup_mode", values["backupMode"] as? Boolean ?: true)
            .putBoolean("backup_user_data", values["userData"] as? Boolean ?: true)
            .putBoolean("backup_obb_data", values["obbData"] as? Boolean ?: true)
            .putBoolean("backup_media", values["media"] as? Boolean ?: false)
            .putBoolean("recovery_mode", values["recoveryMode"] as? Boolean ?: false)
            .putBoolean("media_recovery", values["mediaRecovery"] as? Boolean ?: false)
            .putBoolean("ignore_running", values["ignoreRunning"] as? Boolean ?: false)
            .apply()
    }

    fun publicEngineSettings(context: Context): Map<String, Any?> {
        val s = engineSettings(context)
        return mapOf(
            "backupMode" to s.backupMode,
            "userData" to s.userData,
            "obbData" to s.obbData,
            "media" to s.media,
            "recoveryMode" to s.recoveryMode,
            "mediaRecovery" to s.mediaRecovery,
            "ignoreRunning" to s.ignoreRunning,
        )
    }

    fun materializeEngineSettings(context: Context, configFile: File) {
        val s = engineSettings(context)
        var text = configFile.readText()
        text = setLine(text, "Backup_Mode", if (s.backupMode) "1" else "0")
        text = setLine(text, "Backup_user_data", if (s.userData) "1" else "0")
        text = setLine(text, "Backup_obb_data", if (s.obbData) "1" else "0")
        text = setLine(text, "backup_media", if (s.media) "1" else "0")
        text = setLine(text, "recovery_mode", if (s.recoveryMode) "1" else "0")
        text = setLine(text, "media_recovery", if (s.mediaRecovery) "1" else "0")
        text = setLine(text, "Background_apps_ignore", if (s.ignoreRunning) "1" else "0")
        configFile.writeText(text)
    }

    private fun setLine(text: String, key: String, value: String): String {
        val line = "$key=$value"
        val pattern = Regex("(?m)^${Regex.escape(key)}=.*$")
        return if (pattern.containsMatchIn(text)) text.replace(pattern, line) else "$text\n$line\n"
    }

    private fun preferences(context: Context) = context.getSharedPreferences(
        FILE_NAME,
        Context.MODE_PRIVATE,
    )
}
