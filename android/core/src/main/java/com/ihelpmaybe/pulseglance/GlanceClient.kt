package com.ihelpmaybe.pulseglance

import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.time.Instant
import java.util.Locale
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * Read-only DexScreener glances for any listed coin + PulseChain block age.
 * Paste a DexScreener URL, token address, or ticker into [resolve].
 */
object GlanceClient {
    private const val RPC = "https://rpc.pulsechain.com"
    private const val SOURCE = "DexScreener"
    private val ADDR = Regex("^0x[a-fA-F0-9]{40}$")
    private val DEX_URL = Regex(
        """(?i)https?://(?:www\.)?dexscreener\.com/([a-z0-9-]+)/(0x[a-fA-F0-9]{40})""",
    )

    private data class TokenQuote(
        val symbol: String?,
        val priceUsd: String?,
        val change24h: Double?,
        val pairUrl: String?,
        val chainId: String?,
        val tokenAddress: String?,
    )

    private data class ChainRead(val status: String, val ageSec: Int?)

    fun load(watchlist: List<WatchItem> = WatchItem.DEFAULTS): GlancePayload {
        val items = watchlist.ifEmpty { WatchItem.DEFAULTS }.take(8)
        // Chain heartbeat + Dex quotes are independent — run together.
        val pool = Executors.newFixedThreadPool(2)
        try {
            val chainFut = pool.submit<ChainRead?> { runCatching { readChain() }.getOrNull() }
            val quotesFut = pool.submit<Map<String, TokenQuote>> {
                runCatching { readQuotes(items) }.getOrElse { emptyMap() }
            }
            val chain = chainFut.get(14, TimeUnit.SECONDS)
            val quotes = quotesFut.get(14, TimeUnit.SECONDS)
            val strips = items.map { item ->
                val quote = quotes[item.key]
                GlanceStrip(
                    label = quote?.symbol?.takeIf { it.isNotBlank() } ?: item.label,
                    primary = formatUsd(quote?.priceUsd),
                    secondary = formatChangeSecondary(quote),
                    change24h = quote?.change24h,
                    pairUrl = quote?.pairUrl ?: item.pairUrl,
                    chainId = item.chainId,
                    address = item.address,
                )
            }
            return GlancePayload(
                updatedAt = Instant.now().toString(),
                source = SOURCE,
                strips = strips,
                chainName = "PulseChain",
                chainStatus = chain?.status ?: "unknown",
                blockAgeSec = chain?.ageSec,
            )
        } finally {
            pool.shutdownNow()
        }
    }

    /**
     * Resolve user paste into a [WatchItem].
     * Accepts DexScreener pair/token URLs, bare 0x addresses (search), or ticker text.
     */
    fun resolve(raw: String): WatchItem {
        val input = raw.trim()
        require(input.isNotEmpty()) { "Paste a DexScreener link, contract, or ticker" }

        val urlMatch = DEX_URL.find(input)
        if (urlMatch != null) {
            val chainId = urlMatch.groupValues[1].lowercase()
            val address = urlMatch.groupValues[2]
            return resolvePairOrToken(chainId, address)
        }

        if (ADDR.matches(input)) {
            return resolveSearch(input)
        }

        return resolveSearch(input)
    }

    private fun resolvePairOrToken(chainId: String, address: String): WatchItem {
        val pair = runCatching { fetchPair(chainId, address) }.getOrNull()
        if (pair != null) {
            val base = pair.optJSONObject("baseToken") ?: error("Pair missing base token")
            val token = base.optString("address")
            val symbol = base.optString("symbol").ifBlank { "TOKEN" }
            require(ADDR.matches(token)) { "Pair base address invalid" }
            return WatchItem(
                chainId = pair.optString("chainId").ifBlank { chainId }.lowercase(),
                address = token,
                label = symbol,
                pairUrl = pair.optString("url").ifEmpty { null },
            )
        }
        val quote = readQuotes(
            listOf(WatchItem(chainId, address, "TOKEN")),
        )["${chainId.lowercase()}:${address.lowercase()}"]
            ?: error("No DexScreener pool for $chainId / $address")
        return WatchItem(
            chainId = quote.chainId ?: chainId,
            address = quote.tokenAddress ?: address,
            label = quote.symbol?.ifBlank { null } ?: shortAddr(address),
            pairUrl = quote.pairUrl,
        )
    }

    private fun resolveSearch(query: String): WatchItem {
        val url = "https://api.dexscreener.com/latest/dex/search?q=" +
            java.net.URLEncoder.encode(query, Charsets.UTF_8.name())
        val json = JSONObject(http("GET", url, null))
        val pairs = json.optJSONArray("pairs") ?: JSONArray()
        val q = query.lowercase()
        val isAddr = ADDR.matches(query)
        var bestExact: JSONObject? = null
        var bestExactLiq = -1.0
        var bestAny: JSONObject? = null
        var bestAnyLiq = -1.0
        for (i in 0 until pairs.length()) {
            val pair = pairs.optJSONObject(i) ?: continue
            val base = pair.optJSONObject("baseToken") ?: continue
            val addr = base.optString("address").lowercase()
            val symbol = base.optString("symbol").lowercase()
            val liq = pair.optJSONObject("liquidity")?.optDouble("usd") ?: 0.0
            if (isAddr && addr != q) continue
            val exact = isAddr || symbol == q
            if (exact && liq >= bestExactLiq) {
                bestExactLiq = liq
                bestExact = pair
            }
            if (liq >= bestAnyLiq) {
                bestAnyLiq = liq
                bestAny = pair
            }
        }
        val pair = bestExact ?: bestAny ?: error("No DexScreener match for “$query”")
        val base = pair.getJSONObject("baseToken")
        val token = base.getString("address")
        val symbol = base.optString("symbol").ifBlank { shortAddr(token) }
        val chainId = pair.optString("chainId").lowercase()
        require(chainId.isNotBlank()) { "DexScreener match missing chain" }
        return WatchItem(
            chainId = chainId,
            address = token,
            label = symbol,
            pairUrl = pair.optString("url").ifEmpty { null },
        )
    }

