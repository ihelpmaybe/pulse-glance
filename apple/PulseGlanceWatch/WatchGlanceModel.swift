import Foundation
import SwiftUI

@MainActor
final class WatchGlanceModel: ObservableObject {
    @Published var glance: GlancePayload
    @Published var busy = false
    @Published var error: String?
    @Published var showSplash = true

    init() {
        glance = WatchlistStore.loadGlance() ?? GlancePayload.loading()
        WatchlistPull.shared.activate()
        WatchlistPull.shared.requestFromPhone()
        NotificationCenter.default.addObserver(
            forName: .pulseGlanceWatchlistUpdated,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                await self?.refresh(force: true)
            }
        }
    }

    func refresh(force: Bool = true) async {
        if busy { return }
        busy = true
        error = nil
        defer { busy = false }

        let payload = await GlanceClient.load(watchlist: WatchlistStore.load())
        glance = payload
        WatchlistStore.saveGlance(payload)
        showSplash = false
    }
}

extension GlancePayload {
    static func loading() -> GlancePayload {
        GlancePayload(
            updatedAt: "",
            source: "DexScreener",
            strips: [],
            chainName: "PulseChain",
            chainStatus: "unknown",
            blockAgeSec: nil
        )
    }
}
