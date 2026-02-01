import Foundation

// MARK: - Data types

struct PingResult: Identifiable {
    let id = UUID()
    let host: String
    let latency: Double?   // ms – nil means timeout / error
    let timestamp: Date

    var status: PingStatus {
        guard let ms = latency else { return .failed }
        if ms < 50  { return .good }
        if ms < 150 { return .moderate }
        return .poor
    }
}

enum PingStatus: String {
    case good, moderate, poor, failed
}

// MARK: - PingService

/// Periodically pings a list of hosts using `/sbin/ping` and publishes the
/// latest result for each host.
final class PingService: ObservableObject {

    @Published var results: [String: PingResult] = [:]

    private var timer: Timer?
    private var hosts: [String] = Constants.defaultPingHosts
    private let queue = DispatchQueue(label: "com.netpulse.ping", qos: .utility)

    // MARK: Lifecycle

    func start(hosts: [String]) {
        self.hosts = hosts
        stop()
        pingAll()
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.pingAll()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func updateHosts(_ newHosts: [String]) {
        hosts = newHosts
        // Drop stale results
        results = results.filter { newHosts.contains($0.key) }
        pingAll()
    }

    // MARK: Pinging

    private func pingAll() {
        for host in hosts { ping(host) }
    }

    private func ping(_ host: String) {
        queue.async { [weak self] in
            let result = Self.executePing(host: host)
            DispatchQueue.main.async { self?.results[host] = result }
        }
    }

    /// Run `/sbin/ping -c1 -W3000 <host>` and parse the RTT.
    static func executePing(host: String) -> PingResult {
        let proc = Process()
        let pipe = Pipe()
        proc.executableURL = URL(fileURLWithPath: "/sbin/ping")
        proc.arguments = ["-c", "1", "-W", "3000", host]
        proc.standardOutput = pipe
        proc.standardError  = pipe

        do {
            try proc.run()
            proc.waitUntilExit()

            let data   = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""

            if proc.terminationStatus == 0, let ms = parseRTT(output) {
                return PingResult(host: host, latency: ms, timestamp: Date())
            }
            return PingResult(host: host, latency: nil, timestamp: Date())
        } catch {
            return PingResult(host: host, latency: nil, timestamp: Date())
        }
    }

    /// Match `time=12.345 ms` or `time<1 ms` in ping output.
    private static func parseRTT(_ text: String) -> Double? {
        let pattern = #"time[=<](\d+\.?\d*)\s*ms"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text,
                                           range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return Double(text[range])
    }
}
