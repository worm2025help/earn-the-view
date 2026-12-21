import XCTest
import Foundation
@testable import EarnTheViewCore

private let start = Day(iso: "2027-01-04")!          // a Monday: Week 1
private func baseData() -> AppData {
    AppData(documents: ["settings": .object(["start": .string(start.iso)])])
}
private func rec(_ id: String, _ t: Double, _ a: UserAction, today: Day = start) -> ActionRecord {
    ActionRecord(id: id, timestamp: t, today: today, action: a)
}
private func ticked(_ data: AppData, _ day: Day) -> [String] { data.dayDoc(day).tickKeys }

// MARK: action coding

final class ActionCodingTests: XCTestCase {
    private var every: [UserAction] {
        let d = start.adding(days: 2)
        return [
            .toggleTick(key: "gym:a1", day: d), .toggleAll(sessionId: "ten", day: d), .toggleSwap(sessionId: "gym", option: "busy", day: d),
            .setHikeDay("sun", viewing: d), .setBackLight("g", day: d), .setShinLight("y", day: d), .startToday, .startNextMonday,
            .setStart(d), .changeHingeStage(-1), .adjustRun(.repeatNextWeek, viewing: d), .adjustRun(.dropBackNow, viewing: d),
            .adjustRun(.undo, viewing: d), .toggleEasyWeek(monday: d.monday), .toggleThursdaySwap(option: "easy", day: d),
            .rate(question: "en", value: 4, viewing: d), .togglePrep(3), .toggleTrip(1), .toggleLiftEasy(lift: "b1push", day: d),
            .setLiftWeight(lift: "b1push", weight: 52.5, day: d), .setLiftWeight(lift: "b1push", weight: nil, day: d),
            .setBenchmark(column: "w0", key: "hang", value: .number(30.5)), .setBenchmark(column: "w0", key: "hang", value: .number(nil)),
            .setBenchmark(column: "w8", key: "toe", value: .text("Palms")), .setBenchmark(column: "w8", key: "toe", value: .text("")),
            .setSetting(key: "unit", value: "kg"), .setBodyweight(81.5), .setNote("hé \"quoted\" ☃", day: d),
            .markDone(key: "run:main", day: d)
        ]
    }

    func testRoundTripEveryCase() throws {
        for a in every {
            let s = try SyncCoding.jsonString(a)
            XCTAssertEqual(try SyncCoding.decode(UserAction.self, from: s), a, s)
            XCTAssertTrue(s.contains("\"v\":1"), s)
        }
        XCTAssertEqual(every.count, 29)
    }

