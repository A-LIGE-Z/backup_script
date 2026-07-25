package com.aligez.speed_backup

import java.io.File
import java.util.concurrent.TimeUnit

object RootShell {
    private enum class SuInvocation {
        FLAG_C,
        USER_ARGUMENT,
    }

    private data class ProbeResult(
        val started: Boolean,
        val isRoot: Boolean,
    )

    private val backupIdPattern = Regex("^Backup_(zstd|tar)_[0-9]+[A-Za-z0-9._-]*$")

    @Volatile
    private var suInvocation: SuInvocation? = null

    fun checkStatus(): String = try {
        val flagProbe = probe(SuInvocation.FLAG_C)
        if (flagProbe.isRoot) {
            suInvocation = SuInvocation.FLAG_C
            return "granted"
        }

        // AOSP/Google API emulator images expose toybox su, whose syntax is
        // `su 0 sh -c ...` rather than the Magisk-compatible `su -c ...`.
        // Supporting both forms keeps the app usable on rooted devices and
        // on the rootable API 35-37 test images.
        val userProbe = probe(SuInvocation.USER_ARGUMENT)
        if (userProbe.isRoot) {
            suInvocation = SuInvocation.USER_ARGUMENT
            return "granted"
        }

        if (!flagProbe.started && !userProbe.started) "unavailable" else "denied"
    } catch (_: Exception) {
        "unavailable"
    }

    fun listThirdPartyPackages(): List<String> {
        val process = start("pm list packages -3")
        val lines = process.readOutput("Unable to query installed applications")
        return lines
            .asSequence()
            .filter { it.startsWith("package:") }
            .map { it.removePrefix("package:").trim() }
            .filter { it.isNotEmpty() }
            .distinct()
            .sorted()
            .toList()
    }

    fun listBackups(outputPath: String): List<String> {
        val root = shellQuote(outputPath)
        val command = "for d in $root/Backup_*; do " +
            "[ -d \"\$d\" ] && [ -f \"\$d/restore_settings.conf\" ] && " +
            "[ -f \"\$d/tools/tools.sh\" ] && [ -f \"\$d/appList.txt\" ] && basename \"\$d\"; done"
        val process = start(command)
        val lines = process.readOutput("Unable to scan backup directories")
        return lines.filter(backupIdPattern::matches).distinct().sortedDescending()
    }

    fun validBackupId(value: String): Boolean = backupIdPattern.matches(value)

    fun start(command: String, workingDirectory: File? = null): Process {
        val invocation = suInvocation ?: run {
            checkStatus()
            suInvocation ?: SuInvocation.FLAG_C
        }
        return processBuilder(invocation, command)
            .apply {
                if (workingDirectory != null) directory(workingDirectory)
            }
            .redirectErrorStream(true)
            .start()
    }

    private fun probe(invocation: SuInvocation): ProbeResult = try {
        val process = processBuilder(invocation, "id")
            .redirectErrorStream(true)
            .start()
        val finished = process.waitFor(10, TimeUnit.SECONDS)
        if (!finished) {
            process.destroyForcibly()
            ProbeResult(started = true, isRoot = false)
        } else {
            val output = process.inputStream.bufferedReader().use { it.readText() }
            ProbeResult(
                started = true,
                isRoot = process.exitValue() == 0 && output.contains("uid=0"),
            )
        }
    } catch (_: Exception) {
        ProbeResult(started = false, isRoot = false)
    }

    private fun processBuilder(invocation: SuInvocation, command: String): ProcessBuilder =
        when (invocation) {
            SuInvocation.FLAG_C -> ProcessBuilder("su", "-c", command)
            SuInvocation.USER_ARGUMENT -> ProcessBuilder("su", "0", "sh", "-c", command)
        }

    private fun Process.readOutput(failureMessage: String): List<String> {
        val lines = inputStream.bufferedReader().use { it.readLines() }
        val finished = waitFor(30, TimeUnit.SECONDS)
        if (!finished) {
            destroyForcibly()
            error("$failureMessage timed out")
        }
        if (exitValue() != 0) {
            val detail = lines.takeLast(8).joinToString(" | ").take(800)
            error(
                if (detail.isEmpty()) "$failureMessage (exit ${exitValue()})"
                else "$failureMessage (exit ${exitValue()}): $detail",
            )
        }
        return lines
    }

    private fun shellQuote(value: String): String = "'${value.replace("'", "'\\''")}'"
}
