import XCTest
import Foundation
@testable import EarnTheViewCore

/// Iteration 2: `SessionTimer.addSeconds`, phase ends for notifications, the finer haptic map,
/// and the lift fields / next item the Watch's Now page reads.
final class TimerAndWatchTests: XCTestCase {
    private var now: TimeInterval = 1000
    private let w1 = Day(iso: "2027-01-04")!          // Monday of week 1
    private var w2: Day { w1.adding(days: 7) }
    private var w3: Day { w1.adding(days: 14) }

    private func timer(_ spec: TimerSpec) -> SessionTimer { SessionTimer(spec: spec, clock: { [unowned self] in self.now })! }

    private var intervals: TimerSpec {
        TimerSpec(label: "Intervals", phases: [Phase(name: "Easy", seconds: 10, kind: "easy"),
                                               Phase(name: "Hard 1 of 2", seconds: 5, kind: "hard"),
                                               Phase(name: "Easy 1 of 2", seconds: 5, kind: "easy")],
                  autoTickKey: "thu:main", day: w1)
    }

    // MARK: addSeconds

    func testAddSecondsWhileRunning() {
        var t = timer(.rest(day: w1))
        now += 30
        XCTAssertEqual(t.remainingSeconds, 60)
        t.addSeconds(15)
        XCTAssertEqual(t.remainingSeconds, 75)
        XCTAssertEqual(t.phaseLength, 105)
        XCTAssertEqual(t.phaseFraction, 30.0 / 105.0, accuracy: 0.0001)
        now += 74
        _ = t.update()
        XCTAssertFalse(t.isFinished)
        now += 2
        let ev = t.update()
        XCTAssertTrue(t.isFinished)
        XCTAssertTrue(ev.contains(.finished(autoTickKey: nil, day: w1)))
    }

    func testAddSecondsWhilePausedAndRemovingTime() {
        var t = timer(.rest(day: w1))
        now += 10
        t.pause()
        t.addSeconds(15)
        XCTAssertEqual(t.remainingSeconds, 95)
        now += 100                                            // paused: the clock does not count
        XCTAssertEqual(t.remainingSeconds, 95)
        t.resume()
        t.addSeconds(-15)
        XCTAssertEqual(t.remainingSeconds, 80)
        t.addSeconds(-500)                                    // never below 1 s, so it cannot skip the phase
        XCTAssertEqual(t.remainingSeconds, 1)
        XCTAssertFalse(t.isFinished)
        XCTAssertEqual(t.phaseIndex, 0)
    }

    func testAddSecondsReplaysTheCountdown() {
        var t = timer(.rest(day: w1))
        now += 88
        XCTAssertEqual(t.update(), [.beep(frequency: 440, duration: 0.08, count: 1)])     // 2 s left
        t.addSeconds(15)                                                                    // 17 s left
        now += 14
        XCTAssertEqual(t.update(), [.beep(frequency: 440, duration: 0.08, count: 1)])     // 3 again
    }

    func testAddSecondsAfterFinishIsIgnored() {
        var t = timer(.rest(day: w1))
        t.stop()
        t.addSeconds(15)
        XCTAssertEqual(t.remainingSeconds, 0)
    }

    func testPhaseLengthResetsOnTheNextPhase() {
        var t = timer(intervals)
        t.addSeconds(15)
        XCTAssertEqual(t.phaseLength, 25)
        _ = t.skip()
        XCTAssertEqual(t.phaseLength, 5)
        XCTAssertEqual(t.phaseFraction, 0, accuracy: 0.0001)
    }

    // MARK: phase ends (local notifications)

    func testUpcomingPhaseEnds() {
        var t = timer(intervals)
        now += 4
        let ends = t.upcomingPhaseEnds
        XCTAssertEqual(ends.map(\.secondsFromNow), [6, 11, 16])
        XCTAssertEqual(ends.map(\.isLast), [false, false, true])
        XCTAssertEqual(ends.map { $0.next?.name }, ["Hard 1 of 2", "Easy 1 of 2", nil])
        XCTAssertEqual(ends.map(\.phaseIndex), [0, 1, 2])
        t.pause()
        XCTAssertTrue(t.upcomingPhaseEnds.isEmpty)
        t.resume()
        t.addSeconds(15)
        XCTAssertEqual(t.upcomingPhaseEnds.map(\.secondsFromNow), [21, 26, 31])
        _ = t.skip()
        XCTAssertEqual(t.upcomingPhaseEnds.map(\.phaseIndex), [1, 2])
        t.stop()
        XCTAssertTrue(t.upcomingPhaseEnds.isEmpty)
    }

    // MARK: haptics

    func testRestIsRecognised() {
        XCTAssertTrue(TimerSpec.rest(day: w1).isRest)
        XCTAssertTrue(TimerSpec.rest().isRest)
        XCTAssertFalse(TimerSpec.hold(label: "Rest", seconds: 90).isRest)
        XCTAssertFalse(intervals.isRest)
    }

    func testFinerHapticMap() {
        var t = timer(intervals)
        XCTAssertEqual(HapticCue.cues(for: t.startEvents, spec: intervals), [.start])
        var cues: [HapticCue] = []
        while !t.isFinished { now += 1; cues += HapticCue.cues(for: t.update(), spec: intervals) }
        XCTAssertEqual(cues, [.click, .click, .click, .hardPhase, .click, .click, .click, .stop, .click, .click, .click, .notification])

        var r = timer(.rest(day: w1))
        var restCues: [HapticCue] = []
        while !r.isFinished { now += 1; restCues += HapticCue.cues(for: r.update(), spec: .rest(day: w1)) }
        XCTAssertEqual(restCues, [.click, .click, .click, .restDone])
        XCTAssertTrue(HapticCue.cues(for: [.finished(autoTickKey: nil, day: nil)], spec: intervals).isEmpty)
    }

