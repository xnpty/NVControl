import XCTest
@testable import NVControlCore

final class AppVersionParsingTests: XCTestCase {
    func testRejectsEmptyVersionComponents() {
        for tag in [".1", "v1..2", "1.2.", "1.2.3.-rc1", "1..2+4"] {
            XCTAssertNil(AppVersion(parsing: tag), tag)
        }
    }
}
