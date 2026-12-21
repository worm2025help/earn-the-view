import XCTest
import EarnTheViewCore

final class DemoDataTests: XCTestCase {
    func testDemoDataGivesProgressionHintTicksAndCheckIn() {
        let today = Day(iso: "2026-12-21")!
        let core = AppCore(data: DemoData.make(today: today), today: today)
        XCTAssertEqual(core.data.settings.start, today)
        XCTAssertEqual(core.storageLine, "Not saved (no storage).")
        let hint = core.engine.liftHint("b1push", on: today)
        XCTAssertTrue(hint.text?.contains("add 5") ?? false, hint.text ?? "nil")
        XCTAssertTrue(core.data.dayDoc(today).isTicked("gym:wu"))
        XCTAssertGreaterThan(core.engine.todayScreen(for: today).fraction, 0)
        XCTAssertNotNil(core.data.checkIn(weekOf: today.monday).rating(Content.checkInQuestions[0].key))
    }
}
