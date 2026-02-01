import SwiftUI

struct PopoverView: View {
    @ObservedObject var networkMonitor: NetworkMonitor
    @ObservedObject var pingService: PingService
    @ObservedObject var speedTracker: SpeedTracker

    let onQuit: () -> Void

    @AppStorage(Constants.Keys.pingHosts) private var storedHostsData: Data = {
        // Encode default hosts so @AppStorage has a sensible default
        (try? JSONEncoder().encode(Constants.defaultPingHosts)) ?? Data()
    }()

    @State private var showSettings = false

    /// Decoded host list used for iteration.
    private var pingHosts: [String] {
        if let arr = UserDefaults.standard.stringArray(forKey: Constants.Keys.pingHosts), !arr.isEmpty {
            return arr
        }
        return Constants.defaultPingHosts
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            if showSettings {
                SettingsView(onHostsChanged: { newHosts in
                    pingService.updateHosts(newHosts)
                })
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                mainContent
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            Divider()
            footer
        }
        .frame(width: 360, height: 500)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Image(systemName: "network")
                .font(.title3).foregroundStyle(.blue)
            Text("NetPulse")
                .font(.headline).fontWeight(.semibold)
            Spacer()
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { showSettings.toggle() }
            } label: {
                Image(systemName: showSettings ? "xmark.circle.fill" : "gearshape")
                    .font(.title3).foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(showSettings ? "Close Settings" : "Settings")
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }

    // MARK: - Main content

    private var mainContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                connectionBanner
                speedCards
                pingSection
                chartSection
                statsRow
            }
            .padding(16)
        }
    }

    // MARK: Connection status

    private var connectionBanner: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(networkMonitor.isConnected ? Color.green : Color.red)
                .frame(width: 10, height: 10)
                .shadow(color: (networkMonitor.isConnected ? Color.green : Color.red).opacity(0.5),
                        radius: 4)

            Text(networkMonitor.isConnected ? "Connected" : "Disconnected")
                .font(.subheadline.weight(.medium))

            Text("·").foregroundStyle(.secondary)

            Text(networkMonitor.connectionType)
                .font(.subheadline).foregroundStyle(.secondary)

            Spacer()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10)
            .fill(networkMonitor.isConnected
                  ? Color.green.opacity(0.08)
                  : Color.red.opacity(0.08)))
    }

    // MARK: Speed cards

    private var speedCards: some View {
        HStack(spacing: 12) {
            SpeedCard(icon: "arrow.down.circle.fill",
                      label: "Download",
                      speed: networkMonitor.downloadSpeed,
                      color: .blue)
            SpeedCard(icon: "arrow.up.circle.fill",
                      label: "Upload",
                      speed: networkMonitor.uploadSpeed,
                      color: .purple)
        }
    }

    // MARK: Ping

    private var pingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .foregroundStyle(.secondary)
                Text("Ping").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
            }

            ForEach(pingHosts, id: \.self) { host in
                PingRowView(host: host, result: pingService.results[host])
            }
        }
    }

    // MARK: Chart

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "chart.xyaxis.line").foregroundStyle(.secondary)
                Text("Speed History").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                Text("Last 60 min").font(.caption2).foregroundStyle(.tertiary)
            }
            SpeedChartView(samples: speedTracker.samples)
                .frame(height: 100)
        }
    }

    // MARK: Stats

    private var statsRow: some View {
        HStack(spacing: 0) {
            StatPill(label: "Peak ↓", value: Formatters.formatSpeed(speedTracker.peakDownload))
            StatPill(label: "Peak ↑", value: Formatters.formatSpeed(speedTracker.peakUpload))
            StatPill(label: "Avg ↓",  value: Formatters.formatSpeed(speedTracker.avgDownload))
            StatPill(label: "Avg ↑",  value: Formatters.formatSpeed(speedTracker.avgUpload))
        }
        .font(.caption2)
    }

    // MARK: Footer

    private var footer: some View {
        HStack {
            Text("v\(Constants.appVersion)")
                .font(.caption2).foregroundStyle(.tertiary)
            Spacer()
            Button("Quit", action: onQuit)
                .font(.caption).buttonStyle(.plain).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
    }
}

// MARK: - Sub-views

private struct SpeedCard: View {
    let icon: String
    let label: String
    let speed: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon).foregroundStyle(color)
                Text(label).font(.caption).foregroundStyle(.secondary)
            }
            Text(Formatters.formatSpeed(speed))
                .font(.system(.title3, design: .monospaced, weight: .bold))
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(color.opacity(0.06)))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(color.opacity(0.12), lineWidth: 1))
    }
}

private struct StatPill: View {
    let label: String
    let value: String
    var body: some View {
        VStack(spacing: 2) {
            Text(label).foregroundStyle(.tertiary)
            Text(value).fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}
