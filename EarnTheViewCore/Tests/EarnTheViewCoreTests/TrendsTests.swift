import XCTest
import Foundation
@testable import EarnTheViewCore

/// Iteration 3 read functions: lift history, rating trends, week completion, the day-complete summary.
final class TrendsTests: XCTestCase {
    let w1 = Day(iso: "2027-01-04")!          // Monday of week 1

    func core(today: Day) -> AppCore {
        var c = AppCore(store: nil, today: today)
        c.apply(.setStart(w1))
        return c
    }

    func testLiftHistoryIsOldestFirstConvertedAndSkipsEmptyLogs() {
        var c = core(today: w1.adding(days: 30))
        c.apply(.setLiftWeight(lift: "b1push", weight: 50, day: w1.adding(days: 7)))
        c.apply(.setLiftWeight(lift: "b1push", weight: 45, day: w1))
        c.apply(.toggleLiftEasy(lift: "b1push", day: w1))
        c.apply(.toggleLiftEasy(lift: "b1squat", day: w1))          // a log with no weight
        let h = c.engine.liftHistory("b1push")
        XCTAssertEqual(h.map(\.weight), [45, 50])
        XCTAssertEqual(h.map(\.week), [1, 2])
        XCTAssertEqual(h.first?.feltEasy, true)
        XCTAssertEqual(h.first?.weekPosition, 1.0)
        XCTAssertTrue(c.engine.liftHistory("b1squat").isEmpty)
        XCTAssertEqual(c.engine.liftHistory("b1push", through: w1.adding(days: 3)).count, 1)
        c.apply(.setSetting(key: "unit", value: "kg"))
        XCTAssertEqual(c.engine.liftHistory("b1push").map(\.weight), [20.5, 22.5])    // 45 lb, 50 lb in kg, to 0.5
        let t = c.engine.liftTrends()
        XCTAssertEqual(t.map(\.key), ["b1push"])
        XCTAssertEqual(t.first?.unit, "kg")
    }

    func testLiftNames() {
        let e = core(today: w1).engine
        XCTAssertEqual(e.liftName("h1"), Content.hingeStages[0].name)
        XCTAssertEqual(e.liftName("b2squat"), Content.blocks[1].lifts.squat.components(separatedBy: " (")[0])
        XCTAssertNil(e.liftName("b9push"))
        XCTAssertNil(e.liftName("x"))
    }

    func testRatingTrendNeedsThreePointsAndBreaksAtMissedWeeks() {
        let two = PlanEngine.ratingTrend(key: "en", name: "Energy", points: [.init(week: 1, value: 3), .init(week: 2, value: 4)])
        XCTAssertFalse(two.hasTrend)
        XCTAssertEqual(two.summary, "Energy: 4 in week 2.")

        let pts: [TrendPoint] = [.init(week: 1, value: 3), .init(week: 2, value: 3), .init(week: 3, value: 4), .init(week: 4, value: 5),
                                 .init(week: 7, value: 2), .init(week: 8, value: 2)]
        let t = PlanEngine.ratingTrend(key: "bk", name: "Back comfort", points: pts)
        XCTAssertEqual(t.segments.count, 2)
        XCTAssertEqual(t.segments[0].map(\.week), [1, 2, 3, 4])
        XCTAssertEqual(t.segments[0][3].value, 4, accuracy: 0.0001)              // mean of weeks 2-4: (3+4+5)/3
        XCTAssertEqual(t.segments[1].map(\.week), [7, 8])
        XCTAssertEqual(t.segments[1][1].value, 2, accuracy: 0.0001)              // window 6-8 has only 7 and 8
        // the reference is the trend 3-4 weeks back (week 4 or 5): week 4 = 4
        XCTAssertEqual(t.change ?? 0, -2, accuracy: 0.0001)
        XCTAssertEqual(t.changeWeeks, 4)
        XCTAssertEqual(t.changeText, "down 2 over 4 weeks")
        XCTAssertTrue(t.backWarning)

        let flat = PlanEngine.ratingTrend(key: "en", name: "Energy", points: (1...4).map { .init(week: $0, value: 3) })
        XCTAssertEqual(flat.changeText, "steady over 3 weeks")
        XCTAssertFalse(flat.backWarning)
    }

    func testRatingTrendsReadTheCheckIns() {
        var c = core(today: w1.adding(days: 20))      // week 3
        for (i, v) in [3, 4, 5].enumerated() { c.apply(.rate(question: "en", value: v, viewing: w1.adding(days: 7 * i))) }
        let trends = c.engine.ratingTrends(through: c.today)
        XCTAssertEqual(trends.count, Content.checkInQuestions.count)
        let en = trends.first { $0.key == "en" }!
        XCTAssertEqual(en.points.map(\.value), [3, 4, 5])
        XCTAssertTrue(en.hasTrend)
        XCTAssertEqual(en.changeText, "up 1 over 2 weeks")            // trend 3 (week 1) -> 4 (week 3, mean of 3, 4, 5)
        XCTAssertTrue(c.engine.ratingTrends(through: w1.adding(days: -1)).allSatisfy { $0.points.isEmpty })
    }

    func testWeekDoneFraction() {
        var c = core(today: w1)
        XCTAssertEqual(c.engine.weekDoneFraction(week: 1), 0)
        for i in 0..<7 {
            let d = w1.adding(days: i)
            for s in c.engine.plan(for: d).morning + c.engine.plan(for: d).evening {
                for it in s.items { c.apply(.toggleTick(key: s.id + ":" + it.id, day: d)) }
            }
        }
        XCTAssertEqual(c.engine.weekDoneFraction(week: 1), 1, accuracy: 0.0001)
        XCTAssertEqual(c.engine.weekDoneFraction(week: 0), 0)
    }

    func testDayCompleteSummary() {
        var c = core(today: w1.adding(days: 7))       // Monday of week 2: heavy gym day, vest walk in the evening
        let d = c.today
        XCTAssertNil(c.engine.dayCompleteSummary(for: d))
        // heavy Monday rows record "all 3 sets hit 8" with the weight; felt easy on top of that earns +5 lb next time
        c.apply(.setLiftWeight(lift: "b1push", weight: 45, day: w1))
        for s in c.engine.plan(for: d).morning {
            for it in s.items { c.apply(.toggleTick(key: s.id + ":" + it.id, day: d)) }
        }
        c.apply(.setLiftWeight(lift: "b1push", weight: 50, day: d))
        c.apply(.toggleLiftEasy(lift: "b1push", day: d))
        let s = c.engine.dayCompleteSummary(for: d)
        XCTAssertNotNil(s)
        XCTAssertEqual(s?.done, s?.total)
        XCTAssertEqual(s?.sessions.first, "The 10")
        let press = s?.lifts.first { $0.key == "b1push" }
        XCTAssertEqual(press?.weightText, "50 lb")
        XCTAssertEqual(press?.progression, "+5 lb next time")
        XCTAssertNotNil(s?.progressionNote)
        XCTAssertEqual(c.engine.dayCompleteSummary(for: d)?.eveningOpen, c.engine.summary(for: d).evening)
        XCTAssertEqual(s?.tomorrow, c.engine.summary(for: d.adding(days: 1)).morning)
        // pre-start days never show it
        XCTAssertNil(c.engine.dayCompleteSummary(for: w1.adding(days: -3)))
    }
}
