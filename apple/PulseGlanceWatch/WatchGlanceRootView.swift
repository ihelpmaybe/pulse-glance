import SwiftUI

private let bg = Color(red: 0.02, green: 0.01, blue: 0.03)
private let card = Color(red: 0.08, green: 0.05, blue: 0.09)
private let muted = Color(red: 0.66, green: 0.60, blue: 0.69)
private let hexOrange = Color(red: 1, green: 0.52, blue: 0.12)
private let pulsePink = Color(red: 1, green: 0.004, blue: 0.98)
private let pulseCyan = Color(red: 0.60, green: 0.90, blue: 1)
private let pos = Color(red: 0.49, green: 1, blue: 0.70)
private let neg = Color(red: 1, green: 0.54, blue: 0.50)

struct WatchGlanceRootView: View {
    @ObservedObject var model: WatchGlanceModel

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()
            if model.showSplash && model.glance.strips.isEmpty {
                splash
            } else {
                list
            }
        }
        .task {
            await model.refresh(force: true)
        }
    }

    private var splash: some View {
        VStack(spacing: 8) {
            Text("Pulse")
                .font(.title3.weight(.bold))
                .foregroundStyle(pulsePink)
            Text("Glance")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.85))
            if model.busy {
                ProgressView()
                    .tint(pulseCyan)
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(Array(model.glance.strips.prefix(8).enumerated()), id: \.element.id) { index, strip in
                    stripCard(strip, index: index)
                }
                chainCard
                Button {
                    Task { await model.refresh(force: true) }
                } label: {
                    Text(model.busy ? "Refreshing…" : "Refresh")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(hexOrange)
                .disabled(model.busy)
                .padding(.top, 4)

                if let error = model.error {
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(neg)
                        .multilineTextAlignment(.center)
                }

                Text("Unofficial · NFA")
                    .font(.caption2)
                    .foregroundStyle(muted.opacity(0.7))
                    .padding(.bottom, 8)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
        }
    }

    private func stripCard(_ strip: GlanceStrip, index: Int) -> some View {
        let accent = accentColor(for: strip.label, index: index)
        let up = (strip.change24h ?? 0) >= 0
        return HStack(spacing: 8) {
            monogram(strip.label, color: accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(strip.label)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(accent)
                Text(strip.primary)
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 4)
            Text(changeLabel(strip))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(up ? pos : neg)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(card)
                .overlay(alignment: .top) {
                    LinearGradient(colors: [accent.opacity(0.9), accent.opacity(0.2)], startPoint: .leading, endPoint: .trailing)
                        .frame(height: 2)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
        )
    }

    private var chainCard: some View {
        HStack {
            Text("Pulse")
                .font(.caption2.weight(.bold))
                .foregroundStyle(pulseCyan)
            Spacer()
            Text(model.glance.chainWord())
                .font(.caption.weight(.bold))
                .foregroundStyle(chainColor)
            Text(model.glance.blockAgeSec.map { "\($0)s" } ?? "—")
                .font(.caption2)
                .foregroundStyle(muted)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(card)
        )
    }

    private var chainColor: Color {
        switch model.glance.chainStatus {
        case "up": return pos
        case "degraded": return hexOrange
        case "down": return neg
        default: return muted
        }
    }

    private func monogram(_ label: String, color: Color) -> some View {
        Text(String(label.prefix(1)))
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .frame(width: 28, height: 28)
            .background(Circle().fill(color.opacity(0.35)))
            .overlay(Circle().stroke(color.opacity(0.8), lineWidth: 1))
    }

    private func changeLabel(_ strip: GlanceStrip) -> String {
        if let c = strip.change24h {
            let sign = c > 0 ? "+" : ""
            return String(format: "%@%.1f%%", locale: Locale(identifier: "en_US_POSIX"), sign, c)
        }
        return strip.secondary ?? "—"
    }

    private func accentColor(for label: String, index: Int) -> Color {
        switch label.uppercased() {
        case "HEX": return hexOrange
        case "PLS", "WPLS": return pulsePink
        case "PLSX": return pulseCyan
        case "INC": return Color(red: 1, green: 0.75, blue: 0.2)
        case "PRVX": return Color(red: 0.72, green: 0.45, blue: 1)
        default:
            let palette = [hexOrange, pulsePink, pulseCyan, Color.mint, Color.purple]
            return palette[index % palette.count]
        }
    }
}
