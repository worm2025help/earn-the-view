import XCTest
@testable import EarnTheViewCore

final class PlanParityTests: XCTestCase {

    func testEveryScenarioMatchesTheJavaScript() throws {
        let files = try Golden.files(prefix: "plan_")
        XCTAssertGreaterThanOrEqual(files.count, 20)
        for f in files {
            let g = try Golden.load(f)
            let name = g["name"]?.stringValue ?? f
            let today = Day(iso: g["today"]!.stringValue!)!
            let engine = PlanEngine(data: appData(from: g["state"]), today: today)

            XCTAssertEqual(engine.config.start.iso, g["resolvedStart"]?.stringValue, "\(name): resolved start")

            // week-level tables
            for w in g["weeks"]!.arrayValue! {
                let wk = Int(w["week"]!.numberValue!)
                XCTAssertEqual(engine.mondayOfWeek(wk).iso, w["mondayOfWeek"]?.stringValue, "\(name) week \(wk) monday")
                XCTAssertEqual(Double(engine.runBack(wk)), w["runBack"]?.numberValue, "\(name) week \(wk) runBack")
                if wk >= 1 {
                    assertSame(w["params"], try jv(engine.params(week: wk)), "\(name) params week \(wk)")
                    assertSame(w["run"], try jv(engine.runPrescription(week: wk)), "\(name) runFor week \(wk)")
                    Tally.shared.add("weekParams", 2)
                }
            }

            for d in g["days"]!.arrayValue! {
                let date = d["date"]!.stringValue!
                let day = Day(iso: date)!
                let ctx = "\(name) \(date)"
                XCTAssertEqual(Double(engine.week(of: day)), d["week"]?.numberValue, "\(ctx) weekOf")
                XCTAssertEqual(Double(engine.hikeWeekday(for: day)), d["hikeWeekday"]?.numberValue, "\(ctx) hikeDow")

                let plan = engine.plan(for: day)
                assertSame(d["plan"], try jv(plan), "\(ctx) plan")
                Tally.shared.add("days")
                for ss in plan.morning + plan.evening { Tally.shared.add("sessions"); Tally.shared.add("items", ss.items.count) }

                XCTAssertEqual(engine.headline(for: day), d["headline"]?.stringValue, "\(ctx) headline")
                assertSame(d["summary"], try jv(engine.summary(for: day)), "\(ctx) short()")
                let pm = engine.dayProgress(day), pe = engine.dayProgress(day, evening: true)
                assertSame(d["progressMorning"], .array([.number(Double(pm.done)), .number(Double(pm.total))]), "\(ctx) dayCount am")
                assertSame(d["progressEvening"], .array([.number(Double(pe.done)), .number(Double(pe.total))]), "\(ctx) dayCount pm")

                // notices use the real "today" == the viewed day, like the golden run
                let viewing = g["fixedClock"] == .bool(true) ? engine : PlanEngine(data: engine.data, today: day)
                assertSame(d["notices"], try jv(viewing.notices(for: day)), "\(ctx) notices")
                assertSame(d["hinge"], try jv(engine.hingeStatus(at: day)), "\(ctx) hingeCtl")
                assertSame(d["run"], try jv(engine.runStatus(at: day)), "\(ctx) runCtl")

                let doc = engine.data.dayDoc(day)
                for ss in plan.morning + plan.evening {
                    let p = engine.progress(of: ss, in: doc)
                    let sw = engine.activeSwap(for: ss, in: doc)?.key
                    let expect = d["sessionProgress"]?[ss.id]
                    XCTAssertEqual(Double(p.done), expect?["done"]?.numberValue, "\(ctx) \(ss.id) done")
                    XCTAssertEqual(Double(p.total), expect?["total"]?.numberValue, "\(ctx) \(ss.id) total")
                    XCTAssertEqual(sw, expect?["swap"]?.stringValue, "\(ctx) \(ss.id) swap")
                }

                if let lifts = d["lifts"]?.objectValue {
                    for (key, exp) in lifts {
                        assertSame(exp, try jv(engine.liftHint(key, on: day)), "\(ctx) lift \(key)")
                        Tally.shared.add("liftHints")
                    }
                    // and no lift row is missing
                    let keys = Set((plan.morning).flatMap { $0.items.compactMap(\.lift) })
                    XCTAssertEqual(keys, Set(lifts.keys), "\(ctx) lift keys")
                }
            }
        }
    }

    func testPlanItemsAreUnique() throws {
        let engine = PlanEngine(data: AppData(documents: ["settings": .object(["start": .string("2027-01-04")])]), today: Day(iso: "2027-01-01")!)
        for off in 0..<100 {
            let p = engine.plan(for: Day(iso: "2027-01-04")!.adding(days: off))
            for ss in p.morning + p.evening { XCTAssertEqual(Set(ss.items.map(\.id)).count, ss.items.count) }
        }
    }
}
