package com.aligez.speed_backup

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.DocumentsContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val executor = Executors.newSingleThreadExecutor()
    private var eventListener: ((Map<String, Any?>) -> Unit)? = null
    private var directoryResult: MethodChannel.Result? = null
    private var notificationPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CONTROL_CHANNEL,
        ).setMethodCallHandler(::handleMethodCall)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL,
        ).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                    val listener: (Map<String, Any?>) -> Unit = { event ->
                        runOnUiThread { sink.success(event) }
                    }
                    eventListener = listener
                    TaskEventBus.addListener(listener)
                }

                override fun onCancel(arguments: Any?) {
                    eventListener?.let(TaskEventBus::removeListener)
                    eventListener = null
                }
            },
        )
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getEnvironment" -> executor.execute {
                val rootStatus = RootShell.checkStatus()
                val response = mapOf(
                    "sdkInt" to Build.VERSION.SDK_INT,
                    "supported" to (Build.VERSION.SDK_INT in 35..37),
                    "rootStatus" to rootStatus,
                    "engineVersion" to ENGINE_VERSION,
                    "outputPath" to AppPreferences.outputPath(this),
                )
                runOnUiThread { result.success(response) }
            }

            "getTaskSnapshot" -> executor.execute {
                val snapshot = TaskStateStore.snapshot(
                    this,
                    BackupTaskService.isTaskRunning(),
                )
                runOnUiThread { result.success(snapshot) }
            }

            "getRemoteConfig" -> result.success(RemoteConfigStore.publicConfig(this))

            "getEngineSettings" -> result.success(AppPreferences.publicEngineSettings(this))

            "saveEngineSettings" -> {
                AppPreferences.saveEngineSettings(this, call.arguments<Map<String, Any?>>() ?: emptyMap())
                result.success(null)
            }

            "saveRemoteConfig" -> executor.execute {
                try {
                    RemoteConfigStore.save(
                        this,
                        call.argument<String>("type").orEmpty(),
                        call.argument<String>("url").orEmpty(),
                        call.argument<String>("username").orEmpty(),
                        call.argument<String>("password"),
                        call.argument<Boolean>("stream") ?: true,
                        call.argument<Boolean>("keepLocal") ?: false,
                    )
                    runOnUiThread { result.success(null) }
                } catch (error: Exception) {
                    runOnUiThread { result.error("invalid_remote_config", error.message, null) }
                }
            }

            "listApps" -> executor.execute {
                try {
                    val packages = RootShell.listThirdPartyPackages()
                    val apps = packages.map { packageName ->
                        mapOf(
                            "packageName" to packageName,
                            "label" to appLabel(packageName),
                        )
                    }
                    runOnUiThread { result.success(apps) }
                } catch (error: Exception) {
                    runOnUiThread {
                        result.error("list_apps_failed", error.message, null)
                    }
                }
            }

            "listBackups" -> executor.execute {
                try {
                    val backups = RootShell.listBackups(AppPreferences.outputPath(this))
                    runOnUiThread { result.success(backups) }
                } catch (error: Exception) {
                    runOnUiThread { result.error("list_backups_failed", error.message, null) }
                }
            }

            "saveAppSelection" -> executor.execute {
                try {
                    val packages = call.argument<List<String>>("packages").orEmpty()
                    saveAppSelection(packages)
                    runOnUiThread { result.success(null) }
                } catch (error: Exception) {
                    runOnUiThread {
                        result.error("save_selection_failed", error.message, null)
                    }
                }
            }

            "pickBackupDirectory" -> pickBackupDirectory(result)

            "requestNotificationPermission" -> requestNotificationPermission(result)

            "startTask" -> {
                val command = call.argument<String>("command")
                if (command !in BackupTaskService.ALLOWED_COMMANDS) {
                    result.error("invalid_command", "Unsupported command", null)
                    return
                }
                val intent = Intent(this, BackupTaskService::class.java).apply {
                    action = BackupTaskService.ACTION_START
                    putExtra(BackupTaskService.EXTRA_COMMAND, command)
                    call.argument<String>("backupId")?.let {
                        if (!RootShell.validBackupId(it)) {
                            result.error("invalid_backup", "Invalid backup identifier", null)
                            return
                        }
                        putExtra(BackupTaskService.EXTRA_BACKUP_ID, it)
                    }
                }
                startForegroundService(intent)
                result.success(null)
            }

            "cancelTask" -> {
                val intent = Intent(this, BackupTaskService::class.java).apply {
                    action = BackupTaskService.ACTION_CANCEL
                }
                startService(intent)
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    private fun pickBackupDirectory(result: MethodChannel.Result) {
        if (directoryResult != null) {
            result.error("picker_active", "A directory picker is already active", null)
            return
        }
        directoryResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PREFIX_URI_PERMISSION,
            )
        }
        startActivityForResult(intent, REQUEST_DIRECTORY)
    }

    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        if (notificationPermissionResult != null) {
            result.error("permission_active", "A permission request is already active", null)
            return
        }
        notificationPermissionResult = result
        requestPermissions(
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQUEST_NOTIFICATION_PERMISSION,
        )
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_DIRECTORY) return
        val result = directoryResult ?: return
        directoryResult = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            val readGranted = data.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0
            val writeGranted = data.flags and Intent.FLAG_GRANT_WRITE_URI_PERMISSION != 0
            val flags = when {
                readGranted && writeGranted ->
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                readGranted -> Intent.FLAG_GRANT_READ_URI_PERMISSION
                writeGranted -> Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                else -> error("The selected directory did not grant storage access")
            }
            contentResolver.takePersistableUriPermission(uri, flags)
            val path = storagePathForTree(uri)
            AppPreferences.saveOutputDirectory(this, path, uri.toString())
            result.success(path)
        } catch (error: Exception) {
            result.error("invalid_directory", error.message, null)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_NOTIFICATION_PERMISSION) return
        notificationPermissionResult?.success(
            grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED,
        )
        notificationPermissionResult = null
    }

    private fun storagePathForTree(uri: android.net.Uri): String {
        require(uri.authority == "com.android.externalstorage.documents") {
            "Only Android storage directories are supported"
        }
        val documentId = DocumentsContract.getTreeDocumentId(uri)
        val parts = documentId.split(':', limit = 2)
        val volume = parts.first()
        val relative = parts.getOrElse(1) { "" }.trim('/')
        require(volume == "primary" || volume.matches(Regex("^[A-Fa-f0-9]{4}-[A-Fa-f0-9]{4}$"))) {
            "Unsupported storage volume"
        }
        val root = if (volume == "primary") "/storage/emulated/0" else "/storage/$volume"
        return if (relative.isEmpty()) root else "$root/$relative"
    }

    private fun saveAppSelection(packages: List<String>) {
        val validPackage = Regex("^[A-Za-z][A-Za-z0-9_]*(\\.[A-Za-z0-9_]+)+$")
        require(packages.isNotEmpty()) { "Select at least one application" }
        require(packages.all(validPackage::matches)) { "Invalid package name" }
        val engineDir = EngineInstaller(this).install()
        File(engineDir, "appList.txt").bufferedWriter().use { writer ->
            packages.distinct().sorted().forEach { packageName ->
                writer.append(packageName).append(' ').append(packageName)
                writer.newLine()
            }
        }
    }

    private fun appLabel(packageName: String): String = runCatching {
        val info = packageManager.getApplicationInfo(packageName, 0)
        packageManager.getApplicationLabel(info).toString()
    }.getOrDefault(packageName)

    override fun onDestroy() {
        directoryResult?.error("activity_destroyed", "Directory picker was closed", null)
        notificationPermissionResult?.error(
            "activity_destroyed",
            "Permission request was closed",
            null,
        )
        directoryResult = null
        notificationPermissionResult = null
        eventListener?.let(TaskEventBus::removeListener)
        executor.shutdownNow()
        super.onDestroy()
    }

    companion object {
        private const val CONTROL_CHANNEL = "com.aligez.speed_backup/control"
        private const val EVENT_CHANNEL = "com.aligez.speed_backup/events"
        private const val ENGINE_VERSION = "202607232022"
        private const val REQUEST_DIRECTORY = 4101
        private const val REQUEST_NOTIFICATION_PERMISSION = 4102
    }
}
