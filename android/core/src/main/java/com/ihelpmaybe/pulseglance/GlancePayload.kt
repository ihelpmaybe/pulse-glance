package com.ihelpmaybe.pulseglance

data class GlancePayload(
    val updatedAt: String,
    val source: String,
    val strips: List<GlanceStrip>,
    val chainName: String,
    val chainStatus: String,
    val blockAgeSec: Int?,
) {
    val hexLabel: String get() = strip(0).label
    val hexPrimary: String get() = strip(0).primary
    val hexSecondary: String get() = strip(0).secondary
    val hexChange24h: Double? get() = strip(0).change24h
    val hexPairUrl: String? get() = strip(0).pairUrl

    val plsLabel: String get() = strip(1).label
    val plsPrimary: String get() = strip(1).primary
    val plsSecondary: String get() = strip(1).secondary
    val plsChange24h: Double? get() = strip(1).change24h
    val plsPairUrl: String? get() = strip(1).pairUrl

    private fun strip(i: Int): GlanceStrip =
        strips.getOrNull(i) ?: GlanceStrip.placeholder("—", "Empty slot")

    fun chainWord(): String = when (chainStatus) {
        "up" -> "Up"
        "degraded" -> "Slow"
        "down" -> "Down"
        else -> "Unknown"
    }

    fun chainLine(): String {
        val age = blockAgeSec ?: return chainWord()
        return "${chainWord()} · ${age}s"
    }

    companion object {
        fun loading(): GlancePayload = GlancePayload(
            updatedAt = "",
            source = "DexScreener",
            strips = listOf(
                GlanceStrip.placeholder("HEX"),
                GlanceStrip.placeholder("PLS"),
                GlanceStrip.placeholder("PLSX"),
                GlanceStrip.placeholder("INC"),
                GlanceStrip.placeholder("PRVX"),
            ),
            chainName = "PulseChain",
            chainStatus = "unknown",
            blockAgeSec = null,
        )
    }
}
