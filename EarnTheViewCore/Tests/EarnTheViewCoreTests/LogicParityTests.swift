import XCTest
@testable import EarnTheViewCore

final class LogicParityTests: XCTestCase {

    func testWeightHintCases() throws {
        let cases = try Golden.load("lifthints.json").arrayValue!
        for c in cases {
            let name = c["name"]!.stringValue!
            let engine = PlanEngine(data: appData(from: c["state"]), today: Day(iso: "2027-01-04")!)
            for x in c["cases"]!.arrayValue! {
                let day = Day(iso: x["date"]!.stringValue!)!, key = x["key"]!.stringValue!
                assertSame(x["hint"], try jv(engine.liftHint(key, on: day)), "\(name) \(day) \(key)")
                Tally.shared.add("liftHintCases")
            }
        }
    }

    func testCheckInActionsAndBenchmarks() throws {
        let cases = try Golden.load("checkin.json").arrayValue!
        var suggestions = 0
        for c in cases {
            let name = c["name"]!.stringValue!
            let engine = PlanEngine(data: appData(from: c["state"]), today: Day(iso: "2027-01-04")!)
            let mon = Day(iso: c["monday"]!.stringValue!)!.monday
            let got = engine.checkInSuggestions(forWeekOf: mon)
            assertSame(c["suggestions"], try jv(got), "check-in \(name)")
            suggestions += got.count
            assertSame(c["symmetry"], try jv(engine.benchmarkSymmetryNotes()), "symmetry \(name)")
            for (k, exp) in c["deltas"]!.objectValue! {
                let parts = k.split(separator: ":").map(String.init)
                let d = engine.benchmarkDelta(parts[0], column: parts[1])
                if exp.isNull { XCTAssertNil(d, "\(name) delta \(k)") }
                else { assertSame(exp, try jv(d), "\(name) delta \(k)") }
                Tally.shared.add("benchmarkDeltas")
            }
            Tally.shared.add("checkInCases")
        }
        XCTAssertGreaterThan(suggestions, 10)
    }

    // MARK: action replay

    private func action(from st: JSONValue, today: Day) -> UserAction? {
        let a = st["a"]!.stringValue!
        let k = st["k"]?.stringValue, v = st["v"]?.stringValue
        let vd = Day(iso: st["vd"]!.stringValue!)!
        let d = st["d"]?.stringValue.flatMap(Day.init(iso:))
        let change = st["change"]?.stringValue
        switch a {
        case "tick": return .toggleTick(key: k!, day: vd)
        case "all": return .toggleAll(sessionId: k!, day: vd)
        case "swap": return .toggleSwap(sessionId: k!, option: v!, day: vd)
        case "thuswap": return .toggleThursdaySwap(option: v!, day: d!)
        case "hike": return .setHikeDay(v!, viewing: vd)
        case "bk": return .setBackLight(v!, day: vd)
        case "sh": return .setShinLight(v!, day: d!)
        case "stt": return .startToday
        case "stn": return .startNextMonday
        case "hs": return .changeHingeStage(Int(v!)!)
        case "run": return .adjustRun(RunAdjustKind(rawValue: v!)!, viewing: vd)
        case "easyw": return .toggleEasyWeek(monday: Day(iso: v!)!)
        case "rate": return .rate(question: k!, value: Int(v!)!, viewing: vd)
        case "prep": return .togglePrep(Int(k!)!)
        case "eu": return .toggleTrip(Int(k!)!)
        case "lwe": return .toggleLiftEasy(lift: k!, day: vd)
        case "lw": return .setLiftWeight(lift: k!, weight: change == "" ? nil : Double(change!), day: vd)
        case "bench":
            let c = st["c"]!.stringValue!
            if st["type"]?.stringValue == "number" { return .setBenchmark(column: c, key: k!, value: .number(change == "" ? nil : Double(change!))) }
            return .setBenchmark(column: c, key: k!, value: .text(change!))
        case "setv": return .setSetting(key: k!, value: v!)
        case "set":
            if k == "start" { return Day(iso: change!).map { .setStart($0) } }   // invalid dates are ignored by the web app
            if k == "bw" { return .setBodyweight(Double(change!)!) }
            return nil
        case "note": return .setNote(change!, day: vd)
        default: XCTFail("unmapped action \(a)"); return nil
        }
    }

    func testActionReplayMatchesWebAppState() throws {
        let g = try Golden.load("actions.json")
        for seq in g["sequences"]!.arrayValue! {
            let name = seq["name"]!.stringValue!
            var data = appData(from: seq["initial"])
            let steps = seq["steps"]!.arrayValue!, after = seq["after"]!.arrayValue!
            XCTAssertEqual(steps.count, after.count)
            for (i, st) in steps.enumerated() {
                let today = Day(iso: seq["today"]!.stringValue!)!
                if let act = action(from: st, today: today) { data.apply(act, today: today) }
                assertSame(after[i], .object(data.documents), "\(name) step \(i) \(st)")
                Tally.shared.add("actionSteps")
            }
        }
    }

    func testEnsureStartOnFirstLaunch() throws {
        for b in try Golden.load("actions.json")["boot"]!.arrayValue! {
            let today = Day(iso: b["today"]!.stringValue!)!
            var data = AppData()
            data.ensureStart(today: today)
            assertSame(b["settings"], .object(data.documents), "boot \(today)")
            Tally.shared.add("bootCases")
        }
    }
}
