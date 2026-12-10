import SwiftUI

@main
struct PulseHexWatchApp: App {
    var body: some Scene {
        WindowGroup {
            GlanceView(
                hexPrimary: "142d left",
                hexSecondary: "sample · not live",
                plsPrimary: "—",
                chainStatus: "unknown"
            )
        }
    }
}
