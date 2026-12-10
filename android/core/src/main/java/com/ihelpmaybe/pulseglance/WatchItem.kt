package com.ihelpmaybe.pulseglance

/**
 * One coin to glance. Address is the token (base) address on [chainId].
 * [chainId] matches DexScreener URL paths (pulsechain, ethereum, base, …).
 */
data class WatchItem(
    val chainId: String,
    val address: String,
    val label: String,
    val pairUrl: String? = null,
) {
    val key: String get() = "${chainId.lowercase()}:${address.lowercase()}"

    companion object {
        val HEX = WatchItem(
            chainId = "pulsechain",
            address = "0x2b591e99afE9f32eAA6214f7B7629768c40Eeb39",
            label = "HEX",
        )
        val WPLS = WatchItem(
            chainId = "pulsechain",
            address = "0xA1077a294dDE1B09bB078844df40758a5D0f9a27",
            label = "PLS",
        )
        val PLSX = WatchItem(
            chainId = "pulsechain",
            address = "0x95B303987A60C71504D99Aa1b13B4DA07b0790ab",
            label = "PLSX",
        )
        val INC = WatchItem(
            chainId = "pulsechain",
            address = "0x2fa878Ab3F87CC1C9737Fc071108F904c0B0C95d",
            label = "INC",
        )
        /** ProveX */
        val PRVX = WatchItem(
            chainId = "pulsechain",
            address = "0xF6f8Db0aBa00007681F8fAF16A0FDa1c9B030b11",
            label = "PRVX",
        )
        val DEFAULTS: List<WatchItem> = listOf(HEX, WPLS, PLSX, INC, PRVX)
    }
}
