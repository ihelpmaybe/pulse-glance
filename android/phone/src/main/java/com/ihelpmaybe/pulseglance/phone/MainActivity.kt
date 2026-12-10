package com.ihelpmaybe.pulseglance.phone

import android.app.Activity
import android.os.Bundle
import android.view.Gravity
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
import com.ihelpmaybe.pulseglance.GlanceClient
import com.ihelpmaybe.pulseglance.GlancePayload
import com.ihelpmaybe.pulseglance.WatchItem
import com.ihelpmaybe.pulseglance.WatchlistStore

class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_glance)
        GlanceRefreshWorker.schedule(this)
        paint(GlancePayload.loading())
        paintWatchlist(WatchlistStore.load(this))
        findViewById<Button>(R.id.refresh).setOnClickListener { refresh() }
        findViewById<Button>(R.id.watch_add).setOnClickListener { addWatch() }
        findViewById<Button>(R.id.watch_reset).setOnClickListener {
            paintWatchlist(WatchlistStore.reset(this))
            status(getString(R.string.watchlist_reset_done))
            WatchlistBridge.pushToWatch(this)
            refresh()
        }
        findViewById<Button>(R.id.watch_sync).setOnClickListener {
            WatchlistBridge.pushToWatch(this)
            status(getString(R.string.watchlist_sync) + "…")
        }
        WatchlistBridge.pushToWatch(this)
        refresh()
    }

    private fun refresh() {
        val button = findViewById<Button>(R.id.refresh)
        button.isEnabled = false
        button.text = getString(R.string.checking)
        val watchlist = WatchlistStore.load(this)
        Thread {
            val glance = GlanceClient.load(watchlist)
            runOnUiThread {
                paint(glance)
                button.isEnabled = true
                button.text = getString(R.string.refresh)
                PulseGlanceWidget.push(this, glance)
            }
        }.start()
    }

    private fun addWatch() {
        val input = findViewById<EditText>(R.id.watch_input)
        val raw = input.text?.toString().orEmpty().trim()
        if (raw.isEmpty()) {
            status(getString(R.string.watchlist_need_paste))
            return
        }
        val addBtn = findViewById<Button>(R.id.watch_add)
        addBtn.isEnabled = false
        status(getString(R.string.watchlist_resolving))
        Thread {
            val result = runCatching { GlanceClient.resolve(raw) }
            runOnUiThread {
                addBtn.isEnabled = true
                result.onSuccess { item ->
                    val next = WatchlistStore.add(this, item)
                    input.text.clear()
                    paintWatchlist(next)
                    status(getString(R.string.watchlist_added, item.label, item.chainId))
                    WatchlistBridge.pushToWatch(this@MainActivity, next)
                    refresh()
                }.onFailure { err ->
                    status(err.message ?: getString(R.string.watchlist_resolve_fail))
                }
            }
        }.start()
    }

    private fun paintWatchlist(items: List<WatchItem>) {
        val list = findViewById<LinearLayout>(R.id.watch_list)
        list.removeAllViews()
        items.forEachIndexed { index, item ->
            val row = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
                setPadding(0, 8, 0, 8)
            }
            val meta = TextView(this).apply {
                layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
                text = getString(
                    R.string.watchlist_row,
                    index + 1,
                    item.label,
                    item.chainId,
                )
                setTextColor(getColor(R.color.ink))
                textSize = 13f
            }
            val remove = Button(this).apply {
                text = getString(R.string.watchlist_remove)
                isAllCaps = false
                setOnClickListener {
                    val next = WatchlistStore.remove(this@MainActivity, item.key)
                    paintWatchlist(next)
                    status(getString(R.string.watchlist_removed, item.label))
                    WatchlistBridge.pushToWatch(this@MainActivity, next)
                    refresh()
                }
            }
            row.addView(meta)
            row.addView(remove)
            list.addView(row)
        }
        val tip = TextView(this).apply {
            setPadding(0, 6, 0, 0)
            text = getString(R.string.watchlist_widget_tip)
            setTextColor(getColor(R.color.muted))
            textSize = 12f
        }
        list.addView(tip)
    }

    private fun status(msg: String) {
        findViewById<TextView>(R.id.watch_status).text = msg
    }

    private fun paint(glance: GlancePayload) {
        findViewById<TextView>(R.id.hex_label).text = friendlyLabel(glance.hexLabel)
        findViewById<TextView>(R.id.hex_primary).text = glance.hexPrimary
        paintChange(findViewById(R.id.hex_secondary), glance.hexSecondary, glance.hexChange24h)
        findViewById<TextView>(R.id.pls_label).text = friendlyLabel(glance.plsLabel)
        findViewById<TextView>(R.id.pls_primary).text = glance.plsPrimary
        paintChange(findViewById(R.id.pls_secondary), glance.plsSecondary, glance.plsChange24h)
        findViewById<TextView>(R.id.chain_label).text = "PulseChain"
        val chainPrimary = findViewById<TextView>(R.id.chain_primary)
        chainPrimary.text = glance.chainWord()
        chainPrimary.setTextColor(
            when (glance.chainStatus) {
                "up" -> getColor(R.color.pulse_cyan)
                "degraded" -> getColor(R.color.hex_orange)
                "down" -> getColor(R.color.hex_hot)
                else -> getColor(R.color.ink)
            },
        )
        findViewById<TextView>(R.id.chain_secondary).text =
            if (glance.blockAgeSec == null) "No recent block" else "Block ${glance.blockAgeSec}s ago"
        val asOf = if (glance.updatedAt.isEmpty()) {
            "Checking PulseChain…"
        } else {
            "Live · ${glance.source}"
        }
        findViewById<TextView>(R.id.updated).text = asOf
    }

    private fun friendlyLabel(raw: String): String = when (raw.uppercase()) {
        "WPLS" -> "PLS"
        else -> raw
    }

    private fun paintChange(view: TextView, text: String, change: Double?) {
        view.text = text
        val color = when {
            change == null -> getColor(R.color.muted)
            change > 0 -> getColor(R.color.pos)
            change < 0 -> getColor(R.color.neg)
            else -> getColor(R.color.muted)
        }
        view.setTextColor(color)
    }
}
