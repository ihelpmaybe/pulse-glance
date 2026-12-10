import SwiftUI

@main
struct PulseGlanceWatchApp: App {
    @StateObject private var model = WatchGlanceModel()

    var body: some Scene {
        WindowGroup {
            WatchGlanceRootView(model: model)
                .preferredColorScheme(.dark)
        }
    }
}
