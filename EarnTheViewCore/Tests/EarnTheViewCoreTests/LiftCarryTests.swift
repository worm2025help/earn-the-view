import XCTest
import Foundation
@testable import EarnTheViewCore

/// "Ticking a lift records last session's weight when none was typed" and the auto-rest rule.
final class LiftCarryTests: XCTestCase {
    let w1 = Day(iso: "2027-01-04")!          // Monday of week 1
    var w2: Day { w1.adding(days: 7) }
    var w3: Day { w1.adding(days: 14) }

    func core(unit: String? = nil, today: Day? = nil) -> AppCore {
        var c = AppCore(store: nil, today: today ?? w3)
        c.apply(.setStart(w1))
        if let u = unit { c.apply(.setSetting(key: "unit", value: u)) }
        return c
    }
    func gymItem(_ c: AppCore, _ label: String, on d: Day) -> (key: String, lift: String) {
        let s = c.engine.plan(for: d).morning.first { $0.id == "gym" }!
        let i = s.items.first { $0.label == label }!
        return ("gym:" + i.id, i.lift!)
    }
    func typed(_ c: AppCore, _ lift: String, _ d: Day) -> String { c.engine.liftHint(lift, on: d).currentWeightText }

    func testTickWithEmptyBoxRecordsLastWeight() {
        var c = core()
        let a2 = gymItem(c, "A2", on: w1), a2b = gymItem(c, "A2", on: w2)
        XCTAssertEqual(a2.lift, a2b.lift)
        c.apply(.setLiftWeight(lift: a2.lift, weight: 95, day: w1))
        XCTAssertEqual(typed(c, a2.lift, w2), "")
        c.apply(.toggleTick(key: a2b.key, day: w2))
        XCTAssertTrue(c.data.dayDoc(w2).isTicked(a2b.key))
        XCTAssertEqual(typed(c, a2.lift, w2), "95")
        // history grows: the third week now reads week 2's weight as "last time"
        XCTAssertEqual(c.engine.liftHint(a2.lift, on: w3).lastWeight, 95)
        XCTAssertTrue(c.engine.liftHint(a2.lift, on: w3).text?.hasPrefix("Last time: 95 lb") ?? false)
    }

    func testTypedWeightIsKept() {
        var c = core()
        let a2 = gymItem(c, "A2", on: w1), a2b = gymItem(c, "A2", on: w2)
        c.apply(.setLiftWeight(lift: a2.lift, weight: 95, day: w1))
        c.apply(.setLiftWeight(lift: a2.lift, weight: 100, day: w2))
        c.apply(.toggleTick(key: a2b.key, day: w2))
        XCTAssertEqual(typed(c, a2.lift, w2), "100")
    }

    func testUntickingAndNoHistoryWriteNothing() {
        var c = core()
        let a2 = gymItem(c, "A2", on: w2)
        c.apply(.toggleTick(key: a2.key, day: w2))                    // no history: nothing to carry
        XCTAssertEqual(typed(c, a2.lift, w2), "")
        c.apply(.setLiftWeight(lift: a2.lift, weight: 95, day: w1))
        c.apply(.toggleTick(key: a2.key, day: w2))                    // un-tick
        XCTAssertFalse(c.data.dayDoc(w2).isTicked(a2.key))
        XCTAssertEqual(typed(c, a2.lift, w2), "")                     // un-ticking does not record
    }

    func testClearedBoxThenTickCarriesAgain() {
        var c = core()
        let a2 = gymItem(c, "A2", on: w1), a2b = gymItem(c, "A2", on: w2)
        c.apply(.setLiftWeight(lift: a2.lift, weight: 95, day: w1))
        c.apply(.setLiftWeight(lift: a2.lift, weight: nil, day: w2))
        c.apply(.toggleTick(key: a2b.key, day: w2))
        XCTAssertEqual(typed(c, a2.lift, w2), "95")
    }

    func testKilogramsAreCarriedInTheCurrentUnit() {
        var c = core(unit: "kg")
        let a2 = gymItem(c, "A2", on: w1), a2b = gymItem(c, "A2", on: w2)
        c.apply(.setLiftWeight(lift: a2.lift, weight: 42.5, day: w1))
        c.apply(.toggleTick(key: a2b.key, day: w2))
        XCTAssertEqual(typed(c, a2.lift, w2), "42.5")
        XCTAssertEqual(c.engine.liftHint(a2.lift, on: w2).unit, "kg")
    }

    func testPlainDataActionsAreUntouched() {
        // The web-app parity path (AppData.apply) never records a weight by itself.
        let c = core()
        let a2 = gymItem(c, "A2", on: w2)
        var d = c.data
        d.apply(.setLiftWeight(lift: a2.lift, weight: 95, day: w1), today: w3)
        d.apply(.toggleTick(key: a2.key, day: w2), today: w3)
        XCTAssertEqual(PlanEngine(data: d, today: w3).liftHint(a2.lift, on: w2).currentWeightText, "")
    }

    func testTickAllCarriesOnlyWhenTickingOn() {
        let c = core()
        XCTAssertTrue(c.engine.carriedWeights(for: .toggleAll(sessionId: "ten", day: w2)).isEmpty)   // mobility has no lifts
    }

    func testRestStartsOnlyAfterTheSecondOfAPair() {
        var c = core()
        let a1 = gymItem(c, "A1", on: w2), a2 = gymItem(c, "A2", on: w2), b2 = gymItem(c, "B2", on: w2), cc = gymItem(c, "C", on: w2)
        XCTAssertFalse(c.engine.startsRest(afterTicking: a1.key, on: w2))
        XCTAssertTrue(c.engine.startsRest(afterTicking: a2.key, on: w2))
        XCTAssertTrue(c.engine.startsRest(afterTicking: b2.key, on: w2))
        XCTAssertFalse(c.engine.startsRest(afterTicking: "ten:br", on: w2))
        XCTAssertFalse(c.engine.startsRest(afterTicking: "nonsense", on: w2))
        c.apply(.toggleTick(key: a2.key, day: w2))
        XCTAssertFalse(c.engine.startsRest(afterTicking: a2.key, on: w2), "un-ticking must not start the rest")
        _ = cc
    }

    func testSuggestedWeightFollowsTheProgressionRule() {
        var c = core()
        let a2 = gymItem(c, "A2", on: w1)
        XCTAssertNil(c.engine.suggestedWeight(forLift: a2.lift, on: w3))
        c.apply(.setLiftWeight(lift: a2.lift, weight: 95, day: w1)); c.apply(.toggleLiftEasy(lift: a2.lift, day: w1))
        c.apply(.setLiftWeight(lift: a2.lift, weight: 95, day: w2)); c.apply(.toggleLiftEasy(lift: a2.lift, day: w2))
        XCTAssertEqual(c.engine.suggestedWeight(forLift: a2.lift, on: w3), 100)
        XCTAssertTrue(c.engine.liftHint(a2.lift, on: w3).text?.contains("→ 100 lb") ?? false)
    }
}
