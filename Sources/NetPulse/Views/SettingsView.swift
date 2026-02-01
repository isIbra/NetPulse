import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @AppStorage(Constants.Keys.refreshInterval)   var refreshInterval: Double = Constants.defaultRefreshInterval
    @AppStorage(Constants.Keys.showUploadInMenuBar) var showUpload: Bool = true
    @AppStorage(Constants.Keys.launchAtLogin)      var launchAtLogin: Bool = false

    /// Hosts are stored as a JSON-encoded [String] in UserDefaults.
    @State private var hosts: [String] = {
        if let saved = UserDefaults.standard.stringArray(forKey: Constants.Keys.pingHosts), !saved.isEmpty {
            return saved
        }
        return Constants.defaultPingHosts
    }()
    @State private var newHost: String = ""

    /// Callback so the popover can apply host / interval changes immediately.
    var onHostsChanged: (([String]) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            intervalSection
            displaySection
            hostsSection
            startupSection
            resetButton
        }
        .padding(16)
    }

    // MARK: - Sections

    private var intervalSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Refresh Interval", systemImage: "timer")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)

            Picker("", selection: $refreshInterval) {
                ForEach(Constants.availableIntervals, id: \.self) {
                    Text(Formatters.intervalLabel($0)).tag($0)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }

    private var displaySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Menu Bar", systemImage: "menubar.rectangle")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)

            Toggle("Show upload speed", isOn: $showUpload)
                .toggleStyle(.switch).controlSize(.small)
        }
    }

    private var hostsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Ping Hosts", systemImage: "antenna.radiowaves.left.and.right")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)

            ForEach(Array(hosts.enumerated()), id: \.element) { idx, host in
                HStack {
                    Text(host).font(.system(.body, design: .monospaced))
                    Spacer()
                    Button { removeHost(at: idx) } label: {
                        Image(systemName: "minus.circle.fill").foregroundStyle(.red.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 6)
                    .fill(Color(nsColor: .controlBackgroundColor)))
            }

            HStack(spacing: 8) {
                TextField("Add host (IP or domain)", text: $newHost)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
                    .onSubmit(addHost)

                Button(action: addHost) {
                    Image(systemName: "plus.circle.fill").foregroundStyle(.blue)
                }
                .buttonStyle(.plain)
                .disabled(newHost.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    private var startupSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Startup", systemImage: "power")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)

            Toggle("Launch at login", isOn: $launchAtLogin)
                .toggleStyle(.switch).controlSize(.small)
                .onChange(of: launchAtLogin) { _ in applyLaunchAtLogin() }
        }
    }

    private var resetButton: some View {
        HStack {
            Spacer()
            Button("Reset to Defaults") { resetDefaults() }
                .font(.caption).foregroundStyle(.secondary)
            Spacer()
        }
    }

    // MARK: - Actions

    private func addHost() {
        let h = newHost.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !h.isEmpty, !hosts.contains(h) else { return }
        hosts.append(h)
        newHost = ""
        persistHosts()
    }

    private func removeHost(at idx: Int) {
        hosts.remove(at: idx)
        persistHosts()
    }

    private func persistHosts() {
        UserDefaults.standard.set(hosts, forKey: Constants.Keys.pingHosts)
        onHostsChanged?(hosts)
    }

    private func resetDefaults() {
        hosts = Constants.defaultPingHosts
        refreshInterval = Constants.defaultRefreshInterval
        showUpload = true
        persistHosts()
    }

    private func applyLaunchAtLogin() {
        if #available(macOS 13.0, *) {
            do {
                if launchAtLogin {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("[NetPulse] Launch-at-login error: \(error)")
            }
        }
    }
}
