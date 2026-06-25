import AppKit
import WiFiveCore

@MainActor
final class AppDelegate: NSObject {
    private let logger: Logger = FileLogger()
    private let ssidProvider: WiFiSSIDProviding = CoreWLANSSIDProvider()
    private let loginItemManager = LoginItemManager()
    private let scriptRunner: ScriptRunner
    private let configurationStore = ConfigurationStore()
    private let debouncer = Debouncer(delay: 0.5)

    private var statusItem: NSStatusItem?
    private var launchAtLoginMenuItem: NSMenuItem?
    private var wifiObserver: WiFiSSIDObserver?
    private var lastSSID: String?
    private var lastRunAt: Date?
    private var lastRunStatus = "Never run"

    override init() {
        scriptRunner = ScriptRunner(logger: logger)
        super.init()
    }

    func start() {
        lastSSID = ssidProvider.currentSSID
        logger.info("Wi-five started; initialSSID=\(lastSSID ?? "nil")")
        configureStatusItem()
        refreshMenu()

        wifiObserver = WiFiSSIDObserver(logger: logger) { [weak self] in
            self?.handleWiFiChange()
        }
        evaluateSSIDChange(reason: "startup")
    }

    func showMenu() {
        guard let button = statusItem?.button else { return }
        button.performClick(nil)
    }

    private func configureStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item

        if let button = item.button {
            button.image = NSImage(
                systemSymbolName: "wifi",
                accessibilityDescription: "Wi-five"
            )
        }

