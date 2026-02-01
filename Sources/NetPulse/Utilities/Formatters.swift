import Foundation

enum Formatters {

    /// Format bytes-per-second into a human-readable speed string.
    static func formatSpeed(_ bps: Double) -> String {
        guard bps >= 0 else { return "0 B/s" }

        switch bps {
        case 1_000_000_000...:
            return String(format: "%.1f GB/s", bps / 1_000_000_000)
        case 1_000_000...:
            let v = bps / 1_000_000
            return String(format: v >= 100 ? "%.0f MB/s" : "%.1f MB/s", v)
        case 1_000...:
            let v = bps / 1_000
            return String(format: v >= 100 ? "%.0f KB/s" : "%.1f KB/s", v)
        default:
            return String(format: "%.0f B/s", bps)
        }
    }

    /// Compact speed for chart Y-axis labels.
    static func formatSpeedCompact(_ bps: Double) -> String {
        switch bps {
        case 1_000_000_000...: return String(format: "%.1fG", bps / 1_000_000_000)
        case 1_000_000...:     return String(format: "%.1fM", bps / 1_000_000)
        case 1_000...:         return String(format: "%.0fK", bps / 1_000)
        default:               return String(format: "%.0fB", bps)
        }
    }

    /// Format millisecond latency.
    static func formatLatency(_ ms: Double) -> String {
        if ms < 1   { return String(format: "%.2f ms", ms) }
        if ms < 10  { return String(format: "%.1f ms", ms) }
        return String(format: "%.0f ms", ms)
    }

    /// Interval label for the settings picker.
    static func intervalLabel(_ t: TimeInterval) -> String {
        t == 1.0 ? "1 s" : t == 2.0 ? "2 s" : "5 s"
    }
}
