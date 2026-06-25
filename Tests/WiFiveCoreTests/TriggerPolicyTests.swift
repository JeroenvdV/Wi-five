import XCTest
@testable import WiFiveCore

final class TriggerPolicyTests: XCTestCase {
    func testTriggersWhenJoiningTargetSSID() {
        let policy = TriggerPolicy(targetSSID: "TargetNetwork")

        XCTAssertTrue(
            policy.shouldRun(
                currentSSID: "TargetNetwork",
                lastSSID: "OtherNetwork",
                isRunning: false
            )
        )
    }

    func testDoesNotTriggerWhenAlreadyOnTargetSSID() {
        let policy = TriggerPolicy(targetSSID: "TargetNetwork")

        XCTAssertFalse(
            policy.shouldRun(
                currentSSID: "TargetNetwork",
                lastSSID: "TargetNetwork",
                isRunning: false
            )
        )
    }

    func testDoesNotTriggerForOtherSSID() {
        let policy = TriggerPolicy(targetSSID: "TargetNetwork")

        XCTAssertFalse(
            policy.shouldRun(
                currentSSID: "OtherNetwork",
                lastSSID: nil,
                isRunning: false
            )
        )
    }

    func testDoesNotTriggerWhileScriptIsRunning() {
        let policy = TriggerPolicy(targetSSID: "TargetNetwork")

        XCTAssertFalse(
            policy.shouldRun(
                currentSSID: "TargetNetwork",
                lastSSID: nil,
                isRunning: true
            )
        )
    }

    func testDoesNotTriggerWithoutConfiguredSSID() {
        let policy = TriggerPolicy(targetSSID: nil)

        XCTAssertFalse(
            policy.shouldRun(
                currentSSID: "TargetNetwork",
                lastSSID: nil,
                isRunning: false
            )
        )
    }
}
