# <img src="https://developer.apple.com/assets/elements/icons/sf-symbols/sf-symbols-96x96_2x.png" width="28" align="top" /> NetPulse

**Real-time network speed & ping monitor for your Mac menu bar.**

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue?logo=apple)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange?logo=swift)
![License: MIT](https://img.shields.io/badge/License-MIT-green)
[![Build](https://github.com/isIbra/NetPulse/actions/workflows/build.yml/badge.svg)](https://github.com/isIbra/NetPulse/actions/workflows/build.yml)

<p align="center">
  <img src="https://via.placeholder.com/680x420?text=Screenshot+Coming+Soon" alt="NetPulse screenshot" width="680" />
</p>

---

## ✨ Features

| | |
|---|---|
| 📊 **Live Speed** | Download & upload in the menu bar, updating every 1–5 s |
| 🏓 **Ping Monitor** | Latency to configurable hosts with colour-coded results |
| 📈 **60-min Chart** | Speed history via Swift Charts (macOS 14+) or custom Path fallback |
| 🔔 **Drop Alerts** | macOS notifications on disconnect / reconnect |
| ⚙️ **Settings** | Ping hosts · refresh interval · show/hide upload · launch at login |
| 🫥 **Menu-bar only** | No dock icon – runs as `LSUIElement` |

### Ping colour coding

| Colour | Latency |
|--------|---------|
| 🟢 Green | < 50 ms |
| 🟡 Yellow | < 150 ms |
| 🔴 Red | ≥ 150 ms / timeout |

---

## 📦 Install

### From Releases

1. Download the latest `NetPulse-macos-arm64.tar.gz` from [**Releases**](https://github.com/isIbra/NetPulse/releases)
2. Extract → drag **NetPulse.app** to `/Applications`
3. Launch & allow notifications when prompted

### Build from source

> Requires **macOS 13+** and **Xcode 15+** (Swift 5.9)

```bash
git clone https://github.com/isIbra/NetPulse.git
cd NetPulse
swift build -c release

# Create app bundle
mkdir -p NetPulse.app/Contents/MacOS
cp .build/release/NetPulse NetPulse.app/Contents/MacOS/
cp Resources/Info.plist   NetPulse.app/Contents/
open NetPulse.app
```

---

## 🏗 Architecture

```
Sources/NetPulse/
├── NetPulseApp.swift              Entry point
├── AppDelegate.swift              NSStatusItem · popover · timers
├── Views/
│   ├── PopoverView.swift          Main popover (cards, ping, chart)
│   ├── SpeedChartView.swift       Charts (macOS 14+) + Path fallback
│   ├── PingRowView.swift          Colour-coded ping row
│   └── SettingsView.swift         Settings panel
├── Models/
│   ├── NetworkMonitor.swift       NWPathMonitor + getifaddrs speed
│   ├── PingService.swift          /sbin/ping wrapper
│   └── SpeedTracker.swift         60-min sample ring buffer
└── Utilities/
    ├── Formatters.swift           Speed / latency formatters
    └── Constants.swift            Defaults & UserDefaults keys
```

| Concern | Implementation |
|---------|---------------|
| Speed measurement | `getifaddrs()` → cumulative `ifi_ibytes` / `ifi_obytes` deltas |
| Connection status | `NWPathMonitor` (Network framework) |
| Ping | `/sbin/ping -c1 -W3000` parsed via regex |
| Menu bar | `NSStatusItem` (AppKit) |
| Popover UI | SwiftUI |
| Launch at login | `SMAppService` (macOS 13+) |
| Notifications | `UserNotifications` |

---

## 📄 License

[MIT](LICENSE)
