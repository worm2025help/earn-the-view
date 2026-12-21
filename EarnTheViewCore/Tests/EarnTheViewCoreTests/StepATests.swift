import XCTest
import Foundation
@testable import EarnTheViewCore

// MARK: InlineMarkup

final class InlineMarkupTests: XCTestCase {

    func testBasicRuns() {
        let r = InlineMarkup.parse("Plain <b>bold</b> and <i>it</i> &amp; <a href=\"https://x.test/a?b=1&amp;c=2\" target=\"_blank\">link</a>.<br>Next&nbsp;line &rsquo;")
        XCTAssertEqual(r, [
            InlineRun(text: "Plain "),
            InlineRun(text: "bold", bold: true),
            InlineRun(text: " and "),
            InlineRun(text: "it", italic: true),
            InlineRun(text: " & "),
            InlineRun(text: "link", link: "https://x.test/a?b=1&c=2"),
            InlineRun(text: ".\nNext\u{00A0}line \u{2019}")
        ])
    }

    func testNestedAndUnclosedAndUnknown() {
        XCTAssertEqual(InlineMarkup.parse("<b>a<i>b</i></b>c"),
                       [InlineRun(text: "a", bold: true), InlineRun(text: "b", bold: true, italic: true), InlineRun(text: "c")])
        XCTAssertEqual(InlineMarkup.plainText("<span class=x>hi</span> 2 < 3 &#8212; &#x2014; &bogus;"), "hi 2 < 3 \u{2014} \u{2014} &bogus;")
        XCTAssertEqual(InlineMarkup.plainText("<b>never closed"), "never closed")
        XCTAssertEqual(InlineMarkup.parse("<b>never closed"), [InlineRun(text: "never closed", bold: true)])
        XCTAssertEqual(InlineMarkup.parse(""), [])
    }

    /// Every string in the static content and in a year of generated plans parses without leaving a tag or entity behind.
    func testNoRawMarkupAnywhere() throws {
        var strings: [String] = []
        func walk(_ v: JSONValue) {
            switch v {
            case .string(let s): strings.append(s)
            case .array(let a): a.forEach(walk)
            case .object(let o): o.values.forEach(walk)
            default: break
            }
        }
        walk(try jv(ContentBundle.current))
        let start = Day(iso: "2027-01-04")!
        for hike in ["sat", "sun"] {
            let data = AppData(documents: ["settings": .object(["start": .string(start.iso), "hike": .string(hike)])])
            let e = PlanEngine(data: data, today: start)
            for i in -10..<110 {
                let d = start.adding(days: i)
                walk(try jv(e.plan(for: d)))
                strings.append(e.headline(for: d))
                strings.append(e.liftHint("b1push", on: d).text ?? "")
                strings.append(e.hingeStatus(at: d).text)
                strings.append(e.runStatus(at: d).text)
                strings.append(e.todayScreen(for: d).header.lineHTML)
            }
        }
        strings.append(TodayText.missedHTML); strings.append(TodayText.retestHTML(includingTrip: true))
        XCTAssertGreaterThan(strings.count, 500)
        let tag = try NSRegularExpression(pattern: "<[A-Za-z/]")
        let entity = try NSRegularExpression(pattern: "&[#A-Za-z0-9]+;")
        for s in Set(strings) {
            let text = InlineMarkup.parse(s).map(\.text).joined()
            let r = NSRange(text.startIndex..., in: text)
            XCTAssertNil(tag.firstMatch(in: text, range: r), "raw tag left in: \(s)")
            XCTAssertNil(entity.firstMatch(in: text, range: r), "raw entity left in: \(s)")
            for run in InlineMarkup.parse(s) where run.link != nil { XCTAssertTrue(run.link!.hasPrefix("http"), s) }
        }
    }
}

// MARK: SessionTimer

final class FakeClock { var t: TimeInterval = 1000; func now() -> TimeInterval { t } }

final class SessionTimerTests: XCTestCase {

