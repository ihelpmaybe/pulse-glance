package com.ihelpmaybe.pulseglance.phone

import android.content.Context
import android.util.Log
import com.google.android.gms.wearable.CapabilityClient
import com.google.android.gms.wearable.MessageClient
import com.google.android.gms.wearable.Wearable
import com.ihelpmaybe.pulseglance.WatchItem
import com.ihelpmaybe.pulseglance.WatchlistStore
import com.ihelpmaybe.pulseglance.WatchlistWire

/** Push the phone watchlist to a paired Pulse Glance Wear app. */
object WatchlistBridge {
    private const val TAG = "PulseGlanceBridge"

    fun pushToWatch(context: Context, items: List<WatchItem> = WatchlistStore.load(context)) {
        val app = context.applicationContext
        val payload = WatchlistWire.encode(items)
        Wearable.getCapabilityClient(app)
            .getCapability(WatchlistWire.CAPABILITY_WATCH, CapabilityClient.FILTER_REACHABLE)
            .addOnSuccessListener { info ->
                val nodes = info.nodes
                if (nodes.isEmpty()) {
                    Log.i(TAG, "No reachable watch with ${WatchlistWire.CAPABILITY_WATCH}")
                    return@addOnSuccessListener
                }
                val messages = Wearable.getMessageClient(app)
                nodes.forEach { node ->
                    messages
                        .sendMessage(node.id, WatchlistWire.PATH_PUSH, payload)
                        .addOnSuccessListener {
                            Log.i(TAG, "Pushed ${items.size} coins to ${node.displayName}")
                        }
                        .addOnFailureListener { err ->
                            Log.w(TAG, "Push failed to ${node.displayName}: ${err.message}")
                        }
                }
            }
            .addOnFailureListener { err ->
                Log.w(TAG, "Capability lookup failed: ${err.message}")
            }
    }

    fun replyWatchlist(context: Context, nodeId: String, messages: MessageClient) {
        val payload = WatchlistWire.encode(WatchlistStore.load(context))
        messages
            .sendMessage(nodeId, WatchlistWire.PATH_PUSH, payload)
            .addOnFailureListener { err ->
                Log.w(TAG, "Reply push failed: ${err.message}")
            }
    }
}
