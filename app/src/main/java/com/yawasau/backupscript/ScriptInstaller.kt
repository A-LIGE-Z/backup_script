package com.yawasau.backupscript

import android.content.Context
import java.io.File

class ScriptInstaller(private val context: Context) {
    val scriptDir: File = File(context.filesDir, "backup_script")
    private val configFile: File = File(scriptDir, "backup_settings.conf")

    fun installOrUpdateAssets() {
        if (!scriptDir.exists()) scriptDir.mkdirs()
        copyAssetTree("backup_script", scriptDir)
        val start = File(scriptDir, "start.sh")
        if (start.exists()) start.setExecutable(true, false)
        if (!configFile.exists()) {
            configFile.writeText(NativeBridge.safeDefaultConfig())
        }
    }

    fun readConfig(): String {
        if (!configFile.exists()) configFile.writeText(NativeBridge.safeDefaultConfig())
        return configFile.readText()
    }

    fun saveConfig(value: String) {
        if (!scriptDir.exists()) scriptDir.mkdirs()
        configFile.writeText(value)
    }

    private fun copyAssetTree(assetPath: String, target: File) {
        val children = context.assets.list(assetPath).orEmpty()
        if (children.isEmpty()) {
            if (target.name == "backup_settings.conf" && target.exists()) return
            target.parentFile?.mkdirs()
            context.assets.open(assetPath).use { input ->
                target.outputStream().use { output -> input.copyTo(output) }
            }
            return
        }

        if (!target.exists()) target.mkdirs()
        children.forEach { child ->
            copyAssetTree("$assetPath/$child", File(target, child))
        }
    }
}
