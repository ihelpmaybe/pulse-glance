import SwiftUI
import WidgetKit

@main
struct PulseGlanceApp: App {
    init() {
        PhoneWatchSync.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            GlanceRootView()
                .preferredColorScheme(.dark)
        }
    }
}

struct GlanceRootView: View {
    @State private var items: [WatchItem] = WatchlistStore.load()
    @State private var paste = ""
    @State private var status = "Paste a DexScreener link, contract, or ticker. Syncs to Apple Watch when paired."
    @State private var busy = false
    @State private var glance: GlancePayload? = WatchlistStore.loadGlance()

    var body: some View {
        NavigationStack {
            List {
                Section("Watchlist") {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.label).font(.headline)
                            Text("\(item.chainId) · \(item.address)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .onDelete { idx in
                        items.remove(atOffsets: idx)
                        if items.isEmpty { items = WatchItem.defaults }
                        persistList()
                    }
                }
                Section("Add coin") {
                    TextField("Dex link / 0x / ticker", text: $paste)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("Add") { Task { await addPaste() } }
                        .disabled(busy || paste.trimmingCharacters(in: .whitespaces).isEmpty)
                    Button("Refresh quotes") { Task { await refresh() } }
                        .disabled(busy)
                    Button("Reset premiers") {
                        items = WatchItem.defaults
                        persistList()
                        Task { await refresh() }
                    }
                    .disabled(busy)
                    Button("Sync to Apple Watch") {
                        PhoneWatchSync.shared.pushWatchlist(items)
                        status = "Watchlist pushed to Apple Watch (if paired and reachable)."
                    }
                    .disabled(busy)
                }
                if let g = glance {
                    Section("Last glance") {
                        ForEach(g.strips.prefix(5)) { s in
                            HStack {
                                Text(s.label)
                                Spacer()
                                Text(s.primary)
                                Text(s.secondary ?? "")
                                    .foregroundStyle((s.change24h ?? 0) >= 0 ? Color.cyan : Color.orange)
                                    .font(.caption)
                            }
                        }
                        Text("Pulse \(g.chainWord()) · \(g.blockAgeSec.map { "\($0)s" } ?? "—")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Section {
                    Text(status).font(.footnote).foregroundStyle(.secondary)
                    Text("Home widget shows up to five coins + Pulse status. Unofficial. Not financial advice.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Pulse Glance")
            .toolbar {
                EditButton()
            }
        }
        .task { await refresh() }
    }

    private func persistList() {
        WatchlistStore.save(items)
        PhoneWatchSync.shared.pushWatchlist(items)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func addPaste() async {
        busy = true
        defer { busy = false }
        do {
            let item = try await GlanceClient.resolve(paste)
            if !items.contains(where: { $0.key == item.key }) {
                items.append(item)
                persistList()
            }
            paste = ""
            status = "Added \(item.label)."
            await refresh()
        } catch {
            status = error.localizedDescription
        }
    }

    private func refresh() async {
        busy = true
        defer { busy = false }
        let payload = await GlanceClient.load(watchlist: items)
        glance = payload
        WatchlistStore.saveGlance(payload)
        PhoneWatchSync.shared.pushWatchlist(items)
        WidgetCenter.shared.reloadAllTimelines()
        status = "Updated \(payload.updatedAt)."
    }
}
