import CoreWLAN
import Foundation
import ServiceManagement
import WiFiveCore

protocol WiFiSSIDProviding {
    var currentSSID: String? { get }
}

final class CoreWLANSSIDProvider: WiFiSSIDProviding {
    private let client: CWWiFiClient

    init(client: CWWiFiClient = .shared()) {
        self.client = client
    }

    var currentSSID: String? {
        client.interface()?.ssid()
    }
}

final class WiFiSSIDObserver: NSObject, CWEventDelegate {
    private let client: CWWiFiClient
    private let callback: () -> Void
    private let logger: Logger

    init(
        client: CWWiFiClient = .shared(),
        logger: Logger,
        callback: @escaping () -> Void
    ) {
        self.client = client
        self.callback = callback
        self.logger = logger
        super.init()
        client.delegate = self
        startMonitoring(.ssidDidChange)
        startMonitoring(.linkDidChange)
    }

    deinit {
        stopMonitoring(.ssidDidChange)
        stopMonitoring(.linkDidChange)
    }

    func ssidDidChangeForWiFiInterface(withName interfaceName: String) {
        DispatchQueue.main.async { [callback] in
            callback()
        }
    }

    func linkDidChangeForWiFiInterface(withName interfaceName: String) {
        DispatchQueue.main.async { [callback] in
            callback()
        }
    }

    private func startMonitoring(_ type: CWEventType) {
        do {
            try client.startMonitoringEvent(with: type)
            logger.info("Started monitoring Wi-Fi event: \(eventName(type))")
        } catch {
            logger.error("Failed to monitor Wi-Fi event \(eventName(type)): \(error)")
        }
    }

    private func stopMonitoring(_ type: CWEventType) {
        do {
            try client.stopMonitoringEvent(with: type)
        } catch {
            logger.warn("Failed to stop monitoring Wi-Fi event \(eventName(type)): \(error)")
        }
    }

    private func eventName(_ type: CWEventType) -> String {
        switch type {
        case .ssidDidChange:
            return "SSIDDidChange"
        case .linkDidChange:
            return "LinkDidChange"
        default:
            return "CWEventType(\(type.rawValue))"
        }
    }
}

enum ScriptRunError: Error, LocalizedError {
    case scriptMissing(URL)
    case couldNotStart(String)

    var errorDescription: String? {
        switch self {
        case .scriptMissing(let url):
            return "Script does not exist or is not executable: \(url.path)"
        case .couldNotStart(let reason):
            return "Could not start script: \(reason)"
        }
    }
}

struct ScriptResult {
    let exitCode: Int32
    let output: String
    let errorOutput: String
}

final class ScriptRunner {
    private let logger: Logger
    private var process: Process?

    init(logger: Logger) {
        self.logger = logger
    }

    var isRunning: Bool {
        process?.isRunning == true
    }

    func run(scriptURL: URL, completion: @escaping (Result<ScriptResult, Error>) -> Void) {
        guard FileManager.default.isExecutableFile(atPath: scriptURL.path) else {
            completion(.failure(ScriptRunError.scriptMissing(scriptURL)))
            return
        }
        guard !isRunning else {
            logger.warn("Script already running; ignoring duplicate trigger")
            return
        }

        let process = Process()
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.executableURL = scriptURL
        process.standardOutput = outputPipe
        process.standardError = errorPipe
        self.process = process

        process.terminationHandler = { [weak self] terminatedProcess in
            let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            let result = ScriptResult(
                exitCode: terminatedProcess.terminationStatus,
                output: String(data: outputData, encoding: .utf8) ?? "",
                errorOutput: String(data: errorData, encoding: .utf8) ?? ""
            )
            DispatchQueue.main.async {
                self?.process = nil
                completion(.success(result))
            }
        }

        do {
            try process.run()
            logger.info("Started script: \(scriptURL.path)")
        } catch {
            self.process = nil
            completion(.failure(ScriptRunError.couldNotStart(error.localizedDescription)))
        }
    }
}

enum LoginItemError: Error {
    case unsupported
}

final class LoginItemManager {
    var isEnabled: Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return false
    }

    func setEnabled(_ enabled: Bool) throws {
        if #available(macOS 13.0, *) {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return
        }
        throw LoginItemError.unsupported
    }
}
