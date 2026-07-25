package com.aligez.speed_backup

import android.content.Context
import org.json.JSONObject

object TaskStateStore {
    private const val FILE_NAME = "speed_backup_task"
    private const val KEY_SNAPSHOT = "snapshot"

    @Synchronized
    fun save(context: Context, event: Map<String, Any?>) {
        val type = event["event"] as? String ?: return
        if (type !in PERSISTED_EVENTS) return
        val snapshot = JSONObject().apply {
            put("event", type)
            put("command", event["command"] as? String ?: "")
            put("message", event["message"] as? String ?: "")
            (event["progress"] as? Number)?.let { put("progress", it.toDouble()) }
            put("updatedAt", System.currentTimeMillis())
        }
        context.getSharedPreferences(FILE_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_SNAPSHOT, snapshot.toString())
            .apply()
    }

    @Synchronized
    fun snapshot(context: Context, serviceRunning: Boolean): Map<String, Any?> {
        val raw = context.getSharedPreferences(FILE_NAME, Context.MODE_PRIVATE)
            .getString(KEY_SNAPSHOT, null)
            ?: return emptyMap()
        return runCatching {
            val value = JSONObject(raw)
            val type = value.optString("event", "idle")
            if (type in ACTIVE_EVENTS && !serviceRunning) {
                val interrupted = mapOf(
                    "event" to "failed",
                    "command" to value.optString("command", ""),
                    "message" to "上次任务已中断，可以重新开始",
                )
                save(context, interrupted)
                interrupted
            } else {
                buildMap<String, Any?> {
                    put("event", type)
                    put("command", value.optString("command", ""))
                    put("message", value.optString("message", ""))
                    if (value.has("progress")) put("progress", value.optDouble("progress"))
                    put("updatedAt", value.optLong("updatedAt", 0L))
                }
            }
        }.getOrElse { emptyMap() }
    }

    private val ACTIVE_EVENTS = setOf("queued", "started", "progress")
    private val PERSISTED_EVENTS = ACTIVE_EVENTS + setOf(
        "completed",
        "failed",
        "cancelled",
    )
}
