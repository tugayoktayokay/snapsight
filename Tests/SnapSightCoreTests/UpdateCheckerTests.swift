import XCTest
@testable import SnapSightCore

final class UpdateCheckerTests: XCTestCase {
    func testSemanticVersionOrdering() {
        XCTAssertTrue(SemanticVersion(parsing: "v1.0.0")! < SemanticVersion(parsing: "1.1.0")!)
        XCTAssertTrue(SemanticVersion(parsing: "1.2.0")! < SemanticVersion(parsing: "v1.10.0")!)
        XCTAssertEqual(SemanticVersion(parsing: "v1.2.0-beta"), SemanticVersion(major: 1, minor: 2, patch: 0))
        XCTAssertNil(SemanticVersion(parsing: "invalid"))
    }

    func testParseReleasePrefersDMGAsset() throws {
        let json = """
        {
          "tag_name": "v2.0.0",
          "name": "SnapSight v2.0.0",
          "body": "Notes",
          "html_url": "https://github.com/tugayoktayokay/snapsight/releases/tag/v2.0.0",
          "assets": [
            {
              "name": "SnapSight-2.0.0-macos.zip",
              "browser_download_url": "https://github.com/tugayoktayokay/snapsight/releases/download/v2.0.0/SnapSight-2.0.0-macos.zip"
            },
            {
              "name": "SnapSight-2.0.0-macos.dmg",
              "browser_download_url": "https://github.com/tugayoktayokay/snapsight/releases/download/v2.0.0/SnapSight-2.0.0-macos.dmg"
            }
          ]
        }
        """.data(using: .utf8)!
        let info = try UpdateChecker.parseRelease(from: json)
        XCTAssertEqual(info.version, "2.0.0")
        XCTAssertEqual(info.assetName, "SnapSight-2.0.0-macos.dmg")
        XCTAssertEqual(UpdateChecker.evaluate(currentVersion: "1.0.0", latest: info), .updateAvailable(info))
        XCTAssertEqual(UpdateChecker.evaluate(currentVersion: "2.0.0", latest: info), .upToDate(currentVersion: "2.0.0"))
    }
}
