import Foundation

enum WatchlistStore {
    private static let key = "pulse.glance.watchlist"
    private static let glanceKey = "pulse.glance.payload"

    static func load() -> [WatchItem] {
        guard let data = AppGroup.defaults.data(forKey: key),
              let items = try? JSONDecoder().decode([WatchItem].self, from: data),
              !items.isEmpty else {
            return WatchItem.defaults
        }
        return items
    }

    static func save(_ items: [WatchItem]) {
        if let data = try? JSONEncoder().encode(items) {
            AppGroup.defaults.set(data, forKey: key)
        }
    }

    static func saveGlance(_ payload: GlancePayload) {
        if let data = try? JSONEncoder().encode(payload) {
            AppGroup.defaults.set(data, forKey: glanceKey)
        }
    }

    static func loadGlance() -> GlancePayload? {
        guard let data = AppGroup.defaults.data(forKey: glanceKey) else { return nil }
        return try? JSONDecoder().decode(GlancePayload.self, from: data)
    }
}
