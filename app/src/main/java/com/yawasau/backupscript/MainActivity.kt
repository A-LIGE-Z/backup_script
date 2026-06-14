package com.yawasau.backupscript

import android.app.Activity
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import java.util.concurrent.Executors

class MainActivity : Activity() {
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private lateinit var installer: ScriptInstaller
    private lateinit var configEditor: EditText
    private lateinit var logView: TextView
    private lateinit var statusView: TextView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        installer = ScriptInstaller(this)
        installer.installOrUpdateAssets()
        setContentView(buildUi())
        configEditor.setText(installer.readConfig())
        appendLog("Script directory: ${installer.scriptDir.absolutePath}")
    }

    private fun buildUi(): View {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(28, 24, 28, 24)
            setBackgroundColor(0xFFF6F7F9.toInt())
        }

        root.addView(TextView(this).apply {
            text = "Backup Script"
            textSize = 24f
            setTextColor(0xFF172033.toInt())
        })

        statusView = TextView(this).apply {
            text = NativeBridge.safeDescribeMode("backup")
            textSize = 14f
            setTextColor(0xFF516070.toInt())
            setPadding(0, 10, 0, 18)
        }
        root.addView(statusView)

        val buttons = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        buttons.addView(actionButton("Check", "check"))
        buttons.addView(actionButton("Backup", "backup"))
        buttons.addView(actionButton("Restore", "restore"))
        root.addView(buttons)

        root.addView(TextView(this).apply {
            text = "backup_settings.conf"
            textSize = 16f
            setTextColor(0xFF172033.toInt())
            setPadding(0, 22, 0, 8)
        })

        configEditor = EditText(this).apply {
            minLines = 9
            gravity = Gravity.TOP or Gravity.START
            textSize = 13f
            setHorizontallyScrolling(true)
            setTextColor(0xFF111827.toInt())
            setBackgroundColor(0xFFFFFFFF.toInt())
            setPadding(16, 12, 16, 12)
        }
        root.addView(configEditor, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            0,
            1.1f
        ))

        val save = Button(this).apply {
            text = "Save Config"
            setOnClickListener {
                installer.saveConfig(configEditor.text.toString())
                appendLog("Saved config.")
            }
        }
        root.addView(save)

        root.addView(TextView(this).apply {
            text = "Log"
            textSize = 16f
            setTextColor(0xFF172033.toInt())
            setPadding(0, 14, 0, 8)
        })

        logView = TextView(this).apply {
            textSize = 12f
            setTextColor(0xFF111827.toInt())
            setBackgroundColor(0xFFFFFFFF.toInt())
            setPadding(16, 12, 16, 12)
        }
        root.addView(ScrollView(this).apply { addView(logView) }, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            0,
            1f
        ))

        return root
    }

    private fun actionButton(label: String, mode: String): Button {
        return Button(this).apply {
            text = label
            setOnClickListener { runMode(mode) }
        }
    }

    private fun runMode(mode: String) {
        installer.saveConfig(configEditor.text.toString())
        statusView.text = NativeBridge.safeDescribeMode(mode)
        val command = NativeBridge.safeBuildCommand(installer.scriptDir.absolutePath, mode)
        appendLog("$ $command")
        executor.execute {
            val result = runCatching { RootShell.run(command) }
                .getOrElse { ShellResult(-1, it.stackTraceToString()) }
            mainHandler.post {
                appendLog(result.output.ifBlank { "(no output)" })
                appendLog("Exit code: ${result.exitCode}")
            }
        }
    }

    private fun appendLog(value: String) {
        logView.append(value.trimEnd() + "\n")
    }

    override fun onDestroy() {
        executor.shutdownNow()
        super.onDestroy()
    }
}
