import XCTest
@testable import WiFiveCore

final class AppConfigurationTests: XCTestCase {
    func testTrimsConfiguredValues() {
        let configuration = AppConfiguration(
            targetSSID: " TargetNetwork ",
            scriptPath: " /tmp/run-script.sh "
        )

        XCTAssertEqual(configuration.targetSSID, "TargetNetwork")
        XCTAssertEqual(configuration.scriptPath, "/tmp/run-script.sh")
        XCTAssertTrue(configuration.canRun)
    }

    func testBlankValuesAreTreatedAsMissing() {
        let configuration = AppConfiguration(targetSSID: " ", scriptPath: "")

        XCTAssertNil(configuration.targetSSID)
        XCTAssertNil(configuration.scriptPath)
        XCTAssertFalse(configuration.canRun)
    }
}
