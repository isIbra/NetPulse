import Foundation

enum Constants {
    static let appName = "NetPulse"
    static let appVersion = "1.0.0"
    static let defaultPingHosts: [String] = ["1.1.1.1", "8.8.8.8"]
    static let defaultRefreshInterval: TimeInterval = 1.0
    static let availableIntervals: [TimeInterval] = [1.0, 2.0, 5.0]
    static let chartHistoryDuration: TimeInterval = 60 * 60 // 60 minutes
    static let maxChartSamples: Int = 720

    enum Keys {
        static let pingHosts = "NetPulse.pingHosts"
        static let refreshInterval = "NetPulse.refreshInterval"
        static let showUploadInMenuBar = "NetPulse.showUploadInMenuBar"
        static let launchAtLogin = "NetPulse.launchAtLogin"
    }
}
