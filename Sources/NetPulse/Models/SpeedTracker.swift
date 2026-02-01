import Foundation

// MARK: - SpeedSample

struct SpeedSample: Identifiable {
    let id = UUID()
    let timestamp: Date
    let download: Double   // B/s
    let upload: Double     // B/s
}

// MARK: - SpeedTracker

/// Accumulates speed samples for the chart (last 60 min) and exposes
/// aggregate statistics.
final class SpeedTracker: ObservableObject {

    @Published var samples: [SpeedSample] = []

    private let maxAge: TimeInterval = Constants.chartHistoryDuration
    private let maxCount = Constants.maxChartSamples
    private var tick: Int = 0

    /// Call once per second from the speed-measurement timer.
    /// Only keeps every 5th sample to stay memory-friendly.
    func record(download: Double, upload: Double) {
        tick += 1
        guard tick % 5 == 0 else { return }

        let sample = SpeedSample(timestamp: Date(),
                                 download: download,
                                 upload: upload)

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.samples.append(sample)
            self.trim()
        }
    }

    private func trim() {
        let cutoff = Date().addingTimeInterval(-maxAge)
        samples.removeAll { $0.timestamp < cutoff }
        if samples.count > maxCount {
            samples = Array(samples.suffix(maxCount))
        }
    }

    // MARK: Statistics

    var peakDownload: Double  { samples.map(\.download).max() ?? 0 }
    var peakUpload: Double    { samples.map(\.upload).max()   ?? 0 }

    var avgDownload: Double {
        guard !samples.isEmpty else { return 0 }
        return samples.map(\.download).reduce(0, +) / Double(samples.count)
    }
    var avgUpload: Double {
        guard !samples.isEmpty else { return 0 }
        return samples.map(\.upload).reduce(0, +) / Double(samples.count)
    }
}