        item.menu = NSMenu()
        item.menu?.delegate = self
    }

    private func refreshMenu() {
        guard let menu = statusItem?.menu else { return }
        menu.removeAllItems()

        let ssid = ssidProvider.currentSSID
        let statusItem = NSMenuItem(
            title: "SSID: \(ssid ?? "unknown")",
            action: nil,
            keyEquivalent: ""
        )
        statusItem.isEnabled = false
        menu.addItem(statusItem)

        let configuration = configurationStore.configuration
        let targetItem = NSMenuItem(
            title: "Target: \(configuration.targetSSID ?? "not configured")",
            action: nil,
            keyEquivalent: ""
        )
        targetItem.isEnabled = false
        menu.addItem(targetItem)

        let scriptItem = NSMenuItem(
            title: "Script: \(configuration.scriptPath ?? "not configured")",
            action: nil,
            keyEquivalent: ""
        )
        scriptItem.isEnabled = false
        menu.addItem(scriptItem)

        let runItem = NSMenuItem(
            title: "Last run: \(lastRunTitle())",
            action: nil,
            keyEquivalent: ""
        )
        runItem.isEnabled = false
        menu.addItem(runItem)

        menu.addItem(.separator())
        let runNowItem = NSMenuItem(
            title: "Run Script Now",
            action: #selector(runScriptNow),
            keyEquivalent: "r"
        )
        runNowItem.target = self
        runNowItem.isEnabled = !scriptRunner.isRunning && configuration.canRun
        menu.addItem(runNowItem)

        let configureTargetItem = NSMenuItem(
            title: "Set Target SSID…",
            action: #selector(setTargetSSID),
            keyEquivalent: ""
        )
        configureTargetItem.target = self
        menu.addItem(configureTargetItem)

        let configureScriptItem = NSMenuItem(
            title: "Set Script Path…",
            action: #selector(setScriptPath),
            keyEquivalent: ""
        )
        configureScriptItem.target = self
        menu.addItem(configureScriptItem)

        let openLogsItem = NSMenuItem(
            title: "Open Log Folder",
            action: #selector(openLogFolder),
            keyEquivalent: ""
        )
        openLogsItem.target = self
        menu.addItem(openLogsItem)

        menu.addItem(.separator())
        let launchItem = NSMenuItem(
            title: "Launch at Login",
            action: #selector(toggleLaunchAtLogin),
            keyEquivalent: ""
        )
        launchItem.target = self
        launchItem.state = loginItemManager.isEnabled ? .on : .off
        launchAtLoginMenuItem = launchItem
        menu.addItem(launchItem)

        menu.addItem(.separator())
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let quitItem = NSMenuItem(
            title: "Quit Wi-five v\(version)",
            action: #selector(quit),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        updateStatusIcon(currentSSID: ssid)
    }

    private func handleWiFiChange() {
        debouncer.schedule { [weak self] in
            Task { @MainActor in
                self?.evaluateSSIDChange(reason: "wifi event")
            }
        }
    }

    private func evaluateSSIDChange(reason: String) {
        let currentSSID = ssidProvider.currentSSID
        let configuration = configurationStore.configuration
        let policy = TriggerPolicy(targetSSID: configuration.targetSSID)
        logger.info(
            "Evaluating \(reason); currentSSID=\(currentSSID ?? "nil"), "
                + "lastSSID=\(lastSSID ?? "nil"), isRunning=\(scriptRunner.isRunning)"
        )

        if policy.shouldRun(
            currentSSID: currentSSID,
            lastSSID: lastSSID,
            isRunning: scriptRunner.isRunning
        ) {
            logger.info("Target SSID joined; running configured script")
            runConfiguredScript()
        }

        lastSSID = currentSSID
        refreshMenu()
    }

    private func runConfiguredScript() {
        let configuration = configurationStore.configuration
        guard let scriptPath = configuration.scriptPath else {
            lastRunStatus = "Script not configured"
            logger.warn("No script path configured")
            refreshMenu()
            return
        }

        lastRunStatus = "Running"
        lastRunAt = Date()
        refreshMenu()

        scriptRunner.run(scriptURL: URL(fileURLWithPath: scriptPath)) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let scriptResult):
                lastRunStatus = "Exited \(scriptResult.exitCode)"
                logger.info(
                    "Script finished with exitCode=\(scriptResult.exitCode), "
                        + "stdout=\(scriptResult.output), stderr=\(scriptResult.errorOutput)"
                )
            case .failure(let error):
                lastRunStatus = "Failed"
                logger.error("Script failed: \(error.localizedDescription)")
            }
            refreshMenu()
        }
    }

    private func lastRunTitle() -> String {
        guard let lastRunAt else {
            return lastRunStatus
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        let timeAgo = formatter.localizedString(for: lastRunAt, relativeTo: Date())
        return "\(lastRunStatus) · \(timeAgo)"
    }

    private func updateStatusIcon(currentSSID: String?) {
        guard let button = statusItem?.button else { return }
        let targetSSID = configurationStore.configuration.targetSSID
        button.contentTintColor = currentSSID == targetSSID ? .systemGreen : nil
    }

    @objc private func runScriptNow() {
        logger.info("User requested script run")
        runConfiguredScript()
    }

    @objc private func setTargetSSID() {
        let currentValue = configurationStore.configuration.targetSSID ?? ""
        promptForValue(
            title: "Set Target SSID",
            message: "Enter the Wi-Fi network name that should trigger the script.",
            currentValue: currentValue
        ) { [weak self] value in
            self?.configurationStore.setTargetSSID(value)
            self?.logger.info("Updated target SSID configuration")
            self?.refreshMenu()
        }
    }

    @objc private func setScriptPath() {
        let currentValue = configurationStore.configuration.scriptPath ?? ""
        promptForValue(
            title: "Set Script Path",
            message: "Enter the absolute path to the executable script to run.",
            currentValue: currentValue
        ) { [weak self] value in
            self?.configurationStore.setScriptPath(value)
            self?.logger.info("Updated script path configuration")
            self?.refreshMenu()
        }
    }

    private func promptForValue(
        title: String,
        message: String,
        currentValue: String,
        completion: (String?) -> Void
    ) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")

        let textField = NSTextField(frame: NSRect(x: 0, y: 0, width: 360, height: 24))
        textField.stringValue = currentValue
        alert.accessoryView = textField

        let response = alert.runModal()
        guard response == .alertFirstButtonReturn else { return }
        completion(textField.stringValue)
    }

    @objc private func openLogFolder() {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("Logs", isDirectory: true)
            .appendingPathComponent("Wi-five", isDirectory: true)
        NSWorkspace.shared.open(url)
    }

    @objc private func toggleLaunchAtLogin() {
        let shouldEnable = launchAtLoginMenuItem?.state != .on
        do {
            try loginItemManager.setEnabled(shouldEnable)
            launchAtLoginMenuItem?.state = shouldEnable ? .on : .off
            logger.info("Launch at Login set to \(shouldEnable)")
        } catch {
            logger.error("Failed to change launch-at-login state: \(error)")
            launchAtLoginMenuItem?.state = loginItemManager.isEnabled ? .on : .off
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

extension AppDelegate: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        refreshMenu()
    }
}
