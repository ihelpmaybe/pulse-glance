import SwiftUI

struct GlanceView: View {
    let hexPrimary: String
    let hexSecondary: String
    let plsPrimary: String
    let chainStatus: String

    var body: some View {
        VStack(spacing: 6) {
            Text("Pulse Glance")
                .font(.headline)
                .foregroundStyle(Color(red: 1, green: 0.24, blue: 0))
            Text("HEX \(hexPrimary)")
                .font(.body)
            Text(hexSecondary)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text("PLS \(plsPrimary)")
                .font(.body)
            Text("Chain · \(chainStatus)")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

#Preview {
    GlanceView(
        hexPrimary: "142d left",
        hexSecondary: "sample · not live",
        plsPrimary: "—",
        chainStatus: "unknown"
    )
}
