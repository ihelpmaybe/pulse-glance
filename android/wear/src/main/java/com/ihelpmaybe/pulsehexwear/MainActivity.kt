package com.ihelpmaybe.pulsehexwear

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.annotation.DrawableRes
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.min
import androidx.compose.ui.unit.sp
import androidx.wear.compose.foundation.lazy.ScalingLazyColumn
import androidx.wear.compose.foundation.lazy.itemsIndexed
import androidx.wear.compose.material.Chip
import androidx.wear.compose.material.ChipDefaults
import androidx.wear.compose.material.MaterialTheme
import androidx.wear.compose.material.Text
import com.ihelpmaybe.pulseglance.GlanceCache
import com.ihelpmaybe.pulseglance.GlanceClient
import com.ihelpmaybe.pulseglance.GlancePayload
import com.ihelpmaybe.pulseglance.GlanceStrip
import com.ihelpmaybe.pulseglance.WatchlistStore
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Locale

private val Bg = Color(0xFF050308)
private val Card = Color(0xFF140E18)
private val Ink = Color(0xFFFFFFFF)
private val Muted = Color(0xFFA898B0)
private val HexOrange = Color(0xFFFF851F)
private val PulsePink = Color(0xFFFE01FA)
private val PulseCyan = Color(0xFF9AE6FF)
private val Pos = Color(0xFF7DFFB3)
private val Neg = Color(0xFFFF8A80)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WatchlistPull.requestFromPhone(this)
        setContent {
            MaterialTheme {
                GlanceApp(this)
            }
        }
    }
}

@Composable
private fun GlanceApp(activity: ComponentActivity) {
    val cached = remember { GlanceCache.load(activity) }
    var glance by remember { mutableStateOf(cached ?: GlancePayload.loading()) }
    var busy by remember { mutableStateOf(false) }
    var error by remember { mutableStateOf<String?>(null) }
    val scope = rememberCoroutineScope()
    val context = LocalContext.current

    fun refresh(force: Boolean = true) {
        if (busy) return
        if (!force && GlanceCache.isFresh(GlanceCache.load(activity) ?: glance)) return
        busy = true
        error = null
        scope.launch {
            val result = withContext(Dispatchers.IO) {
                runCatching {
                    GlanceClient.load(WatchlistStore.load(activity)).also {
                        GlanceCache.save(activity, it)
                    }
                }
            }
            busy = false
            result.onSuccess {
                glance = it
            }.onFailure { err ->
                // Keep showing cache on soft failures.
                if (cached == null && glance.updatedAt.isBlank()) {
                    error = err.message ?: "Refresh failed"
                }
            }
        }
    }

    DisposableEffect(context) {
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context?, intent: Intent?) {
                refresh(force = true)
            }
        }
        val filter = IntentFilter(WearWatchlistService.ACTION_WATCHLIST_UPDATED)
        if (Build.VERSION.SDK_INT >= 33) {
            context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            context.registerReceiver(receiver, filter)
        }
        onDispose {
            runCatching { context.unregisterReceiver(receiver) }
        }
    }

    LaunchedEffect(Unit) {
        WatchlistPull.requestFromPhone(activity)
        refresh(force = !GlanceCache.isFresh(cached))
    }

    val showSplash = glance.updatedAt.isBlank()

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Bg),
    ) {
        if (showSplash) {
            FullFaceSplash()
        } else {
            ScalingLazyColumn(
                modifier = Modifier.fillMaxSize(),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                item {
                    Text(
                        text = "Pulse Glance",
                        color = PulsePink,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.padding(top = 10.dp, bottom = 4.dp),
                    )
                }

                if (error != null) {
                    item {
                        Text(
                            text = error ?: "",
                            textAlign = TextAlign.Center,
                            color = Neg,
                            fontSize = 12.sp,
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 10.dp, vertical = 4.dp),
                        )
                    }
                }

                itemsIndexed(glance.strips) { index, strip ->
                    StripCard(strip = strip, accent = accentFor(strip.label, index))
                }

                item {
                    ChainCard(
                        status = glance.chainWord(),
                        line = glance.chainLine(),
                    )
                }

                item {
                    Chip(
                        onClick = { refresh(force = true) },
                        enabled = !busy,
                        label = {
                            Text(
                                text = if (busy) "Refreshing…" else "Refresh",
                                textAlign = TextAlign.Center,
                                modifier = Modifier.fillMaxWidth(),
                                fontWeight = FontWeight.Bold,
                            )
                        },
                        colors = ChipDefaults.primaryChipColors(
                            backgroundColor = Card,
                            contentColor = HexOrange,
                        ),
                        modifier = Modifier
                            .fillMaxWidth(0.92f)
                            .padding(top = 2.dp),
                    )
                }

                item { Spacer(modifier = Modifier.height(16.dp)) }
            }
        }
    }
}

