package com.ihelpmaybe.pulseglance.phone

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import com.ihelpmaybe.pulseglance.GlanceClient
import com.ihelpmaybe.pulseglance.GlancePayload
import com.ihelpmaybe.pulseglance.GlanceStrip
import com.ihelpmaybe.pulseglance.WatchlistStore
import java.util.Locale

class PulseGlanceWidget : AppWidgetProvider() {
    override fun onEnabled(context: Context) {
        GlanceRefreshWorker.schedule(context)
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        GlanceRefreshWorker.schedule(context)
        val pending = goAsync()
        Thread {
            try {
                val glance = GlanceClient.load(WatchlistStore.load(context))
                push(context, glance, manager, ids)
            } finally {
                pending.finish()
            }
        }.start()
    }

    companion object {
        private const val SLOT_COUNT = 5

        private data class SlotIds(val row: Int, val label: Int, val primary: Int, val secondary: Int)

        private val SLOTS = listOf(
            SlotIds(R.id.slot0_row, R.id.slot0_label, R.id.slot0_primary, R.id.slot0_secondary),
            SlotIds(R.id.slot1_row, R.id.slot1_label, R.id.slot1_primary, R.id.slot1_secondary),
            SlotIds(R.id.slot2_row, R.id.slot2_label, R.id.slot2_primary, R.id.slot2_secondary),
            SlotIds(R.id.slot3_row, R.id.slot3_label, R.id.slot3_primary, R.id.slot3_secondary),
            SlotIds(R.id.slot4_row, R.id.slot4_label, R.id.slot4_primary, R.id.slot4_secondary),
        )

        private val LABEL_COLORS = intArrayOf(
            R.color.hex_orange,
            R.color.pulse_pink,
            R.color.pulse_cyan,
            R.color.hex_orange,
            R.color.pulse_pink,
        )

        fun push(context: Context, glance: GlancePayload) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, PulseGlanceWidget::class.java))
            if (ids.isEmpty()) return
            push(context, glance, manager, ids)
        }

        private fun push(context: Context, glance: GlancePayload, manager: AppWidgetManager, ids: IntArray) {
            val views = render(context, glance)
            ids.forEach { id -> manager.updateAppWidget(id, views) }
        }

        private fun render(context: Context, glance: GlancePayload): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_glance)
            val strips = glance.strips.take(SLOT_COUNT)

            SLOTS.forEachIndexed { index, slot ->
                val strip = strips.getOrNull(index)
                if (strip == null) {
                    views.setViewVisibility(slot.row, View.GONE)
                } else {
                    views.setViewVisibility(slot.row, View.VISIBLE)
                    bindStrip(context, views, slot, strip, index)
                }
            }

            views.setTextViewText(R.id.chain_label, "Pulse")
            views.setTextViewText(R.id.chain_primary, glance.chainWord())
            views.setTextColor(
                R.id.chain_primary,
                when (glance.chainStatus) {
                    "up" -> context.getColor(R.color.pulse_cyan)
                    "degraded" -> context.getColor(R.color.hex_orange)
                    "down" -> context.getColor(R.color.hex_hot)
                    else -> context.getColor(R.color.ink)
                },
            )
            views.setTextViewText(
                R.id.chain_secondary,
                if (glance.blockAgeSec == null) "—" else "${glance.blockAgeSec}s",
            )

            val open = Intent(context, MainActivity::class.java)
            val tap = PendingIntent.getActivity(
                context,
                0,
                open,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, tap)
            return views
        }

        private fun bindStrip(
            context: Context,
            views: RemoteViews,
            slot: SlotIds,
            strip: GlanceStrip,
            index: Int,
        ) {
            views.setTextViewText(slot.label, friendlyLabel(strip.label))
            views.setTextColor(slot.label, context.getColor(LABEL_COLORS[index % LABEL_COLORS.size]))
            views.setTextViewText(slot.primary, compactPrice(strip.primary))
            views.setTextViewText(slot.secondary, compactChange(strip.change24h))
            views.setTextColor(slot.secondary, changeColor(context, strip.change24h))
        }

        /** Keep the whole price readable on a home tile — no ellipsis into zeros. */
        private fun compactPrice(formatted: String): String {
            if (formatted == "—" || formatted == "…") return formatted
            val raw = formatted.removePrefix("$").replace(",", "")
            val n = raw.toDoubleOrNull() ?: return formatted
            return when {
                n >= 1.0 -> String.format(Locale.US, "$%,.2f", n)
                n >= 0.0001 -> {
                    val s = String.format(Locale.US, "%.6f", n).trimEnd('0').trimEnd('.')
                    "$$s"
                }
                else -> {
                    val s = String.format(Locale.US, "%.8f", n).trimEnd('0').trimEnd('.')
                    "$$s"
                }
            }
        }

        private fun compactChange(change: Double?): String {
            if (change == null) return "—"
            val sign = if (change > 0) "+" else ""
            return String.format(Locale.US, "%s%.1f%%", sign, change)
        }

        private fun changeColor(context: Context, change: Double?): Int {
            val id = when {
                change == null -> R.color.muted
                change > 0 -> R.color.pos
                change < 0 -> R.color.neg
                else -> R.color.muted
            }
            return context.getColor(id)
        }

        private fun friendlyLabel(raw: String): String = when (raw.uppercase(Locale.US)) {
            "WPLS" -> "PLS"
            else -> raw
        }
    }
}
