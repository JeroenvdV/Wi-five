import Foundation

public struct AppConfiguration: Equatable {
    public let targetSSID: String?
    public let scriptPath: String?

    public init(targetSSID: String?, scriptPath: String?) {
        self.targetSSID = targetSSID?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        self.scriptPath = scriptPath?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
    }

    public var canRun: Bool {
        targetSSID != nil && scriptPath != nil
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