/** PulseChain mark fills the round watch face on cold open. */
@Composable
private fun FullFaceSplash() {
    BoxWithConstraints(
        modifier = Modifier
            .fillMaxSize()
            .background(Bg),
        contentAlignment = Alignment.Center,
    ) {
        val side = min(maxWidth, maxHeight) * 0.92f
        Image(
            painter = painterResource(R.drawable.logo_pls),
            contentDescription = "PulseChain",
            contentScale = ContentScale.Fit,
            modifier = Modifier.size(side),
        )
    }
}

@Composable
private fun StripCard(strip: GlanceStrip, accent: Accent) {
    Column(
        modifier = Modifier
            .fillMaxWidth(0.94f)
            .padding(vertical = 3.dp)
            .clip(RoundedCornerShape(12.dp))
            .background(Card),
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(3.dp)
                .background(
                    Brush.horizontalGradient(listOf(accent.color, accent.color.copy(alpha = 0.35f))),
                ),
        )
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 10.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Image(
                painter = painterResource(accent.icon),
                contentDescription = strip.label,
                contentScale = ContentScale.Fit,
                modifier = Modifier
                    .size(26.dp)
                    .clip(CircleShape),
            )
            Spacer(modifier = Modifier.width(8.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = strip.label,
                    color = accent.color,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Text(
                    text = strip.primary,
                    color = Ink,
                    fontSize = 16.sp,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
            Text(
                text = formatChange(strip.change24h),
                color = changeColor(strip.change24h),
                fontSize = 13.sp,
                fontWeight = FontWeight.Bold,
            )
        }
    }
}

@Composable
private fun ChainCard(status: String, line: String) {
    Column(
        modifier = Modifier
            .fillMaxWidth(0.94f)
            .padding(vertical = 3.dp)
            .clip(RoundedCornerShape(12.dp))
            .background(Card),
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(3.dp)
                .background(
                    Brush.horizontalGradient(listOf(PulseCyan, PulseCyan.copy(alpha = 0.35f))),
                ),
        )
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 10.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Image(
                painter = painterResource(R.drawable.logo_pls),
                contentDescription = "PulseChain",
                contentScale = ContentScale.Fit,
                modifier = Modifier
                    .size(26.dp)
                    .clip(CircleShape),
            )
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = "Pulse",
                    color = PulseCyan,
                    fontSize = 11.sp,
                    fontWeight = FontWeight.Bold,
                )
                Text(
                    text = status,
                    color = Ink,
                    fontSize = 16.sp,
                    fontWeight = FontWeight.Bold,
                )
            }
            Text(
                text = line.substringAfter("· ").ifBlank { line },
                color = Muted,
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
            )
        }
    }
}

private data class Accent(val color: Color, @DrawableRes val icon: Int)

private fun accentFor(label: String, index: Int): Accent {
    val key = label.trim().uppercase(Locale.US)
    return when (key) {
        "HEX" -> Accent(HexOrange, R.drawable.logo_hex)
        "PLS", "WPLS" -> Accent(PulsePink, R.drawable.logo_pls)
        "PLSX" -> Accent(PulseCyan, R.drawable.logo_plsx)
        "INC" -> Accent(HexOrange, R.drawable.logo_inc)
        "PRVX" -> Accent(PulsePink, R.drawable.logo_prvx)
        else -> when (index % 3) {
            0 -> Accent(HexOrange, R.drawable.logo_hex)
            1 -> Accent(PulsePink, R.drawable.logo_pls)
            else -> Accent(PulseCyan, R.drawable.logo_plsx)
        }
    }
}

private fun formatChange(change: Double?): String {
    if (change == null) return "—"
    val sign = if (change > 0) "+" else ""
    return String.format(Locale.US, "%s%.1f%%", sign, change)
}

private fun changeColor(change: Double?): Color = when {
    change == null -> Muted
    change > 0 -> Pos
    change < 0 -> Neg
    else -> Muted
}