    func testStableWireFormat() throws {
        XCTAssertEqual(try SyncCoding.jsonString(UserAction.toggleTick(key: "gym:a1", day: start)),
                       #"{"d":"2027-01-04","k":"gym:a1","t":"toggleTick","v":1}"#)
        XCTAssertEqual(try SyncCoding.jsonString(UserAction.startToday), #"{"t":"startToday","v":1}"#)
        XCTAssertEqual(try SyncCoding.jsonString(UserAction.markDone(key: "run:main", day: start)),
                       #"{"d":"2027-01-04","k":"run:main","t":"markDone","v":1}"#)
    }

    func testRejectsNewerVersionUnknownAndIncomplete() {
        func dec(_ s: String) -> UserAction? { try? SyncCoding.decode(UserAction.self, from: s) }
        XCTAssertNil(dec(#"{"t":"toggleTick","v":2,"k":"a:b","d":"2027-01-04"}"#))
        XCTAssertNil(dec(#"{"t":"fly","v":1}"#))
        XCTAssertNil(dec(#"{"t":"toggleTick","v":1,"k":"a:b"}"#))
        XCTAssertNil(dec(#"{"t":"adjustRun","v":1,"s":"sideways","d":"2027-01-04"}"#))
        XCTAssertNotNil(dec(#"{"t":"toggleTick","v":1,"k":"a:b","d":"2027-01-04","future":"ignored"}"#))
    }

    func testRecordAndEnvelopeSurviveTheDictionaryPlumbing() throws {
        let r = rec("w1-1", 1234.5, .toggleTick(key: "ten:br", day: start))
        XCTAssertEqual(ActionRecord(userInfo: r.userInfo()), r)
        XCTAssertNil(ActionRecord(userInfo: ["other": 1]))
        XCTAssertNil(ActionRecord(userInfo: [ActionRecord.userInfoKey: "{nope"]))
        var data = baseData(); data.apply(.toggleTick(key: "ten:br", day: start), today: start)
        let env = SyncEnvelope.make(from: data, applied: AppliedLog(ids: ["a", "b"]), today: start, sentAt: 99)
        let back = SyncEnvelope(context: env.contextDictionary())
        XCTAssertEqual(back, env)
        XCTAssertNil(SyncEnvelope(context: [:]))
        // property-list safe: only String / Data values
        XCTAssertTrue(env.contextDictionary().values.allSatisfy { $0 is Data })
        XCTAssertTrue(r.userInfo().values.allSatisfy { $0 is String })
    }
}

// MARK: engine

final class SyncEngineTests: XCTestCase {
    func testPhoneAppliesInTimestampOrderAndDedupes() {
        let day = start
        // two ticks on the same key: order is irrelevant for the end state, but tick + markDone + tick is not.
        let a = rec("a", 1, .toggleTick(key: "ten:br", day: day))      // on
        let b = rec("b", 2, .toggleTick(key: "ten:br", day: day))      // off
        let c = rec("c", 3, .toggleTick(key: "ten:br", day: day))      // on
        // delivered out of order, with duplicates, including inside one batch
        var data = baseData(); var log = AppliedLog()
        let applied = SyncEngine.applyIncoming([c, a, b, a], to: &data, log: &log)
        XCTAssertEqual(applied.map(\.id), ["a", "b", "c"])
        XCTAssertEqual(ticked(data, day), ["ten:br"])
        // a later redelivery of everything changes nothing
        let again = SyncEngine.applyIncoming([a, b, c], to: &data, log: &log)
        XCTAssertTrue(again.isEmpty)
        XCTAssertEqual(ticked(data, day), ["ten:br"])
        XCTAssertEqual(log.ids, ["a", "b", "c"])
    }

    func testOrderMattersAndIsByTimestamp() {
        // markDone then toggle (off) vs toggle then markDone (on): the timestamp decides, not arrival order.
        let key = "run:main"
        let done = rec("x", 10, .markDone(key: key, day: start))
        let off = rec("y", 20, .toggleTick(key: key, day: start))
        var data = baseData(); var log = AppliedLog()
        SyncEngine.applyIncoming([off, done], to: &data, log: &log)
        XCTAssertEqual(ticked(data, start), [])
    }

    func testAppliedLogIsBounded() {
        var log = AppliedLog()
        for i in 0..<(AppliedLog.capacity + 50) { log.add("id\(i)") }
        XCTAssertEqual(log.ids.count, AppliedLog.capacity)
        XCTAssertEqual(log.ids.last, "id\(AppliedLog.capacity + 49)")
        XCTAssertFalse(log.contains("id0"))
        XCTAssertEqual(AppliedLog(ids: (0..<1000).map(String.init)).ids.count, AppliedLog.capacity)
    }

    /// Watch ticks while offline, phone catches up later, watch reconciles: both end up identical to applying directly.
    func testOfflineQueueThenReconcileEqualsDirectApplication() {
        let actions: [UserAction] = [
            .toggleTick(key: "ten:br", day: start), .toggleTick(key: "ten:cc", day: start),
            .toggleTick(key: "ten:br", day: start),                                // un-tick
            .toggleAll(sessionId: "gym", day: start), .markDone(key: "vest:walk", day: start),
            .toggleSwap(sessionId: "gym", option: "busy", day: start.adding(days: 2))
        ]
        var phone = baseData(); var log = AppliedLog()
        var watch = WatchReplica(installTag: "t")
        watch.receive(SyncEnvelope.make(from: phone, applied: log, today: start, sentAt: 1))
        XCTAssertTrue(watch.hasSynced)

        // offline: six actions pile up, watch view already reflects them
        var records: [ActionRecord] = []
        for (i, a) in actions.enumerated() { records.append(watch.applyLocal(a, today: start, now: 100 + Double(i))) }
        XCTAssertEqual(watch.pending.count, 6)
        var direct = baseData()
        for a in actions { direct.apply(a, today: start) }
        XCTAssertEqual(PlanEngine(data: watch.data, today: start).watchToday(for: start),
                       PlanEngine(data: direct, today: start).watchToday(for: start))

        // phone gets only the first 4 (the rest are still queued), pushes; watch reconciles, keeps the other 2 pending
        SyncEngine.applyIncoming(Array(records[0..<4].reversed()), to: &phone, log: &log)
        XCTAssertTrue(watch.receive(SyncEnvelope.make(from: phone, applied: log, today: start, sentAt: 2)))
        XCTAssertEqual(watch.pending.map(\.id), records[4...].map(\.id))
        XCTAssertEqual(PlanEngine(data: watch.data, today: start).watchToday(for: start),
                       PlanEngine(data: direct, today: start).watchToday(for: start))

        // rest arrives (twice: redelivery), phone pushes, nothing pending; all three agree
        SyncEngine.applyIncoming(Array(records[4...]), to: &phone, log: &log)
        SyncEngine.applyIncoming(records, to: &phone, log: &log)
        XCTAssertTrue(watch.receive(SyncEnvelope.make(from: phone, applied: log, today: start, sentAt: 3)))
        XCTAssertTrue(watch.pending.isEmpty)
        for d in -1...3 {
            let day = start.adding(days: d)
            let w = PlanEngine(data: watch.data, today: start).watchToday(for: day)
            XCTAssertEqual(w, PlanEngine(data: phone, today: start).watchToday(for: day))
            XCTAssertEqual(w, PlanEngine(data: direct, today: start).watchToday(for: day))
        }
    }

    func testPhoneChangesWhileWatchHasPendingAreKept() {
        var phone = baseData(); var log = AppliedLog()
        var watch = WatchReplica(installTag: "t")
        watch.receive(SyncEnvelope.make(from: phone, applied: log, today: start, sentAt: 1))
        watch.applyLocal(.toggleTick(key: "ten:br", day: start), today: start, now: 10)
        // user ticks something else on the phone before the watch's tick arrives
        phone.apply(.toggleTick(key: "ten:cc", day: start), today: start)
        watch.receive(SyncEnvelope.make(from: phone, applied: log, today: start, sentAt: 2))
        XCTAssertEqual(ticked(watch.data, start), ["ten:br", "ten:cc"])
        XCTAssertEqual(watch.pending.count, 1)
        _ = log
    }

    func testStaleEnvelopeIsIgnoredAndSameTimestampAccepted() {
        var watch = WatchReplica(installTag: "t")
        var d1 = baseData(); d1.apply(.toggleTick(key: "ten:br", day: start), today: start)
        XCTAssertTrue(watch.receive(SyncEnvelope.make(from: d1, applied: AppliedLog(), today: start, sentAt: 5)))
        XCTAssertFalse(watch.receive(SyncEnvelope.make(from: baseData(), applied: AppliedLog(), today: start, sentAt: 4)))
        XCTAssertEqual(ticked(watch.data, start), ["ten:br"])
        XCTAssertTrue(watch.receive(SyncEnvelope.make(from: d1, applied: AppliedLog(), today: start, sentAt: 5)))
    }

    func testReplicaPersistence() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("etv-replica-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = ReplicaStore(directory: dir)
        XCTAssertFalse(store.load().hasSynced)
        var w = WatchReplica(installTag: "abc")
        w.receive(SyncEnvelope.make(from: baseData(), applied: AppliedLog(), today: start, sentAt: 7))
        let r = w.applyLocal(.toggleTick(key: "ten:br", day: start), today: start, now: 9)
        XCTAssertEqual(r.id, "abc-1")
        try store.save(w)
        let back = store.load()
        XCTAssertEqual(back, w)
        // ids keep counting after a reload
        var b2 = back
        XCTAssertEqual(b2.applyLocal(.toggleTick(key: "ten:cc", day: start), today: start, now: 10).id, "abc-2")
        XCTAssertTrue(back.isInWindow(start)); XCTAssertFalse(back.isInWindow(start.adding(days: 40)))
    }

    func testSliceKeepsOnlyWhatTheWatchNeeds() {
        var d = baseData()
        d.apply(.toggleTick(key: "ten:br", day: start), today: start)
        d.apply(.toggleTick(key: "ten:cc", day: start), today: start)
        d.apply(.toggleTick(key: "ten:cc", day: start), today: start)        // back off (stored as 0)
        d.apply(.setNote("secret note", day: start), today: start)
        d.apply(.setLiftWeight(lift: "b1push", weight: 50, day: start), today: start)
        d.apply(.rate(question: "en", value: 3, viewing: start), today: start)
        d.apply(.toggleTick(key: "ten:br", day: start.adding(days: -40)), today: start)
        let s = d.watchSlice(from: start.adding(days: -14), to: start.adding(days: 14))
        XCTAssertEqual(Set(s.documents.keys), ["settings", "d" + start.iso])
        XCTAssertEqual(s.dayDoc(start).tickKeys, ["ten:br"])
        XCTAssertNil(s.dayDoc(start).note)
        XCTAssertEqual(s.settings, d.settings)
    }

    func testEnvelopeSizeAndShrinking() {
        // 200 days, every item ticked every day, plus notes, check-ins, weights: a worst-ish case
        var d = baseData()
        for i in -100..<100 {
            let day = start.adding(days: i)
            let pl = PlanEngine(data: d, today: start).plan(for: day)
            for s in pl.morning + pl.evening { d.apply(.toggleAll(sessionId: s.id, day: day), today: start) }
            d.apply(.setNote(String(repeating: "x", count: 300), day: day), today: start)
        }
        let full = d.jsonString().utf8.count
        let ids = AppliedLog(ids: (0..<AppliedLog.capacity).map { "k3j9d2a-\($0 + 1000)" })
        let env = SyncEnvelope.make(from: d, applied: ids, today: start, sentAt: 1)
        print("full data \(full) B; envelope \(env.encodedSize) B; window \(env.windowFrom)…\(env.windowTo)")
        XCTAssertGreaterThan(full, 50_000)
        XCTAssertLessThanOrEqual(env.encodedSize, SyncEnvelope.defaultBudgetBytes)
        XCTAssertLessThan(env.encodedSize, 65_000)
        XCTAssertTrue(env.contains(start)); XCTAssertFalse(env.contains(start.adding(days: 30)))
        // a tiny budget shrinks the window down to a single day but still sends settings
        let tiny = SyncEnvelope.make(from: d, applied: AppliedLog(), today: start, sentAt: 1, budgetBytes: 100)
        XCTAssertEqual(tiny.windowFrom, start); XCTAssertEqual(tiny.windowTo, start)
        XCTAssertNotNil(tiny.data.documents["settings"])
    }
}

// MARK: WatchToday

final class WatchTodayTests: XCTestCase {
    private func engine(_ data: AppData? = nil) -> PlanEngine { PlanEngine(data: data ?? baseData(), today: start) }

    private func check(_ w: WatchToday, _ e: PlanEngine, _ day: Day, file: StaticString = #filePath, line: UInt = #line) {
        let pl = e.plan(for: day)
        XCTAssertEqual(w.morning.map(\.id), pl.morning.map(\.id), file: file, line: line)
        XCTAssertEqual(w.evening.map(\.id), pl.evening.map(\.id), file: file, line: line)
        for s in w.morning + w.evening {
            XCTAssertFalse(s.items.isEmpty, file: file, line: line)
            for i in s.items {
                for t in [i.name, i.dose, i.cue ?? ""] {
                    XCTAssertFalse(t.contains("<"), t, file: file, line: line)
                    XCTAssertFalse(t.contains("&amp;") || t.contains("&nbsp;"), t, file: file, line: line)
                }
                XCTAssertTrue(i.id.hasPrefix(s.id + ":"), file: file, line: line)
                XCTAssertLessThanOrEqual(i.cue?.count ?? 0, 91, file: file, line: line)
            }
        }
        XCTAssertFalse(w.headline.contains("<"), file: file, line: line)
    }

    func testGymHeavyMonday() {
        let e = engine(); let w = e.watchToday(for: start)
        check(w, e, start)
        XCTAssertTrue(w.isToday); XCTAssertEqual(w.title, "Today")
        XCTAssertEqual(w.weekLine, "Week 1 of 12 · Block 1: Rebuild")
        XCTAssertTrue(w.headline.hasPrefix("Heavy Monday."))
        XCTAssertEqual(w.morning.map(\.id), ["ten", "gym"])
        XCTAssertEqual(w.evening.map(\.id), ["vest"])
        let gym = w.morning[1]
        XCTAssertEqual(gym.items.count, 8)
        XCTAssertEqual(gym.items[1].label, "A1")
        XCTAssertEqual(gym.items[1].dose, "2 × 5")
        XCTAssertEqual(gym.items[1].cue, "Easy Strength loads.")
        XCTAssertNil(gym.items[2].cue)
        XCTAssertNotNil(gym.items[0].timer)                     // warm-up has a timer
        XCTAssertEqual(w.total, 17); XCTAssertEqual(w.done, 0)
    }

    func testRunDayThursdayHikeEasyWeekPreStart() {
        var d = baseData(); d.apply(.toggleEasyWeek(monday: start.adding(days: 21)), today: start)
        let e = engine(d)
        // run (Tue): phased timer with auto-tick key
        let run = e.watchToday(for: start.adding(days: 1)); check(run, e, start.adding(days: 1))
        XCTAssertEqual(run.morning.last?.id, "run"); XCTAssertEqual(run.title, "Tue, Jan 5"); XCTAssertFalse(run.isToday)
        let timed = run.morning.last!.items.compactMap { i in i.timer.map { (i, $0) } }
        XCTAssertFalse(timed.isEmpty)
        for (i, t) in timed where t.phases.count > 1 { XCTAssertEqual(t.autoTickKey, i.id); XCTAssertEqual(t.day, run.day) }
        // Thursday intervals
        let thu = e.watchToday(for: start.adding(days: 3)); check(thu, e, start.adding(days: 3))
        XCTAssertEqual(thu.morning.last?.id, "thu"); XCTAssertEqual(thu.evening, [])
        XCTAssertNil(thu.eveningFreeLine == nil ? "" : nil)    // Thursday evening is free
        // hike (Sat): no "ten" session
        let hike = e.watchToday(for: start.adding(days: 5)); check(hike, e, start.adding(days: 5))
        XCTAssertEqual(hike.morning.map(\.id), ["hike"])
        XCTAssertTrue(hike.headline.contains("everything else is for"))
        // easy week
        let easy = e.watchToday(for: start.adding(days: 21)); check(easy, e, start.adding(days: 21))
        XCTAssertTrue(easy.weekLine.hasSuffix("easy week")); XCTAssertTrue(easy.headline.hasPrefix("Easy week"))
        XCTAssertEqual(easy.morning[1].items.count, 7)
        // pre-start
        let pre = e.watchToday(for: start.adding(days: -3)); check(pre, e, start.adding(days: -3))
        XCTAssertTrue(pre.isPreStart)
        XCTAssertEqual(pre.weekLine, "Week 1 starts Monday, January 4 · 3 days away")
        XCTAssertEqual(pre.morning.map(\.id), ["ten"]); XCTAssertEqual(pre.evening, [])
        XCTAssertNil(pre.eveningFreeLine)
    }

    func testEveryDayOfTheCycleBuildsCleanly() {
        for hike in ["sat", "sun"] {
            let d = AppData(documents: ["settings": .object(["start": .string(start.iso), "hike": .string(hike)])])
            let e = engine(d)
            for i in -10..<110 { check(e.watchToday(for: start.adding(days: i)), e, start.adding(days: i)) }
        }
    }

    func testTickStateAndCounts() {
        var d = baseData()
        d.apply(.toggleTick(key: "ten:br", day: start), today: start)
        d.apply(.toggleAll(sessionId: "gym", day: start), today: start)
        let e = engine(d); let w = e.watchToday(for: start)
        XCTAssertTrue(w.morning[0].items[0].isDone); XCTAssertFalse(w.morning[0].items[1].isDone)
        XCTAssertEqual(w.morning[0].done, 1); XCTAssertEqual(w.morning[0].total, 9)
        XCTAssertTrue(w.morning[1].isComplete)
        XCTAssertEqual(w.done, 9)
        XCTAssertEqual(w.done, e.todayScreen(for: start).done)
    }

    func testSwaps() {
        var d = baseData()
        let gymSwaps = engine(d).plan(for: start).morning.last!.swapOptions ?? []
        let replacing = gymSwaps.first { !$0.keepsSession }
        let keeping = gymSwaps.first { $0.keepsSession }
        if let r = replacing {
            d.apply(.toggleSwap(sessionId: "gym", option: r.key, day: start), today: start)
            let w = engine(d).watchToday(for: start).morning.last!
            XCTAssertEqual(w.items.count, 1); XCTAssertEqual(w.items[0].id, "gym:swap")
            XCTAssertEqual(w.total, 1); XCTAssertFalse(w.items[0].isDone)
            d.apply(.toggleTick(key: "gym:swap", day: start), today: start)
            XCTAssertTrue(engine(d).watchToday(for: start).morning.last!.isComplete)
        } else { XCTFail("no replacing swap on the gym card") }
        if let k = keeping {
            var d2 = baseData()
            d2.apply(.toggleSwap(sessionId: "gym", option: k.key, day: start), today: start)
            let w = engine(d2).watchToday(for: start).morning.last!
            XCTAssertEqual(w.items.count, 8); XCTAssertNotNil(w.swapNote)
        }
    }

    func testShortCue() {
        XCTAssertEqual(PlanEngine.shortCue("Gentle. Then more."), "Gentle.")
        XCTAssertEqual(PlanEngine.shortCue("No stop here"), "No stop here")
        let long = String(repeating: "word ", count: 40)
        let s = PlanEngine.shortCue(long)
        XCTAssertTrue(s.hasSuffix("…")); XCTAssertLessThanOrEqual(s.count, 91)
        XCTAssertEqual(PlanEngine.shortCue(""), "")
    }

    /// End to end: the watch ticks, the phone replays, and both give the same watch screen as the phone ticking directly.
    func testWatchTickMatchesPhoneTick() {
        var phone = baseData(); var log = AppliedLog()
        var watch = WatchReplica(installTag: "w")
        watch.receive(SyncEnvelope.make(from: phone, applied: log, today: start, sentAt: 1))
        let w0 = PlanEngine(data: watch.data, today: start).watchToday(for: start)
        let r = watch.applyLocal(.toggleTick(key: w0.morning[0].items[2].id, day: start), today: start, now: 5)
        SyncEngine.applyIncoming([ActionRecord(userInfo: r.userInfo())!], to: &phone, log: &log)
        var direct = baseData(); direct.apply(.toggleTick(key: "ten:hf", day: start), today: start)
        XCTAssertEqual(PlanEngine(data: phone, today: start).watchToday(for: start),
                       PlanEngine(data: direct, today: start).watchToday(for: start))
    }
}

final class WatchGlueTests: XCTestCase {
    func testHapticCues() {
        let c = SessionTimer.format(0)                      // keep the compiler honest about the module import
        XCTAssertEqual(c, "0:00")
        var t = SessionTimer(spec: TimerSpec(label: "Run", phases: [Phase(name: "Run 1", seconds: 5, kind: "run"),
                                                                     Phase(name: "Walk 1", seconds: 5, kind: "walk")],
                                              autoTickKey: "run:main", day: start), clock: { now })!
        XCTAssertEqual(t.startEvents.compactMap(HapticCue.init(event:)), [.start])
        var cues: [HapticCue] = []
        var finished: [TimerEvent] = []
        while !t.isFinished {
            now += 1
            let ev = t.update()
            cues += ev.compactMap(HapticCue.init(event:))
            finished += ev.filter { if case .finished = $0 { return true } else { return false } }
        }
        XCTAssertEqual(cues, [.click, .click, .click, .stop, .click, .click, .click, .notification])
        XCTAssertEqual(finished, [.finished(autoTickKey: "run:main", day: start)])
        XCTAssertNil(HapticCue(event: .finished(autoTickKey: nil, day: nil)))
        now = 0
    }

    func testAppCoreApplyRemote() {
        var core = AppCore(store: nil, today: start)
        var log = AppliedLog()
        let r1 = rec("a", 1, .toggleTick(key: "ten:br", day: start))
        let r2 = rec("b", 2, .markDone(key: "ten:br", day: start))
        XCTAssertEqual(core.applyRemote([r2, r1, r1], log: &log).map(\.id), ["a", "b"])
        XCTAssertEqual(core.data.dayDoc(start).tickKeys, ["ten:br"])
        XCTAssertTrue(core.applyRemote([r1, r2], log: &log).isEmpty)
    }
}
private var now: TimeInterval = 0
