import Foundation

enum AppGroup {
    static let id = "group.com.ihelpmaybe.pulsechainwidgets"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: id) ?? .standard
    }
}