    func testSingleHoldCountsDownAndFinishes() {
        let c = FakeClock()
        var t = SessionTimer(spec: .hold(label: "Side plank", seconds: 10), clock: c.now)!
        XCTAssertEqual(t.startEvents, [.beep(frequency: 660, duration: 0.18, count: 2)])
        XCTAssertEqual(t.title, "Side plank · Side plank")
        XCTAssertEqual(t.nextLabel, "Last one")
        XCTAssertEqual(t.remainingText, "0:10")
        c.t += 4.2
        XCTAssertEqual(t.remainingSeconds, 6)
        XCTAssertEqual(t.update(), [])
        c.t += 3.0                                   // 2.8 s left: first countdown beep (3 shown)
        XCTAssertEqual(t.remainingSeconds, 3)
        XCTAssertEqual(t.update(), [.beep(frequency: 440, duration: 0.08, count: 1)])
        XCTAssertEqual(t.update(), [])               // no repeat for the same second
        c.t += 1.0
        XCTAssertEqual(t.update(), [.beep(frequency: 440, duration: 0.08, count: 1)])   // 2
        c.t += 1.0
        XCTAssertEqual(t.update(), [.beep(frequency: 440, duration: 0.08, count: 1)])   // 1
        c.t += 1.0                                   // done
        let ev = t.update()
        XCTAssertEqual(ev, [.beep(frequency: 1175, duration: 0.2, count: 3), .finished(autoTickKey: nil, day: nil)])
        XCTAssertTrue(t.isFinished)
        XCTAssertEqual(t.update(), [])
    }

    func testRunWalkPhasesAndAutoTick() {
        let c = FakeClock()
        let day = Day(iso: "2027-02-02")!
        let spec = TimerSpec(label: "Run/walk", phases: [Phase(name: "Run 1 of 2", seconds: 180, kind: "run"),
                                                         Phase(name: "Walk 1 of 2", seconds: 60, kind: "walk"),
                                                         Phase(name: "Run 2 of 2", seconds: 180, kind: "run")],
                             autoTickKey: "run:main", day: day)
        var t = SessionTimer(spec: spec, clock: c.now)!
        XCTAssertEqual(t.startEvents, [.beep(frequency: 988, duration: 0.18, count: 2)])
        XCTAssertEqual(t.title, "Run/walk · Run 1 of 2")
        XCTAssertEqual(t.nextLabel, "Next: Walk 1 of 2, 1:00")
        c.t += 180
        XCTAssertEqual(t.update(), [.beep(frequency: 523, duration: 0.22, count: 1)])   // walk starts
        XCTAssertEqual(t.phaseIndex, 1)
        XCTAssertEqual(t.remainingText, "1:00")
        XCTAssertEqual(t.kind, "walk")
        XCTAssertEqual(t.nextLabel, "Next: Run 2 of 2, 3:00")
        let skip = t.skip()                                   // Skip jumps to the run
        XCTAssertEqual(skip, [.beep(frequency: 988, duration: 0.22, count: 2)])
        XCTAssertEqual(t.phaseIndex, 2)
        XCTAssertEqual(t.nextLabel, "Last one")
        let end = t.skip()
        XCTAssertEqual(end, [.beep(frequency: 1175, duration: 0.2, count: 3), .finished(autoTickKey: "run:main", day: day)])
        XCTAssertTrue(t.isFinished)
    }

    func testPauseResumeKeepsRemainingTime() {
        let c = FakeClock()
        var t = SessionTimer(spec: .rest(), clock: c.now)!
        XCTAssertEqual(t.title, "Rest between pairs · Rest")
        c.t += 30
        t.pause()
        XCTAssertEqual(t.pauseButtonTitle, "Resume")
        c.t += 500                                  // time passes while paused
        XCTAssertEqual(t.remainingSeconds, 60)
        XCTAssertEqual(t.update(), [])
        t.resume()
        XCTAssertEqual(t.pauseButtonTitle, "Pause")
        c.t += 59.5
        XCTAssertEqual(t.remainingSeconds, 1)
        c.t += 1
        XCTAssertTrue(t.update().contains(.finished(autoTickKey: nil, day: nil)))
    }