    // MARK: Watch items

    private func core() -> AppCore {
        var c = AppCore(store: nil, today: w3)
        c.apply(.setStart(w1))
        return c
    }

    func testWatchItemsCarryLiftFields() {
        var c = core()
        let gym1 = c.engine.watchToday(for: w1).morning.first { $0.id == "gym" }!
        let a2 = gym1.items.first { $0.label == "A2" }!
        XCTAssertNotNil(a2.lift)
        XCTAssertEqual(a2.weightText, "")
        XCTAssertEqual(a2.unit, "lb")
        XCTAssertNil(a2.lastWeight)
        XCTAssertEqual(a2.startingWeight, 0)
        XCTAssertEqual(a2.weightStep, 5)
        XCTAssertNil(gym1.items[0].lift)                     // warm-up is not a lift
        let lift = a2.lift!
        c.apply(.setLiftWeight(lift: lift, weight: 95, day: w1)); c.apply(.toggleLiftEasy(lift: lift, day: w1))
        c.apply(.setLiftWeight(lift: lift, weight: 95, day: w2)); c.apply(.toggleLiftEasy(lift: lift, day: w2))
        let a2w3 = c.engine.watchToday(for: w3).morning.first { $0.id == "gym" }!.items.first { $0.lift == lift }!
        XCTAssertEqual(a2w3.lastWeight, 95)
        XCTAssertEqual(a2w3.suggestedWeight, 100)
        XCTAssertEqual(a2w3.startingWeight, 95)
        c.apply(.setLiftWeight(lift: lift, weight: 97.5, day: w3))
        let typed = c.engine.watchToday(for: w3).morning.first { $0.id == "gym" }!.items.first { $0.lift == lift }!
        XCTAssertEqual(typed.weightText, "97.5")
        XCTAssertEqual(typed.weight, 97.5)
        XCTAssertEqual(typed.startingWeight, 97.5)
        XCTAssertEqual(WatchItem.format(weight: 100), "100")
        XCTAssertEqual(WatchItem.format(weight: 42.5), "42.5")
    }

    func testKilogramStep() {
        var c = core()
        c.apply(.setSetting(key: "unit", value: "kg"))
        let a2 = c.engine.watchToday(for: w1).morning.first { $0.id == "gym" }!.items.first { $0.label == "A2" }!
        XCTAssertEqual(a2.unit, "kg")
        XCTAssertEqual(a2.weightStep, 2.5)
    }

    func testNextUpWalksTheDay() {
        var c = core()
        var w = c.engine.watchToday(for: w1)
        XCTAssertEqual(w.nextUp?.session.id, w.morning.first?.id)
        XCTAssertEqual(w.nextUp?.item.id, w.morning.first?.items.first?.id)
        XCTAssertFalse(w.isDayComplete)
        // tick the first item: the next one moves along
        let first = w.nextUp!.item.id
        c.apply(.toggleTick(key: first, day: w1))
        w = c.engine.watchToday(for: w1)
        XCTAssertNotEqual(w.nextUp?.item.id, first)
        // tick everything: nothing is next and the day is complete
        for s in w.sessions { for i in s.items where !i.isDone { c.apply(.markDone(key: i.id, day: w1)) } }
        w = c.engine.watchToday(for: w1)
        XCTAssertNil(w.nextUp)
        XCTAssertTrue(w.isDayComplete)
    }

    // MARK: tomorrow and last synced

    func testTomorrowSurvivesTheSyncedSlice() {
        let c = core()
        let env = SyncEnvelope.make(from: c.data, applied: AppliedLog(), today: w1, sentAt: 1)
        let watch = PlanEngine(data: env.data, today: w1).watchToday(for: w1)
        XCTAssertFalse(watch.tomorrow.isEmpty)
        XCTAssertEqual(watch.tomorrow, c.engine.summary(for: w1.adding(days: 1)).morning)
    }

    func testLastSyncedText() {
        XCTAssertEqual(SyncEngine.lastSyncedText(nil, now: 1000), "Not synced yet")
        XCTAssertEqual(SyncEngine.lastSyncedText(1000, now: 1059), "Last synced just now")
        XCTAssertEqual(SyncEngine.lastSyncedText(2000, now: 1000), "Last synced just now")
        XCTAssertEqual(SyncEngine.lastSyncedText(0, now: 5 * 60), "Last synced 5 min ago")
        XCTAssertEqual(SyncEngine.lastSyncedText(0, now: 3 * 3600 + 100), "Last synced 3 h ago")
        XCTAssertEqual(SyncEngine.lastSyncedText(0, now: 3 * 86400), "Last synced 3 d ago")
    }
}

final class AppCoreTimerTests: XCTestCase {
    func testAddTimerSeconds() {
        var now: TimeInterval = 0
        let day = Day(iso: "2027-01-04")!
        var c = AppCore(data: AppData(), today: day, clock: { now })
        _ = c.startTimer(.rest(day: day))
        c.addTimerSeconds(15)
        XCTAssertEqual(c.timer?.remainingSeconds, 105)
        now += 50
        c.addTimerSeconds(-15)
        XCTAssertEqual(c.timer?.remainingSeconds, 40)
        c.stopTimer()
        c.addTimerSeconds(15)
        XCTAssertNil(c.timer)
    }
}
