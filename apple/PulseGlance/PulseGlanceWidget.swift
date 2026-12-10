import SwiftUI
import WidgetKit

struct GlanceEntry: TimelineEntry {
    let date: Date
    let payload: GlancePayload
}

struct GlanceProvider: TimelineProvider {
    func placeholder(in context: Context) -> GlanceEntry {
        GlanceEntry(date: Date(), payload: sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (GlanceEntry) -> Void) {
        Task {
            let cached = WatchlistStore.loadGlance()
            if let cached {
                completion(GlanceEntry(date: Date(), payload: cached))
                return
            }
            let fresh = await GlanceClient.load(watchlist: WatchlistStore.load())
            WatchlistStore.saveGlance(fresh)
            completion(GlanceEntry(date: Date(), payload: fresh))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GlanceEntry>) -> Void) {
        Task {
            let fresh = await GlanceClient.load(watchlist: WatchlistStore.load())
            WatchlistStore.saveGlance(fresh)
            let entry = GlanceEntry(date: Date(), payload: fresh)
            let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    private var sample: GlancePayload {
        GlancePayload(
            updatedAt: ISO8601DateFormatter().string(from: Date()),
            source: "DexScreener",
            strips: [
                GlanceStrip(label: "HEX", primary: "$0.00", secondary: "+0.0% · 24h", change24h: 0, pairUrl: nil, chainId: "pulsechain", address: nil),
                GlanceStrip(label: "PLS", primary: "$0.00", secondary: "+0.0% · 24h", change24h: 0, pairUrl: nil, chainId: "pulsechain", address: nil),
            ],
            chainName: "PulseChain",
            chainStatus: "up",
            blockAgeSec: 12
        )
    }
}

struct PulseGlanceWidgetView: View {
    var entry: GlanceEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(entry.payload.strips.prefix(5))) { strip in
                row(
                    label: strip.label,
                    primary: strip.primary,
                    secondary: strip.secondary ?? "",
                    up: (strip.change24h ?? 0) >= 0
                )
            }
            HStack {
                Text("Pulse")
                    .font(.caption2.weight(.semibold))
                Spacer()
                Text(entry.payload.chainWord())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(chainColor)
                Text(entry.payload.blockAgeSec.map { "\($0)s" } ?? "—")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .containerBackground(for: .widget) {
            Color.black
        }
    }

    private var chainColor: Color {
        switch entry.payload.chainStatus {
        case "up": return .cyan
        case "degraded": return .orange
        case "down": return .red
        default: return .secondary
        }
    }

    private func row(label: String, primary: String, secondary: String, up: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.caption.weight(.bold))
                .foregroundStyle(Color(red: 1, green: 0.45, blue: 0.1))
            Spacer()
            VStack(alignment: .trailing, spacing: 0) {
                Text(primary).font(.caption.monospacedDigit().weight(.semibold))
                Text(secondary)
                    .font(.caption2)
                    .foregroundStyle(up ? Color.cyan : Color.orange)
            }
        }
    }
}

@main
struct PulseGlanceWidgetBundle: WidgetBundle {
    var body: some Widget {
        PulseGlanceWidget()
    }
}

struct PulseGlanceWidget: Widget {
    let kind = "PulseGlanceWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: GlanceProvider()) { entry in
            PulseGlanceWidgetView(entry: entry)
        }
        .configurationDisplayName("Pulse Glance")
        .description("PulseChain / HEX prices from DexScreener.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
