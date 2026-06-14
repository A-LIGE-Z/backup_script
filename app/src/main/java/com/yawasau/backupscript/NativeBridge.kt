package com.yawasau.backupscript

object NativeBridge {
    private val nativeReady: Boolean = runCatching {
        System.loadLibrary("backup_native")
    }.isSuccess

    external fun defaultConfig(): String
    external fun buildCommand(scriptDir: String, mode: String): String
    external fun describeMode(mode: String): String

    fun safeDefaultConfig(): String = if (nativeReady) {
        defaultConfig()
    } else {
        """
        # backup_settings.conf
        BACKUP_DIR="/sdcard/BackupScript"
        ENABLE_APP_DATA=true
        ENABLE_OBB=true
        ENABLE_PERMISSIONS=true
        ENABLE_SSAID=true
        ENABLE_WIFI=false
        REMOTE_TYPE="none"
        REMOTE_URL=""
        """.trimIndent()
    }

    fun safeBuildCommand(scriptDir: String, mode: String): String = if (nativeReady) {
        buildCommand(scriptDir, mode)
    } else {
        val action = when (mode) {
            "restore" -> "restore"
            "check" -> "check"
            else -> "backup"
        }
        "cd '${scriptDir.replace("'", "'\"'\"'")}' && export BACKUP_APP_ANDROID=1 && sh ./start.sh $action"
    }

    fun safeDescribeMode(mode: String): String = if (nativeReady) {
        describeMode(mode)
    } else {
        when (mode) {
            "restore" -> "Restore app data, permissions, SSAID, OBB and optional remote payloads."
            "check" -> "Check root shell access and script availability."
            else -> "Backup selected Android app data using the bundled root shell script."
        }
    }
}