    private fun fetchPair(chainId: String, pairAddress: String): JSONObject? {
        val url = "https://api.dexscreener.com/latest/dex/pairs/$chainId/$pairAddress"
        val json = JSONObject(http("GET", url, null))
        val pairs = json.optJSONArray("pairs") ?: return null
        if (pairs.length() == 0) return null
        return pairs.optJSONObject(0)
    }

    private fun formatChangeSecondary(quote: TokenQuote?): String {
        if (quote?.priceUsd == null) return "Price unavailable"
        val change = quote.change24h ?: return "24h"
        val sign = if (change > 0) "+" else ""
        return String.format(Locale.US, "%s%.1f%% · 24h", sign, change)
    }

    private fun readChain(): ChainRead {
        val body = """{"jsonrpc":"2.0","method":"eth_getBlockByNumber","params":["latest",false],"id":1}"""
        val json = JSONObject(http("POST", RPC, body))
        val result = json.getJSONObject("result")
        val ts = result.getString("timestamp").removePrefix("0x").toLong(16)
        val age = (Instant.now().epochSecond - ts).toInt().coerceAtLeast(0)
        val status = when {
            age <= 30 -> "up"
            age <= 180 -> "degraded"
            else -> "down"
        }
        return ChainRead(status, age)
    }

    private fun readQuotes(items: List<WatchItem>): Map<String, TokenQuote> {
        val out = mutableMapOf<String, TokenQuote>()
        items.groupBy { it.chainId.lowercase() }.forEach { (chainId, group) ->
            val addresses = group.map { it.address }.distinct()
            // DexScreener allows multiple addresses per request
            addresses.chunked(30).forEach { chunk ->
                out.putAll(fetchTokenQuotes(chainId, chunk))
            }
        }
        return out
    }

    private fun fetchTokenQuotes(chainId: String, tokens: List<String>): Map<String, TokenQuote> {
        val joined = tokens.joinToString(",")
        val url = "https://api.dexscreener.com/tokens/v1/$chainId/$joined"
        val text = http("GET", url, null)
        val pairs = if (text.trimStart().startsWith("[")) {
            JSONArray(text)
        } else {
            JSONObject(text).optJSONArray("pairs") ?: JSONArray()
        }
        val best = mutableMapOf<String, Pair<Double, TokenQuote>>()
        for (i in 0 until pairs.length()) {
            val pair = pairs.optJSONObject(i) ?: continue
            val base = pair.optJSONObject("baseToken") ?: continue
            val baseAddr = base.optString("address").orEmpty().lowercase()
            if (baseAddr.isEmpty()) continue
            val px = pair.optString("priceUsd", "")
            if (px.isEmpty()) continue
            val liq = pair.optJSONObject("liquidity")?.optDouble("usd") ?: 0.0
            val change = pair.optJSONObject("priceChange")?.let { obj ->
                if (obj.has("h24") && !obj.isNull("h24")) obj.optDouble("h24") else null
            }
            val pairUrl = pair.optString("url", "").ifEmpty { null }
            val symbol = base.optString("symbol").ifBlank { null }
            val quote = TokenQuote(
                symbol = symbol,
                priceUsd = px,
                change24h = change,
                pairUrl = pairUrl,
                chainId = pair.optString("chainId").ifBlank { chainId }.lowercase(),
                tokenAddress = baseAddr,
            )
            val key = "${chainId.lowercase()}:$baseAddr"
            val prev = best[key]
            if (prev == null || liq >= prev.first) {
                best[key] = liq to quote
            }
        }
        return best.mapValues { it.value.second }
    }

    private fun http(method: String, url: String, body: String?): String {
        val conn = (URL(url).openConnection() as HttpURLConnection).apply {
            requestMethod = method
            connectTimeout = 8_000
            readTimeout = 12_000
            setRequestProperty("Accept", "application/json")
            setRequestProperty("User-Agent", "PulseGlance/0.5")
            if (body != null) {
                doOutput = true
                setRequestProperty("Content-Type", "application/json")
            }
        }
        try {
            if (body != null) {
                conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
            }
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val text = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            if (code !in 200..299) error("HTTP $code")
            return text
        } finally {
            conn.disconnect()
        }
    }

    private fun formatUsd(raw: String?): String {
        val n = raw?.toDoubleOrNull() ?: return "—"
        val pattern = when {
            n >= 1.0 -> "%,.2f"
            n >= 0.0001 -> "%.6f"
            else -> "%.8f"
        }
        val rendered = String.format(Locale.US, pattern, n).trimEnd('0').trimEnd('.')
        return "$$rendered"
    }

    private fun shortAddr(address: String): String {
        if (address.length < 10) return address
        return address.take(6) + "…" + address.takeLast(4)
    }
}
