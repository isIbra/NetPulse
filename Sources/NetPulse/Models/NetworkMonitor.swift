import Foundation
import Network
import UserNotifications
import Darwin  // getifaddrs, if_data

// MARK: - NetworkMonitor

/// Tracks connection status via NWPathMonitor and measures interface-level
/// throughput by polling ``getifaddrs`` for cumulative byte counters.
final class NetworkMonitor: ObservableObject {

    // Published state -------------------------------------------------------
    @Published var isConnected: Bool = true
    @Published var connectionType: String = "Unknown"
    @Published var downloadSpeed: Double = 0   // B/s
    @Published var uploadSpeed: Double   = 0   // B/s

    // Internal --------------------------------------------------------------
    private let pathMonitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.netpulse.pathmonitor")
    private var speedTimer: Timer?

    private var prevRx: UInt64 = 0
    private var prevTx: UInt64 = 0
    private var prevTimestamp = Date()
    private var wasConnected = true

    // MARK: Lifecycle

    func start() {
        // 1. Path monitor – connection status & type
        pathMonitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async { self?.handlePathUpdate(path) }
        }
        pathMonitor.start(queue: monitorQueue)

        // 2. Seed byte counters
        let (rx, tx) = Self.totalInterfaceBytes()
        prevRx = rx
        prevTx = tx
        prevTimestamp = Date()

        // 3. Timer-driven throughput sampling (always 1 s for accuracy;
        //    the *menu-bar* refresh rate is separate)
        speedTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.sampleSpeed()
        }
    }

    func stop() {
        pathMonitor.cancel()
        speedTimer?.invalidate()
        speedTimer = nil
    }

    // MARK: Path handling

    private func handlePathUpdate(_ path: NWPath) {
        let connected = path.status == .satisfied

        if wasConnected && !connected {
            postNotification(title: "Network Disconnected",
                             body: "Your internet connection has been lost.")
        } else if !wasConnected && connected {
            postNotification(title: "Network Restored",
                             body: "Your internet connection is back online.")
        }
        wasConnected = connected
        isConnected  = connected

        if      path.usesInterfaceType(.wifi)          { connectionType = "Wi-Fi" }
        else if path.usesInterfaceType(.wiredEthernet)  { connectionType = "Ethernet" }
        else if path.usesInterfaceType(.cellular)       { connectionType = "Cellular" }
        else { connectionType = connected ? "Other" : "Disconnected" }
    }

    // MARK: Speed sampling

    private func sampleSpeed() {
        let (rx, tx) = Self.totalInterfaceBytes()
        let now = Date()
        let dt  = now.timeIntervalSince(prevTimestamp)
        guard dt > 0 else { return }

        let dlDelta = rx >= prevRx ? Double(rx - prevRx) : Double(rx)
        let ulDelta = tx >= prevTx ? Double(tx - prevTx) : Double(tx)

        prevRx = rx; prevTx = tx; prevTimestamp = now

        DispatchQueue.main.async { [weak self] in
            self?.downloadSpeed = dlDelta / dt
            self?.uploadSpeed   = ulDelta / dt
        }
    }

    // MARK: Interface bytes (getifaddrs)

    /// Sum ifi_ibytes / ifi_obytes across physical interfaces (en*, bridge*).
    static func totalInterfaceBytes() -> (rx: UInt64, tx: UInt64) {
        var totalRx: UInt64 = 0
        var totalTx: UInt64 = 0

        var addrsPtr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&addrsPtr) == 0, let first = addrsPtr else { return (0, 0) }
        defer { freeifaddrs(addrsPtr) }

        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let addr = cursor {
            let name = String(cString: addr.pointee.ifa_name)
            // Count real network interfaces only
            if name.hasPrefix("en") || name.hasPrefix("bridge") ||
               name.hasPrefix("pdp_ip") || name.hasPrefix("utun") {
                if let data = addr.pointee.ifa_data {
                    let stats = data.assumingMemoryBound(to: if_data.self).pointee
                    totalRx += UInt64(stats.ifi_ibytes)
                    totalTx += UInt64(stats.ifi_obytes)
                }
            }
            cursor = addr.pointee.ifa_next
        }
        return (totalRx, totalTx)
    }

    // MARK: Notifications

    private func postNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body  = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: UUID().uuidString,
                                        content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }
}
