import SwiftUI

struct PingRowView: View {
    let host: String
    let result: PingResult?

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(dotColor)
                .frame(width: 8, height: 8)
                .shadow(color: dotColor.opacity(0.5), radius: 3)

            Text(host)
                .font(.system(.body, design: .monospaced))
                .lineLimit(1)

            Spacer()

            if let r = result {
                if let ms = r.latency {
                    Text(Formatters.formatLatency(ms))
                        .font(.system(.body, design: .monospaced, weight: .medium))
                        .foregroundStyle(dotColor)
                } else {
                    Text("timeout")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.red)
                }
            } else {
                Text("—")
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 8)
            .fill(Color(nsColor: .controlBackgroundColor)))
    }

    private var dotColor: Color {
        guard let r = result else { return .gray }
        switch r.status {
        case .good:     return .green
        case .moderate: return .yellow
        case .poor:     return .red
        case .failed:   return .red
        }
    }
}
