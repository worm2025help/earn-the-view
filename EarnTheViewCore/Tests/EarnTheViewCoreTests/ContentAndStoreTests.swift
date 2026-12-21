import XCTest
@testable import EarnTheViewCore

final class ContentAndStoreTests: XCTestCase {

    func testStaticContentMatchesTheWebApp() throws {
        let g = try Golden.load("content.json")
        assertSame(g, try jv(ContentBundle.current), "static content")
        XCTAssertEqual(Content.rules.count, 12)
        XCTAssertEqual(Content.chapters.count, 12)
        XCTAssertEqual(Content.tripMarkers.count, 5)
        XCTAssertEqual(Content.prepItems.count, 6)
    }

    func testUnknownFieldsRoundTrip() throws {
        let text = """
        {"settings":{"start":"2027-01-04","futureSetting":{"x":[1,2.5,{"y":null}],"s":"é\\u00e9"}},
         "d2027-01-04":{"t":{"ten:br":1},"extra":"keep","nested":{"a":[1,2,3],"b":true,"c":null},"lw":{"b1push":{"w":52.5,"e":1,"u":"lb","future":[]}}},
         "c2027-01-04":{"r":{"en":2,"sl":null},"note":"x"},"bench":{"w0":{"hang":30,"custom":"z"}},"prep":{"t":{"0":1}},"trip":{"t":{}},"newDocType":{"a":1}}
        """
        let data = AppData(jsonString: text)
        let again = AppData(jsonString: data.jsonString())
        XCTAssertEqual(data, again)
        assertSame(try JSONValue(jsonString: text), try JSONValue(jsonString: data.jsonString()), "export/import round trip")
        // typed views read through the raw documents
        XCTAssertEqual(data.dayDoc(Day(iso: "2027-01-04")!).isTicked("ten:br"), true)
        XCTAssertEqual(data.checkIn(weekOf: Day(iso: "2027-01-04")!).rating("en"), 2)
        XCTAssertTrue(data.prepDone(0)); XCTAssertFalse(data.tripDone(0))
        // JSONEncoder/Decoder path too
        let viaCodable = try JSONDecoder().decode(AppData.self, from: try JSONEncoder().encode(data))
        XCTAssertEqual(viaCodable, data)
    }

    func testBadImportGivesEmptyData() {
        XCTAssertEqual(AppData(jsonString: "not json").documents.count, 0)
        XCTAssertEqual(AppData(jsonString: "[1,2]").documents.count, 0)
    }

    func testDayArithmeticMatchesKnownDates() {
        let d = Day(iso: "2027-03-14")!   // DST change
        XCTAssertEqual(d.weekday, 0)       // Sunday
        XCTAssertEqual(d.monday.iso, "2027-03-08")
        XCTAssertEqual(d.adding(days: 1).iso, "2027-03-15")
        XCTAssertEqual(Day(iso: "2028-02-28")!.adding(days: 1).iso, "2028-02-29")
        XCTAssertEqual(Day(iso: "2027-12-31")!.adding(days: 1).iso, "2028-01-01")
        XCTAssertEqual(Day(iso: "1970-01-01")!.daysSinceEpoch, 0)
        XCTAssertEqual(Day(iso: "1970-01-01")!.weekday, 4)  // Thursday
        XCTAssertEqual(Day(year: 2027, month: 14, day: 1).iso, "2028-02-01")
        XCTAssertNil(Day(iso: "2027-1-04")); XCTAssertNil(Day(iso: "garbage"))
        // round trip a long span
        var x = Day(iso: "2000-01-01")!
        for _ in 0..<12000 { let y = Day(iso: x.iso)!; XCTAssertEqual(x, y); x = x.adding(days: 1) }
    }

}

/// Runs last (alphabetical class order) and prints how much was compared.
final class ZParityReportTests: XCTestCase {
    func testReport() {
        let t = Tally.shared
        print("PARITY TALLY: \(t.summary)")
        XCTAssertGreaterThan(t.get("days"), 2500)
        XCTAssertGreaterThan(t.get("items"), 30000)
        XCTAssertGreaterThan(t.get("actionSteps"), 90)
    }
}
