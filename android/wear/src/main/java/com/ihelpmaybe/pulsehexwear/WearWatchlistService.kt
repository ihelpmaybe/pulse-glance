package com.ihelpmaybe.pulsehexwear

import android.content.Intent
import android.util.Log
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.WearableListenerService
import com.ihelpmaybe.pulseglance.WatchlistStore
import com.ihelpmaybe.pulseglance.WatchlistWire

/** Receives watchlist pushes from the phone Pulse Glance app. */
class WearWatchlistService : WearableListenerService() {
    override fun onMessageReceived(messageEvent: MessageEvent) {
        if (messageEvent.path != WatchlistWire.PATH_PUSH) return
        val items = WatchlistWire.decode(messageEvent.data)
        if (items.isEmpty()) {
            Log.w(TAG, "Ignoring empty watchlist push")
            return
        }
        WatchlistStore.save(applicationContext, items)
        // Drop stale prices so the next open/refresh loads the new set.
        applicationContext
            .getSharedPreferences("pulse_glance", MODE_PRIVATE)
            .edit()
            .remove("glance_cache_v1")
            .apply()
        sendBroadcast(Intent(ACTION_WATCHLIST_UPDATED).setPackage(packageName))
        Log.i(TAG, "Applied ${items.size} coins from phone")
    }

    companion object {
        private const val TAG = "PulseGlanceWear"
        const val ACTION_WATCHLIST_UPDATED = "com.ihelpmaybe.pulsehexwear.WATCHLIST_UPDATED"
    }
}
