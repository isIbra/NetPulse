import AppKit
import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var eventMonitor: Any?

    // Shared model layer
    private let networkMonitor = NetworkMonitor()
    private let pingService    = PingService()
    private let speedTracker   = SpeedTracker()

    private var menuBarTimer: Timer?

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Notification permission
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }

        // ── Status item ────────────────────────────────────────────────
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let btn = statusItem.button {
            btn.font   = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
            btn.title  = "↓ — ↑ —"
            btn.action = #selector(togglePopover)
            btn.target = self
        }

        // ── Popover ───────────────────────────────────────────────────
        popover = NSPopover()
        popover.contentSize = NSSize(width: 360, height: 500)
        popover.behavior    = .transient
        popover.animates    = true
        popover.contentViewController = NSHostingController(
            rootView: PopoverView(
                networkMonitor: networkMonitor,
                pingService: pingService,
                speedTracker: speedTracker,
                onQuit: { NSApp.terminate(nil) }
            )
        )

        // Close popover on outside click
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.popover.performClose(nil)
        }

        // ── Start services ─────────────────────────────────────────────
        networkMonitor.start()

        let hosts = loadHosts()
        pingService.start(hosts: hosts)

        startMenuBarTimer()
    }

    func applicationWillTerminate(_ notification: Notification) {
        networkMonitor.stop()
        pingService.stop()
        menuBarTimer?.invalidate()
        if let m = eventMonitor { NSEvent.removeMonitor(m) }
    }

    // MARK: - Menu bar refresh

    private func startMenuBarTimer() {
        menuBarTimer?.invalidate()
        let interval = UserDefaults.standard.double(forKey: Constants.Keys.refreshInterval)
        let dt = interval > 0 ? interval : Constants.defaultRefreshInterval

        menuBarTimer = Timer.scheduledTimer(withTimeInterval: dt, repeats: true) { [weak self] _ in
            self?.refreshMenuBar()
        }
        refreshMenuBar() // immediate first tick
    }

    private func refreshMenuBar() {
        let dl = networkMonitor.downloadSpeed
        let ul = networkMonitor.uploadSpeed
        speedTracker.record(download: dl, upload: ul)

        let showUpload = UserDefaults.standard.object(forKey: Constants.Keys.showUploadInMenuBar) == nil
            ? true
            : UserDefaults.standard.bool(forKey: Constants.Keys.showUploadInMenuBar)

        var title = "↓ \(Formatters.formatSpeed(dl))"
        if showUpload { title += "  ↑ \(Formatters.formatSpeed(ul))" }

        DispatchQueue.main.async { [weak self] in
            self?.statusItem.button?.title = title
        }
    }

    // MARK: - Popover toggle

    @objc private func togglePopover() {
        guard let btn = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: btn.bounds, of: btn, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    // MARK: - Helpers

    private func loadHosts() -> [String] {
        if let h = UserDefaults.standard.stringArray(forKey: Constants.Keys.pingHosts), !h.isEmpty {
            return h
        }
        return Constants.defaultPingHosts
    }
}
