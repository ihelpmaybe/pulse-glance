package com.ihelpmaybe.pulseglance

import org.json.JSONArray
import org.json.JSONObject

/** Phone ↔ watch watchlist payload (DexScreener coins). */
object WatchlistWire {
    const val CAPABILITY_WATCH = "pulse_glance_watch"
    const val CAPABILITY_PHONE = "pulse_glance_phone"
    const val PATH_PUSH = "/pulse_glance/watchlist"
    const val PATH_REQUEST = "/pulse_glance/watchlist_request"

    fun encode(items: List<WatchItem>): ByteArray =
        JSONArray().also { arr ->
            items.distinctBy { it.key }.take(WatchlistStore.MAX).forEach { item ->
                arr.put(
                    JSONObject()
                        .put("chainId", item.chainId)
                        .put("address", item.address)
                        .put("label", item.label)
                        .put("pairUrl", item.pairUrl),
                )
            }
        }.toString().toByteArray(Charsets.UTF_8)

    fun decode(bytes: ByteArray?): List<WatchItem> {
        if (bytes == null || bytes.isEmpty()) return emptyList()
        return decodeJson(bytes.toString(Charsets.UTF_8))
    }

    fun decodeJson(raw: String): List<WatchItem> {
        val arr = JSONArray(raw)
        val out = ArrayList<WatchItem>(arr.length())
        for (i in 0 until arr.length()) {
            val obj = arr.optJSONObject(i) ?: continue
            val chainId = obj.optString("chainId")
            val address = obj.optString("address")
            val label = obj.optString("label").ifBlank { "TOKEN" }
            if (chainId.isBlank() || address.isBlank()) continue
            val pairUrl = obj.optString("pairUrl", "").ifEmpty { null }
            out.add(WatchItem(chainId, address, label, pairUrl))
        }
        return out.distinctBy { it.key }.take(WatchlistStore.MAX)
    }
}
