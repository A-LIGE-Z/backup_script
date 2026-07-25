package com.aligez.speed_backup

import java.util.ArrayDeque
import java.util.concurrent.CopyOnWriteArraySet

object TaskEventBus {
    private const val MAX_HISTORY = 100
    private val listeners = CopyOnWriteArraySet<(Map<String, Any?>) -> Unit>()
    private val history = ArrayDeque<Map<String, Any?>>()

    @Synchronized
    fun emit(event: Map<String, Any?>) {
        history.addLast(event)
        while (history.size > MAX_HISTORY) history.removeFirst()
        listeners.forEach { listener -> listener(event) }
    }

    @Synchronized
    fun addListener(listener: (Map<String, Any?>) -> Unit) {
        listeners.add(listener)
        history.forEach(listener)
    }

    fun removeListener(listener: (Map<String, Any?>) -> Unit) {
        listeners.remove(listener)
    }
}
