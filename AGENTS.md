# Wi-five — Agent Instructions

## What this project is

macOS menu bar utility that listens for Wi-Fi SSID changes and runs a configured script when joining a target network.
Swift 5.9, macOS 13+, no external dependencies.

## Key files

- `DEVELOPMENT.md` — build, test, architecture, generated files.
- `README.md` — user-facing manual.
- `project.yml` — XcodeGen spec. Source of truth for the app bundle, version, and bundle IDs.
- `Package.swift` — SPM manifest. Used mainly for `swift test`.

## Rules

- Keep the project lean. Do not reintroduce Deskjockey display-management code.
- Put pure decision logic in `WiFiveCore` with tests.
- Put macOS-specific CoreWLAN, AppKit, and ServiceManagement code in `WiFiveApp`.
- If modifying files in `WiFiveCore`, run `swift test` afterward.
- The XcodeGen project (`project.yml`) is the source of truth for the Xcode build, not `Package.swift`.
