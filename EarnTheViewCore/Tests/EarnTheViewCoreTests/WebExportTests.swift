import XCTest
import Foundation
@testable import EarnTheViewCore

/// The web app's "Copy my data" output (JSON.stringify(S)) must import and round-trip unchanged.
final class WebExportTests: XCTestCase {
    func testWebExportImportsAndRoundTrips() throws {
        let url = Golden.dir.appendingPathComponent("webexport_sample.json")
        let text = try String(contentsOf: url, encoding: .utf8)
        let original = try JSONValue(jsonString: text)
        let data = try FileStore.validate(text)
        XCTAssertEqual(try JSONValue(jsonString: data.jsonString()), original)
        XCTAssertNotNil(data.documents["settings"])
        XCTAssertNotNil(data.documents["d2026-12-19"])
    }
}
