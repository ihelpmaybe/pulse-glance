package com.ihelpmaybe.pulsehexwear

import android.content.Context
import android.util.Log
import com.google.android.gms.wearable.CapabilityClient
import com.google.android.gms.wearable.Wearable
import com.ihelpmaybe.pulseglance.WatchlistWire

/** Ask the phone for its current watchlist (phone is source of truth). */
object WatchlistPull {
    private const val TAG = "PulseGlanceWear"

    fun requestFromPhone(context: Context) {
        val app = context.applicationContext
        Wearable.getCapabilityClient(app)
            .getCapability(WatchlistWire.CAPABILITY_PHONE, CapabilityClient.FILTER_REACHABLE)
            .addOnSuccessListener { info ->
                val nodes = info.nodes
                if (nodes.isEmpty()) {
                    Log.i(TAG, "No reachable phone with ${WatchlistWire.CAPABILITY_PHONE}")
                    return@addOnSuccessListener
                }
                val messages = Wearable.getMessageClient(app)
                nodes.forEach { node ->
                    messages
                        .sendMessage(node.id, WatchlistWire.PATH_REQUEST, ByteArray(0))
                        .addOnFailureListener { err ->
                            Log.w(TAG, "Request failed: ${err.message}")
                        }
                }
            }
            .addOnFailureListener { err ->
                Log.w(TAG, "Phone capability lookup failed: ${err.message}")
            }
    }
}
