package com.ihelpmaybe.pulseglance

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant

/** Last successful glance on device — open feels instant; refresh updates in background. */
object GlanceCache {
    private const val PREFS = "pulse_glance"
    private const val KEY = "glance_cache_v1"
    /** Skip network on open when cache is newer than this (manual Refresh always fetches). */
    const val FRESH_MS = 45_000L

    fun load(context: Context): GlancePayload? {
        val raw = prefs(context).getString(KEY, null) ?: return null
        return runCatching { parse(raw) }.getOrNull()
    }

    fun save(context: Context, payload: GlancePayload) {
        prefs(context).edit().putString(KEY, encode(payload)).apply()
    }

    fun isFresh(payload: GlancePayload?, nowMs: Long = System.currentTimeMillis()): Boolean {
        if (payload == null || payload.updatedAt.isBlank()) return false
        val updated = runCatching { Instant.parse(payload.updatedAt).toEpochMilli() }.getOrNull()
            ?: return false
        return nowMs - updated in 0 until FRESH_MS
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun encode(payload: GlancePayload): String {
        val strips = JSONArray()
        payload.strips.forEach { s ->
            strips.put(
                JSONObject()
                    .put("label", s.label)
                    .put("primary", s.primary)
                    .put("secondary", s.secondary)
                    .put("change24h", s.change24h ?: JSONObject.NULL)
                    .put("pairUrl", s.pairUrl)
                    .put("chainId", s.chainId)
                    .put("address", s.address),
            )
        }
        return JSONObject()
            .put("updatedAt", payload.updatedAt)
            .put("source", payload.source)
            .put("strips", strips)
            .put("chainName", payload.chainName)
            .put("chainStatus", payload.chainStatus)
            .put("blockAgeSec", payload.blockAgeSec ?: JSONObject.NULL)
            .toString()
    }

    private fun parse(raw: String): GlancePayload {
        val obj = JSONObject(raw)
        val arr = obj.optJSONArray("strips") ?: JSONArray()
        val strips = ArrayList<GlanceStrip>(arr.length())
        for (i in 0 until arr.length()) {
            val s = arr.optJSONObject(i) ?: continue
            val change = if (s.isNull("change24h")) null else s.optDouble("change24h")
            strips.add(
                GlanceStrip(
                    label = s.optString("label").ifBlank { "—" },
                    primary = s.optString("primary").ifBlank { "—" },
                    secondary = s.optString("secondary").ifBlank { "—" },
                    change24h = change,
                    pairUrl = s.optString("pairUrl", "").ifEmpty { null },
                    chainId = s.optString("chainId", "").ifEmpty { null },
                    address = s.optString("address", "").ifEmpty { null },
                ),
            )
        }
        val age = if (obj.isNull("blockAgeSec")) null else obj.optInt("blockAgeSec")
        return GlancePayload(
            updatedAt = obj.optString("updatedAt"),
            source = obj.optString("source").ifBlank { "DexScreener" },
            strips = strips.ifEmpty { GlancePayload.loading().strips },
            chainName = obj.optString("chainName").ifBlank { "PulseChain" },
            chainStatus = obj.optString("chainStatus").ifBlank { "unknown" },
            blockAgeSec = age,
        )
    }
}
