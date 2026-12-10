import SwiftUI
import WidgetKit

/// watchOS complication / Smart Stack face — same glance contract as phone widget.
struct WatchGlanceEntry: TimelineEntry {
    let date: Date
    let payload: GlancePayload
}

struct WatchGlanceProvider: TimelineProvider {
    func placeholder(in context: Context) -> WatchGlanceEntry {
        WatchGlanceEntry(date: Date(), payload: sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (WatchGlanceEntry) -> Void) {
        Task {
            if let cached = WatchlistStore.loadGlance() {
                completion(WatchGlanceEntry(date: Date(), payload: cached))
                return
            }
            let fresh = await GlanceClient.load(watchlist: WatchlistStore.load())
            WatchlistStore.saveGlance(fresh)
            completion(WatchGlanceEntry(date: Date(), payload: fresh))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchGlanceEntry>) -> Void) {
        Task {
            let fresh = await GlanceClient.load(watchlist: WatchlistStore.load())
            WatchlistStore.saveGlance(fresh)
            let entry = WatchGlanceEntry(date: Date(), payload: fresh)
            let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    private var sample: GlancePayload {
        GlancePayload(
            updatedAt: ISO8601DateFormatter().string(from: Date()),
            source: "DexScreener",
            strips: [
                GlanceStrip(label: "HEX", primary: "$0.00", secondary: "+0.0%", change24h: 0, pairUrl: nil, chainId: "pulsechain", address: nil),
                GlanceStrip(label: "PLS", primary: "$0.00", secondary: "+0.0%", change24h: 0, pairUrl: nil, chainId: "pulsechain", address: nil),
            ],
            chainName: "PulseChain",
            chainStatus: "up",
            blockAgeSec: 12
        )
    }
}

struct WatchComplicationView: View {
    var entry: WatchGlanceEntry

    var body: some View {
        let top = entry.payload.strips.prefix(2)
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(top)) { strip in
                HStack {
                    Text(strip.label)
                        .font(.caption2.weight(.bold))
                    Spacer()
                    Text(strip.primary)
                        .font(.caption2.monospacedDigit())
                }
            }
            HStack {
                Text("Pulse")
                    .font(.caption2.weight(.semibold))
                Spacer()
                Text(entry.payload.chainWord())
                    .font(.caption2.weight(.bold))
            }
            .foregroundStyle(.secondary)
        }
        .containerBackground(for: .widget) {
            Color.black
        }
    }
}

@main
struct PulseGlanceWatchWidgets: WidgetBundle {
    var body: some Widget {
        PulseGlanceWatchWidget()
    }
}

struct PulseGlanceWatchWidget: Widget {
    let kind = "PulseGlanceWatchWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WatchGlanceProvider()) { entry in
            WatchComplicationView(entry: entry)
        }
        .configurationDisplayName("Pulse Glance")
        .description("Watchlist prices and PulseChain status.")
        .supportedFamilies([
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCorner,
        ])
    }
}
