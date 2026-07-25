package com.aligez.speed_backup

import android.content.Context
import java.io.File

class EngineInstaller(private val context: Context) {
    @Synchronized
    fun install(): File {
        val destination = File(context.filesDir, "engine")
        val marker = File(destination, ".installed_version")
        val expectedVersion = context.packageManager
            .getPackageInfo(context.packageName, 0)
            .longVersionCode
            .let { "$it-$INSTALLER_FORMAT_VERSION" }
        if (!File(destination, "app_bridge.sh").isFile || marker.readTextOrEmpty() != expectedVersion) {
            destination.deleteRecursively()
            copyAssetTree("engine", destination)
            destination.walkTopDown().forEach { file ->
                if (file.isFile && (file.extension == "sh" || file.parentFile?.name == "tools")) {
                    file.setExecutable(true, true)
                }
            }
            marker.writeText(expectedVersion)
        }
        return destination
    }

    private fun copyAssetTree(assetPath: String, destination: File) {
        val children = context.assets.list(assetPath).orEmpty()
        if (children.isEmpty()) {
            destination.parentFile?.mkdirs()
            context.assets.open(assetPath).use { input ->
                val bytes = input.readBytes()
                if (isTextAsset(destination)) {
                    val normalized = bytes.toString(Charsets.UTF_8)
                        .replace("\r\n", "\n")
                        .replace('\r', '\n')
                    destination.writeText(normalized, Charsets.UTF_8)
                } else {
                    destination.writeBytes(bytes)
                }
            }
            return
        }
        destination.mkdirs()
        children.forEach { child ->
            copyAssetTree("$assetPath/$child", File(destination, child))
        }
    }

    private fun isTextAsset(file: File): Boolean =
        file.extension.lowercase() in TEXT_EXTENSIONS ||
            file.name in TEXT_ASSET_NAMES

    private fun File.readTextOrEmpty(): String = runCatching { readText() }.getOrDefault("")

    companion object {
        // Bump this whenever the asset-copy behavior changes so an installed
        // app refreshes its private engine even when the marketing version
        // code has not changed yet.
        private const val INSTALLER_FORMAT_VERSION = 3
        private val TEXT_EXTENSIONS = setOf("conf", "json", "sh")
        private val TEXT_ASSET_NAMES = setOf("Device_List")
    }
}
