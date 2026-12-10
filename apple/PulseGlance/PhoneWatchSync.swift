import Foundation
import WatchConnectivity

/// Phone → Apple Watch watchlist push (WatchConnectivity).
/// Mirrors Android MessageClient sync: phone owns the list; watch displays it.
final class PhoneWatchSync: NSObject, WCSessionDelegate {
    static let shared = PhoneWatchSync()

    private let pathWatchlist = "/pulseglance/watchlist"

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    func pushWatchlist(_ items: [WatchItem]) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        guard let data = try? JSONEncoder().encode(items) else { return }

        if session.isReachable {
            session.sendMessageData(data, replyHandler: nil) { _ in
                self.transfer(data)
            }
        } else {
            transfer(data)
        }
    }

    private func transfer(_ data: Data) {
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        session.transferUserInfo([pathWatchlist: data])
        try? session.updateApplicationContext([pathWatchlist: data])
    }

    // MARK: - WCSessionDelegate

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        if activationState == .activated {
            pushWatchlist(WatchlistStore.load())
        }
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        if message["cmd"] as? String == "watchlist",
           let data = try? JSONEncoder().encode(WatchlistStore.load()) {
            replyHandler(["watchlist": data])
            return
        }
        replyHandler([:])
    }

    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif
}
