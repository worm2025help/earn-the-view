import XCTest
@testable import EarnTheViewCore

/// Fields the views draw as plain `Text` (no markup parsing) must not contain markup.
final class PlainFieldsTests: XCTestCase {
    func testNamesAndTitlesAreMarkupFree() {
        let start = Day(iso: "2027-01-04")!
        let e = PlanEngine(data: AppData(documents: ["settings": .object(["start": .string(start.iso)])]), today: start)
        for i in -3..<100 {
            let d = start.adding(days: i), p = e.plan(for: d)
            for s in p.morning + p.evening {
                for t in [s.title, s.sub, s.mins] { XCTAssertFalse(t.contains("<") || t.contains("&"), t) }
                for o in s.swapOptions ?? [] { XCTAssertFalse(o.label.contains("<"), o.label) }
                for it in s.items { XCTAssertFalse(it.name.contains("<") || it.name.contains("&"), it.name); XCTAssertFalse((it.label ?? "").contains("<")) }
            }
            let w = e.weekScreen(containing: d)
            for c in w.cards { XCTAssertFalse(c.body.contains("<"), c.body) }
        }
    }
}
