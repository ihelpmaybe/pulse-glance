import Foundation
import WatchConnectivity

/// Watch side of phone → watch watchlist sync.
final class WatchlistPull: NSObject, WCSessionDelegate, ObservableObject {
    static let shared = WatchlistPull()

    private let pathWatchlist = "/pulseglance/watchlist"

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    func requestFromPhone() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else { return }
        session.sendMessage(["cmd": "watchlist"], replyHandler: { reply in
            if let data = reply["watchlist"] as? Data,
               let items = try? JSONDecoder().decode([WatchItem].self, from: data),
               !items.isEmpty {
                WatchlistStore.save(items)
                NotificationCenter.default.post(name: .pulseGlanceWatchlistUpdated, object: nil)
            }
        }, errorHandler: { _ in })
    }

    private func ingest(_ data: Data) {
        guard let items = try? JSONDecoder().decode([WatchItem].self, from: data), !items.isEmpty else { return }
        WatchlistStore.save(items)
        NotificationCenter.default.post(name: .pulseGlanceWatchlistUpdated, object: nil)
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        if activationState == .activated {
            if let data = session.receivedApplicationContext[pathWatchlist] as? Data {
                ingest(data)
            }
            requestFromPhone()
        }
    }

    func session(_ session: WCSession, didReceiveMessageData data: Data) {
        ingest(data)
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        if let data = userInfo[pathWatchlist] as? Data {
            ingest(data)
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        if let data = applicationContext[pathWatchlist] as? Data {
            ingest(data)
        }
    }
}

extension Notification.Name {
    static let pulseGlanceWatchlistUpdated = Notification.Name("pulseGlanceWatchlistUpdated")
}
