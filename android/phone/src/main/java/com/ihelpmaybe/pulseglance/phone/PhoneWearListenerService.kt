package com.ihelpmaybe.pulseglance.phone

import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.Wearable
import com.google.android.gms.wearable.WearableListenerService
import com.ihelpmaybe.pulseglance.WatchlistWire

/** Watch asks for the current phone watchlist → push it back. */
class PhoneWearListenerService : WearableListenerService() {
    override fun onMessageReceived(messageEvent: MessageEvent) {
        if (messageEvent.path != WatchlistWire.PATH_REQUEST) return
        WatchlistBridge.replyWatchlist(
            applicationContext,
            messageEvent.sourceNodeId,
            Wearable.getMessageClient(applicationContext),
        )
    }
}
