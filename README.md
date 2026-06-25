# Wi-five

Wi-five is a lean macOS menu bar app that listens for Wi-Fi SSID changes and runs a configured script when you join a configured network.

It exists to replace fragile script-based SSID triggering with a small native app using CoreWLAN events.

## What it does

```text
macOS Wi-Fi SSID event
  -> Wi-five receives CoreWLAN callback
  -> reads current SSID
  -> if newly joined configured target network
  -> runs configured script path
```

Configure the target network name and script path from the menu bar before enabling automatic runs.

## Build

Requires macOS 13+, Xcode 15+, and XcodeGen.

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project WiFive.xcodeproj -scheme WiFive -configuration Release build
```

## Install locally

```bash
pkill -x Wi-five 2>/dev/null
xcodegen generate
xcodebuild -project WiFive.xcodeproj -scheme WiFive -configuration Release build
BUILD_DIR=$(xcodebuild -project WiFive.xcodeproj -scheme WiFive -configuration Release -showBuildSettings 2>/dev/null | awk '/ BUILD_DIR/ {print $3; exit}')
cp -R "$BUILD_DIR/Release/Wi-five.app" /Applications/
open /Applications/Wi-five.app
```

## Logs

Wi-five writes logs to:

```text
~/Library/Logs/Wi-five/wifive.log
```

The menu also has an **Open Log Folder** item.

## Location Services

macOS requires Location Services authorization before apps can read the current Wi-Fi SSID. Wi-five includes a location usage description so macOS can show the permission prompt.

If the menu shows `SSID: unknown`, check:

```text
System Settings -> Privacy & Security -> Location Services -> Wi-five
```

## Development

The project keeps the useful Deskjockey plumbing and drops the display-specific code:

```text
WiFiveCore
├── AppConfiguration.swift
├── Debouncer.swift
├── Logger.swift
└── TriggerPolicy.swift

WiFiveApp
├── ConfigurationStore.swift
├── WiFiveAppMain.swift
├── AppDelegate.swift
├── Runtime.swift
└── Info.plist
```

`project.yml` is the source of truth for the app bundle. `Package.swift` is mainly for `swift test`.

Run tests:

```bash
swift test
```