    func testStopAndPerSideAndIntervals() {
        let c = FakeClock()
        var t = SessionTimer(spec: .perSide(label: "Side plank", seconds: 30), clock: c.now)!
        XCTAssertEqual(t.title, "Side plank · Left side")
        XCTAssertEqual(t.nextLabel, "Next: Right side, 0:30")
        t.stop()
        XCTAssertTrue(t.isFinished)
        XCTAssertEqual(t.update(), [])

        let iv = PlanEngine.intervalPhases([3, 180, 120])
        XCTAssertEqual(iv.map(\.name), ["Hard 1 of 3", "Easy 1 of 2", "Hard 2 of 3", "Easy 2 of 2", "Hard 3 of 3"])
        var u = SessionTimer(spec: TimerSpec(label: "Air bike", phases: iv, autoTickKey: "thu:iv"), clock: c.now)!
        XCTAssertEqual(u.startEvents, [.beep(frequency: 988, duration: 0.18, count: 2)])
        c.t += 180
        XCTAssertEqual(u.update(), [.beep(frequency: 523, duration: 0.22, count: 1)])
        XCTAssertEqual(u.kind, "easy")
        XCTAssertNil(SessionTimer(spec: TimerSpec(label: "x", phases: []), clock: c.now))
    }

    func testPlanTimerSpecs() {
        let start = Day(iso: "2027-01-04")!
        let e = PlanEngine(data: AppData(documents: ["settings": .object(["start": .string(start.iso)])]), today: start)
        let pl = e.plan(for: start.adding(days: 1))        // Tuesday: the 10 + run/walk
        let ten = pl.morning[0]
        let hold = ten.items.first { $0.timerSeconds != nil }!
        XCTAssertEqual(e.timerSpec(for: hold, in: ten, day: start)?.phases.count, 1)
        XCTAssertEqual(e.timerButtonTitle(for: hold), hold.timerSeconds! < 60 ? "\(hold.timerSeconds!) s" : SessionTimer.format(hold.timerSeconds!))
        let run = pl.morning[1].items.first { $0.phases != nil }!
        let spec = e.timerSpec(for: run, in: pl.morning[1], day: start)!
        XCTAssertEqual(spec.autoTickKey, "run:" + run.id)
        XCTAssertEqual(e.timerButtonTitle(for: run), "Start")
        XCTAssertEqual(SessionTimer.format(75), "1:15")
    }
}

// MARK: FileStore

final class FileStoreTests: XCTestCase {
    func tempDir() -> URL {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("etv-test-\(UUID().uuidString)")
        addTeardownBlock { try? FileManager.default.removeItem(at: u) }
        return u
    }
    let sample = #"{"settings":{"start":"2027-01-04","unit":"kg"},"d2027-01-04":{"t":{"ten:br":1},"note":"é"},"future":{"x":[1,2]}}"#

    func testMissingFileIsEmptyAndSaveLoadRoundTrips() throws {
        let store = FileStore(directory: tempDir())
        XCTAssertEqual(try store.load().documents.count, 0)
        let data = AppData(jsonString: sample)
        try store.save(data, today: Day(iso: "2027-01-05")!)
        XCTAssertEqual(try store.load(), data)
        XCTAssertEqual(try String(contentsOf: store.fileURL, encoding: .utf8), data.jsonString())
        XCTAssertTrue(store.backupFiles().isEmpty, "first save has nothing to back up")
    }

    func testDailyBackupKeepsFirstStateOfTheDay() throws {
        let store = FileStore(directory: tempDir(), keepBackups: 2)
        var data = AppData(jsonString: sample)
        let d1 = Day(iso: "2027-01-05")!
        try store.save(data, today: d1)
        data.documents["extra"] = .number(1)
        try store.save(data, today: d1)                       // backs up the first state
        data.documents["extra"] = .number(2)
        try store.save(data, today: d1)                       // same day: backup untouched
        XCTAssertEqual(store.backupFiles(), ["etv-v1-2027-01-05.json"])
        let backup = try String(contentsOf: store.backupDirectory.appendingPathComponent("etv-v1-2027-01-05.json"), encoding: .utf8)
        XCTAssertEqual(AppData(jsonString: backup).documents["extra"], nil)
        for i in 6...9 { try store.save(data, today: Day(iso: "2027-01-0\(i)")!) }
        XCTAssertEqual(store.backupFiles().count, 2, "old backups are pruned")
        XCTAssertEqual(store.backupFiles().last, "etv-v1-2027-01-09.json")
    }

