import Foundation
import WiFiveCore

final class ConfigurationStore {
    private enum Keys {
        static let targetSSID = "targetSSID"
        static let scriptPath = "scriptPath"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var configuration: AppConfiguration {
        AppConfiguration(
            targetSSID: defaults.string(forKey: Keys.targetSSID),
            scriptPath: defaults.string(forKey: Keys.scriptPath)
        )
    }

    func setTargetSSID(_ targetSSID: String?) {
        defaults.set(targetSSID, forKey: Keys.targetSSID)
    }

    func setScriptPath(_ scriptPath: String?) {
        defaults.set(scriptPath, forKey: Keys.scriptPath)
    }
}
