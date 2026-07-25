package com.aligez.speed_backup

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.os.IBinder
import android.os.PowerManager
import org.json.JSONObject
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

class BackupTaskService : Service() {
    private val executor = Executors.newSingleThreadExecutor()
    private val cancelRequested = AtomicBoolean(false)
    @Volatile private var process: Process? = null
    @Volatile private var activeCommand: String = ""
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_CANCEL -> cancelCurrentTask(
                event = "cancelled",
                message = "任务已取消",
            )
            ACTION_START -> {
                val command = intent.getStringExtra(EXTRA_COMMAND).takeIf {
                    it in ALLOWED_COMMANDS
                }
                if (command == null) {
                    stopSelf(startId)
                    return START_NOT_STICKY
                }
                val backupId = intent.getStringExtra(EXTRA_BACKUP_ID)
                if (command == "restore" && (backupId == null || !RootShell.validBackupId(backupId))) {
                    stopSelf(startId)
                    return START_NOT_STICKY
                }
                if (!taskRunning.compareAndSet(false, true)) {
                    TaskEventBus.emit(
                        mapOf(
                            "event" to "rejected",
                            "command" to command,
                            "message" to "已有任务正在运行",
                        ),
                    )
                    return START_NOT_STICKY
                }
                cancelRequested.set(false)
                startForeground(NOTIFICATION_ID, notification("准备执行任务", true))
                activeCommand = command
                emitTaskEvent(
                    mapOf("event" to "queued", "command" to command, "message" to "任务已排队"),
                )
                executor.execute { runTask(command, backupId, startId) }
            }
        }
        return START_NOT_STICKY
    }

    private fun runTask(command: String, backupId: String?, startId: Int) {
        acquireWakeLock()
        var completedEventSeen = false
        var engineDir: File? = null
        try {
            engineDir = EngineInstaller(this).install()
            AppPreferences.materializeEngineSettings(
                this,
                File(engineDir, "backup_settings.conf"),
            )
            RemoteConfigStore.materialize(this, engineDir)
            val bridge = File(engineDir, "app_bridge.sh")
            check(bridge.isFile) { "Engine bridge is missing" }
            val shellCommand = buildString {
                append("SPEEDBACKUP_OUTPUT_PATH=")
                append(shellQuote(AppPreferences.outputPath(this@BackupTaskService)))
                append(' ')
                append(shellQuote(bridge.absolutePath))
                append(' ')
                append(shellQuote(command))
                if (backupId != null) {
                    append(' ')
                    append(shellQuote(backupId))
                }
            }
            process = RootShell.start(shellCommand, engineDir)
            emitTaskEvent(
                mapOf("event" to "started", "command" to command, "message" to "任务执行中"),
            )
            updateNotification("任务执行中")

            process!!.inputStream.bufferedReader().useLines { lines ->
                lines.forEach { line ->
                    if (line.startsWith(EVENT_PREFIX)) {
                        val event = parseBridgeEvent(line.removePrefix(EVENT_PREFIX), command)
                        if (event["event"] == "completed") completedEventSeen = true
                        emitTaskEvent(event)
                    } else if (line.isNotBlank()) {
                        emitTaskEvent(
                            mapOf("event" to "log", "command" to command, "message" to line),
                        )
                    }
                }
            }
            val exitCode = process!!.waitFor()
            if (cancelRequested.get()) {
                // Cancellation and timeout already emitted their terminal event.
            } else if (exitCode == 0 && completedEventSeen) {
                updateNotification("任务已完成", ongoing = false)
            } else {
                emitTaskEvent(
                    mapOf(
                        "event" to "failed",
                        "command" to command,
                        "message" to "任务失败，退出码 $exitCode",
                        "code" to exitCode,
                    ),
                )
                updateNotification("任务执行失败", ongoing = false)
            }
        } catch (error: Exception) {
            if (!cancelRequested.get()) {
                emitTaskEvent(
                    mapOf(
                        "event" to "failed",
                        "command" to command,
                        "message" to (error.message ?: "任务执行异常"),
                    ),
                )
                updateNotification("任务执行失败", ongoing = false)
            }
        } finally {
            engineDir?.let(RemoteConfigStore::clearMaterializedPassword)
            process = null
            activeCommand = ""
            taskRunning.set(false)
            cancelRequested.set(false)
            releaseWakeLock()
            stopSelf(startId)
        }
    }

    private fun cancelCurrentTask(event: String, message: String) {
        if (!taskRunning.get()) {
            stopSelf()
            return
        }
        cancelRequested.set(true)
        val command = activeCommand
        process?.let { runningProcess ->
            val processId = runCatching {
                Process::class.java.getMethod("pid").invoke(runningProcess) as Long
            }.getOrNull()
            if (processId != null) {
                runCatching {
                    RootShell.start("pkill -TERM -P $processId")
                        .waitFor()
                }
            }
            runningProcess.destroy()
            if (runningProcess.isAlive) runningProcess.destroyForcibly()
        }
        emitTaskEvent(
            mapOf("event" to event, "command" to command, "message" to message),
        )
        updateNotification(message, ongoing = false)
        stopSelf()
    }

    override fun onTimeout(startId: Int, fgsType: Int) {
        cancelCurrentTask(
            event = "failed",
            message = "任务超过 Android 前台服务时限，已安全停止",
        )
        stopSelf(startId)
    }

    private fun parseBridgeEvent(json: String, fallbackCommand: String): Map<String, Any?> =
        runCatching {
            val objectValue = JSONObject(json)
            buildMap {
                put("event", objectValue.optString("event", "log"))
                put("command", objectValue.optString("command", fallbackCommand))
                put("code", objectValue.optInt("code", 0))
                if (objectValue.has("message")) put("message", objectValue.optString("message"))
                if (objectValue.has("progress")) put("progress", objectValue.optDouble("progress"))
            }
        }.getOrElse {
            mapOf("event" to "log", "command" to fallbackCommand, "message" to json)
        }

    private fun emitTaskEvent(event: Map<String, Any?>) {
        TaskStateStore.save(this, event)
        TaskEventBus.emit(event)
    }

    private fun shellQuote(value: String): String = "'${value.replace("'", "'\\''")}'"

    private fun acquireWakeLock() {
        val manager = getSystemService(PowerManager::class.java)
        wakeLock = manager.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "$packageName:backup")
            .apply { acquire(6 * 60 * 60 * 1000L) }
    }

    private fun releaseWakeLock() {
        wakeLock?.takeIf { it.isHeld }?.release()
        wakeLock = null
    }

    private fun createNotificationChannel() {
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_ID,
                "备份任务",
                NotificationManager.IMPORTANCE_LOW,
            ).apply { description = "显示备份、恢复和校验任务状态" },
        )
    }

    private fun notification(text: String, ongoing: Boolean): Notification {
        val openIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val cancelIntent = PendingIntent.getService(
            this,
            1,
            Intent(this, BackupTaskService::class.java).setAction(ACTION_CANCEL),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.stat_sys_upload)
            .setContentTitle("SpeedBackup")
            .setContentText(text)
            .setContentIntent(openIntent)
            .setOngoing(ongoing)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_PROGRESS)
            .apply {
                if (ongoing) {
                    setProgress(0, 0, true)
                    addAction(Notification.Action.Builder(null, "停止", cancelIntent).build())
                }
            }
            .build()
    }

    private fun updateNotification(text: String, ongoing: Boolean = true) {
        getSystemService(NotificationManager::class.java)
            .notify(NOTIFICATION_ID, notification(text, ongoing))
    }

    override fun onDestroy() {
        process?.destroy()
        releaseWakeLock()
        executor.shutdownNow()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        private val taskRunning = AtomicBoolean(false)

        fun isTaskRunning(): Boolean = taskRunning.get()

        const val ACTION_START = "com.aligez.speed_backup.action.START"
        const val ACTION_CANCEL = "com.aligez.speed_backup.action.CANCEL"
        const val EXTRA_COMMAND = "command"
        const val EXTRA_BACKUP_ID = "backupId"
        val ALLOWED_COMMANDS = setOf(
            "backup",
            "backup-updated",
            "backup-media",
            "backup-wifi",
            "list-apps",
            "stats",
            "restore",
            "remote-test",
        )

        private const val CHANNEL_ID = "backup_tasks"
        private const val NOTIFICATION_ID = 2020
        private const val EVENT_PREFIX = "SB_EVENT\t"
    }
}