    func testImportReplacesEverythingAfterValidation() throws {
        let store = FileStore(directory: tempDir())
        try store.save(AppData(jsonString: #"{"old":{"a":1}}"#), today: Day(iso: "2027-01-05")!)
        XCTAssertThrowsError(try store.importReplacing("nope", today: Day(iso: "2027-01-05")!)) { XCTAssertEqual($0 as? FileStoreError, .notJSON) }
        XCTAssertThrowsError(try store.importReplacing("[1]")) { XCTAssertEqual($0 as? FileStoreError, .notAnObject) }
        XCTAssertThrowsError(try store.importReplacing("  {} ")) { XCTAssertEqual($0 as? FileStoreError, .empty) }
        XCTAssertNotNil(try store.load().documents["old"], "failed imports leave the saved data alone")
        let imported = try store.importReplacing("\n" + sample + "\n", today: Day(iso: "2027-01-05")!)
        XCTAssertNil(imported.documents["old"])
        XCTAssertEqual(try store.load(), imported)
        // a double-encoded string (what copy(JSON.stringify(...)) can give) is accepted too
        let quoted = String(decoding: try JSONEncoder().encode(sample), as: UTF8.self)
        XCTAssertEqual(try FileStore.validate(quoted), AppData(jsonString: sample))
        XCTAssertEqual(store.exportString(imported), imported.jsonString())
    }

    func testCorruptFileThrowsInsteadOfBeingOverwrittenBlindly() throws {
        let dir = tempDir()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try "garbage".write(to: dir.appendingPathComponent(FileStore.fileName), atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try FileStore(directory: dir).load())
    }
}

// MARK: Presentation

final class PresentationTests: XCTestCase {
    func engine(start: String = "2027-01-04", today: String) -> PlanEngine {
        PlanEngine(data: AppData(documents: ["settings": .object(["start": .string(start)])]), today: Day(iso: today)!)
    }

    func testDateText() {
        let d = Day(iso: "2027-03-13")!     // a Saturday
        XCTAssertEqual(d.longText, "Saturday, March 13")
        XCTAssertEqual(d.shortText, "Sat, Mar 13")
        XCTAssertEqual(d.monthDayText, "March 13")
    }

    func testTodayHeaderInAndBeforeThePlan() {
        let e = engine(today: "2027-01-05")
        let s = e.todayScreen(for: Day(iso: "2027-01-05")!)
        XCTAssertEqual(s.header.title, "Today, Tuesday, January 5")
        XCTAssertEqual(s.header.kicker, "Week 1 of 12 · Block 1: \(Content.blocks[0].name)")
        XCTAssertTrue(s.progressLine.hasPrefix("0 of "))
        XCTAssertTrue(s.progressLine.contains("evening: Yoga"), s.progressLine)
        XCTAssertNil(s.notTodayNote)
        let other = e.todayScreen(for: Day(iso: "2027-01-06")!)
        XCTAssertEqual(other.header.title, "Wednesday, January 6")
        XCTAssertEqual(other.notTodayNote, "You’re looking at Wednesday, January 6, not today.")

        let pre = engine(start: "2027-01-11", today: "2027-01-08").todayScreen(for: Day(iso: "2027-01-08")!)
        XCTAssertEqual(pre.header.kicker, "Week 1 starts Monday, January 11 · 3 days away")
        XCTAssertTrue(pre.isPreStart)
        XCTAssertFalse(pre.progressLine.contains("evening"))
        XCTAssertNil(pre.eveningFreeLine)
        XCTAssertEqual(e.todayScreen(for: Day(iso: "2027-01-09")!).eveningFreeLine, "Evening: free. Rest is part of the plan.")
        XCTAssertTrue(e.todayScreen(for: Day(iso: "2027-01-10")!).showSundayCheckIn)
    }

    func testWeekAndPlanScreens() {
        let e = engine(today: "2027-01-05")
        let w = e.weekScreen(containing: Day(iso: "2027-01-07")!)
        XCTAssertEqual(w.rows.count, 7)
        XCTAssertEqual(w.rows[0].day, Day(iso: "2027-01-04")!)
        XCTAssertTrue(w.rows[1].isToday)
        XCTAssertEqual(w.cards.map(\.title), ["Gym", "Thursday", "Run/walk", "Evenings + hike"])
        XCTAssertEqual(w.header.title, "Week 1")
        XCTAssertEqual(w.easyButtonTitle, "Make this an easy week")
        let p = e.planScreen(viewing: Day(iso: "2027-01-05")!)
        XCTAssertEqual(p.map.count, 12)
        XCTAssertEqual(p.map.filter(\.isEasy).map(\.week), [4, 8, 12])
        XCTAssertEqual(p.rows[11].run, "25–27 min")
        XCTAssertEqual(p.rows[0].run, "6 × (3/1)")
        XCTAssertEqual(p.rows[3].weekText, "4 easy")
        XCTAssertEqual(p.rows[7].weekText, "8 easy · retest")
        XCTAssertEqual(p.bars[11].label, "25–27 min")
        XCTAssertEqual(p.blocks.count, 3)
        XCTAssertTrue(p.blocks[0].isCurrent)
        XCTAssertEqual(p.currentHingeRow, 1)
    }

    func testCheckInScreenTrendAndBenchmarkText() {
        var d = AppData(documents: ["settings": .object(["start": .string("2027-01-04")])])
        let mon = Day(iso: "2027-01-04")!
        let e0 = PlanEngine(data: d, today: mon)
        d.apply(.rate(question: "en", value: 2, viewing: mon), today: mon)
        d.apply(.setBenchmark(column: "w0", key: "hang", value: .number(31.5)), today: mon)
        d.apply(.setBenchmark(column: "w0", key: "toe", value: .text("Knuckles")), today: mon)
        let e = PlanEngine(data: d, today: mon)
        _ = e0
        let c = e.checkInScreen(viewing: mon)
        XCTAssertEqual(c.ratings.first { $0.question.key == "en" }?.value, 2)
        XCTAssertEqual(c.trend.first { $0.key == "en" }?.values.last ?? nil, 2)
        XCTAssertEqual(c.trendWeeks.last, "W1")
        XCTAssertEqual(c.trendWeeks.first, "–")
        XCTAssertEqual(e.benchmarkText(column: "w0", key: "hang"), "31.5")
        XCTAssertEqual(e.benchmarkText(column: "w0", key: "toe"), "Knuckles")
        XCTAssertEqual(e.benchmarkText(column: "w8", key: "hang"), "")
        XCTAssertEqual(Content.benchmarks.first { $0.type == "sel" }?.options.count, 5)
    }

    func testMediaMetadataMatchesDemoIds() {
        // every demo id used by the plan has media metadata or at least a name
        let e = engine(today: "2027-01-05")
        let ids = Set(Content.exerciseMedia.map(\.id))
        XCTAssertEqual(ids.count, 65)
        for i in 0..<14 {
            for s in e.plan(for: Day(iso: "2027-01-04")!.adding(days: i)).morning {
                for it in s.items { for v in it.demos ?? [] { XCTAssertNotNil(PlanEngine.demoVideo(v), v) } }
            }
        }
    }
}

// MARK: AppCore

final class AppCoreTests: XCTestCase {
    func tempStore() -> FileStore {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("etv-core-\(UUID().uuidString)")
        addTeardownBlock { try? FileManager.default.removeItem(at: u) }
        return FileStore(directory: u)
    }

    func testFirstLaunchSavesStartAndActionsPersist() throws {
        let store = tempStore(); let c = FakeClock()
        let today = Day(iso: "2027-01-06")!
        var core = AppCore(store: store, today: today, clock: c.now)
        XCTAssertEqual(core.data.settings.start, Day(iso: "2027-01-11"))      // next Monday
        core.apply(.toggleTick(key: "ten:br", day: today))
        core.apply(.setNote("hello", day: today))
        let reloaded = AppCore(store: store, today: today, clock: c.now)
        XCTAssertTrue(reloaded.data.dayDoc(today).isTicked("ten:br"))
        XCTAssertEqual(reloaded.data.dayDoc(today).note, "hello")
        core.moveDay(by: 1); XCTAssertEqual(core.viewing, today.adding(days: 1))
        core.goToday(); XCTAssertEqual(core.viewing, today)
        core.refreshToday(today.adding(days: 1)); XCTAssertEqual(core.viewing, today.adding(days: 1))
    }

    func testTimerAutoTicksTheItem() throws {
        let c = FakeClock(); let today = Day(iso: "2027-01-05")!
        var core = AppCore(store: nil, today: today, clock: c.now)
        core.apply(.setStart(Day(iso: "2027-01-04")!))
        let pl = core.engine.plan(for: today)
        let ss = pl.morning[1]
        let item = ss.items.first { $0.phases != nil }!
        let spec = core.engine.timerSpec(for: item, in: ss, day: today)!
        XCTAssertFalse(core.startTimer(spec).isEmpty)
        XCTAssertNotNil(core.timer)
        core.togglePauseTimer(); c.t += 10_000; XCTAssertEqual(core.tickTimer(), [])
        core.togglePauseTimer()
        var finished = false
        for _ in 0..<40 {
            if core.timer == nil { break }
            let ev = core.skipTimer()
            if ev.contains(where: { if case .finished = $0 { return true }; return false }) { finished = true }
        }
        XCTAssertTrue(finished)
        XCTAssertNil(core.timer)
        XCTAssertTrue(core.data.dayDoc(today).isTicked(ss.id + ":" + item.id))
        // Stop does not tick
        let hold = core.engine.plan(for: today).morning[0].items.first { $0.timerSeconds != nil }!
        _ = core.startTimer(core.engine.timerSpec(for: hold, in: core.engine.plan(for: today).morning[0], day: today)!)
        core.stopTimer(); XCTAssertNil(core.timer)
        XCTAssertFalse(core.data.dayDoc(today).isTicked("ten:" + hold.id))
    }

    func testImportExportAndCorruptFileBlocksSaving() throws {
        let store = tempStore(); let today = Day(iso: "2027-01-06")!
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        try "garbage".write(to: store.fileURL, atomically: true, encoding: .utf8)
        var core = AppCore(store: store, today: today)
        XCTAssertTrue(core.saveBlocked); XCTAssertNotNil(core.message)
        core.apply(.setNote("x", day: today))
        XCTAssertEqual(try String(contentsOf: store.fileURL, encoding: .utf8), "garbage", "corrupt file untouched")
        XCTAssertThrowsError(try core.importData("nope"))
        try core.importData(#"{"settings":{"start":"2027-02-01","unit":"kg"}}"#)
        XCTAssertFalse(core.saveBlocked)
        XCTAssertEqual(core.engine.config.unit, "kg")
        XCTAssertEqual(AppData(jsonString: core.exportText()), core.data)
        XCTAssertEqual(try store.load(), core.data)
        // importing again snapshots what was there before
        try core.importData(#"{"settings":{"start":"2027-03-01"}}"#)
        XCTAssertTrue(store.backupFiles().contains("etv-v1-2027-01-06-before-import.json"), "\(store.backupFiles())")
        let snap = try String(contentsOf: store.backupDirectory.appendingPathComponent("etv-v1-2027-01-06-before-import.json"), encoding: .utf8)
        XCTAssertTrue(snap.contains("2027-02-01"))
    }
}
