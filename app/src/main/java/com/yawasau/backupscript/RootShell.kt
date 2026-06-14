package com.yawasau.backupscript

import java.io.BufferedReader
import java.io.InputStreamReader
import java.util.concurrent.TimeUnit

data class ShellResult(
    val exitCode: Int,
    val output: String,
)

object RootShell {
    fun run(command: String, timeoutSeconds: Long = 900): ShellResult {
        val process = ProcessBuilder("su", "-c", command)
            .redirectErrorStream(true)
            .start()

        val output = StringBuilder()
        BufferedReader(InputStreamReader(process.inputStream)).useLines { lines ->
            lines.forEach { output.appendLine(it) }
        }

        val finished = process.waitFor(timeoutSeconds, TimeUnit.SECONDS)
        if (!finished) {
            process.destroyForcibly()
            return ShellResult(-1, output.appendLine("Timed out after ${timeoutSeconds}s").toString())
        }

        return ShellResult(process.exitValue(), output.toString())
    }
}
