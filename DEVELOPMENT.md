# Development Guide

## Prerequisites

- macOS 13+
- Xcode 15+
- XcodeGen: `brew install xcodegen`

## Build

XcodeGen + xcodebuild produces the `.app` bundle with the right Info.plist settings. SPM is used for tests.

```bash
xcodegen generate
xcodebuild -project WiFive.xcodeproj -scheme WiFive -configuration Debug build
```

## Test

```bash
swift test
```

## Architecture

```text
WiFiveCore
├── AppConfiguration.swift # Runtime configuration model
├── Debouncer.swift        # Coalesces bursty Wi-Fi events
├── Logger.swift           # File logging to ~/Library/Logs/Wi-five/wifive.log
└── TriggerPolicy.swift    # Pure SSID transition decision logic

WiFiveApp
├── ConfigurationStore.swift # UserDefaults-backed settings
├── WiFiveAppMain.swift      # @main, single-instance lock, accessory app
├── AppDelegate.swift        # Menu bar UI and trigger orchestration
├── Runtime.swift            # CoreWLAN observer, script runner, login item manager
└── Info.plist               # Menu-bar app and Location Services usage string
```

## Behavior

Wi-five subscribes to CoreWLAN SSID and link-change events. On each event it reads the current SSID, compares it with the previous SSID, and runs the configured script only when the app has newly joined the configured target network and no script run is already active.

## Persistence

| Data | Location |
|---|---|
| Logs | `~/Library/Logs/Wi-five/wifive.log` |
| Launch at login | `SMAppService.mainApp` |

## Generated files

Do not commit generated Xcode projects or build products. Regenerate them with:

```bash
xcodegen generate
```
