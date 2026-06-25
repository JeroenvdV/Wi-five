import Foundation

public struct TriggerPolicy: Equatable {
    public let targetSSID: String?

    public init(targetSSID: String?) {
        self.targetSSID = targetSSID
    }

    public func shouldRun(currentSSID: String?, lastSSID: String?, isRunning: Bool) -> Bool {
        guard let targetSSID else { return false }
        return currentSSID == targetSSID && lastSSID != targetSSID && !isRunning
    }
}
