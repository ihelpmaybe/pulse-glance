package com.ihelpmaybe.pulseglance

data class GlanceStrip(
    val label: String,
    val primary: String,
    val secondary: String,
    val change24h: Double?,
    val pairUrl: String?,
    val chainId: String? = null,
    val address: String? = null,
) {
    companion object {
        fun placeholder(label: String, secondary: String = "Checking"): GlanceStrip =
            GlanceStrip(label, "…", secondary, null, null)
    }
}
