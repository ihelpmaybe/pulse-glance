package com.ihelpmaybe.pulseglance

import android.content.Context

/**
 * On-device watchlist. Defaults to premier Pulse coins (HEX, PLS, PLSX, INC, PRVX).
 * Phone edits are source of truth for the watch face when the Wear app is paired.
 */
object WatchlistStore {
    private const val PREFS = "pulse_glance"
    private const val KEY = "watchlist_v2"
    const val MAX = 8

    fun load(context: Context): List<WatchItem> {
        val raw = prefs(context).getString(KEY, null) ?: return WatchItem.DEFAULTS
        return runCatching { WatchlistWire.decodeJson(raw) }.getOrDefault(WatchItem.DEFAULTS)
            .ifEmpty { WatchItem.DEFAULTS }
    }

    fun save(context: Context, items: List<WatchItem>) {
        val trimmed = items.distinctBy { it.key }.take(MAX)
        val encoded = WatchlistWire.encode(trimmed).toString(Charsets.UTF_8)
        prefs(context).edit().putString(KEY, encoded).apply()
    }

    fun add(context: Context, item: WatchItem): List<WatchItem> {
        val next = (load(context) + item).distinctBy { it.key }.take(MAX)
        save(context, next)
        return next
    }

    fun remove(context: Context, key: String): List<WatchItem> {
        val next = load(context).filterNot { it.key == key }
        save(context, next.ifEmpty { WatchItem.DEFAULTS })
        return load(context)
    }

    fun reset(context: Context): List<WatchItem> {
        save(context, WatchItem.DEFAULTS)
        return WatchItem.DEFAULTS
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
