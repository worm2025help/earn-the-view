import XCTest
import Foundation
import EarnTheViewCore   // NOT @testable: only the public API, exactly as the app target sees it

/// Mirrors, line for line, the core calls the SwiftUI views make (EarnTheViewMac/EarnTheView/*.swift), using only public API.
/// The views can't be compiled on Linux; if this file compiles and passes, every core name and type they use exists and is public.
final class AppUsageTests: XCTestCase {

    func testEveryCoreCallTheViewsMake() throws {
        let day = Day(iso: "2027-01-10")!                    // a Sunday in week 1
        var core = AppCore(store: nil, today: day)
        core.apply(.setStart(Day(iso: "2027-01-04")!))
        let engine = core.engine

        _ = ScreenHeader(kicker: "k", title: "t", lineHTML: "l")      // PagesView builds one from an InfoPage
        // TodayView
        let screen = engine.todayScreen(for: day)
        _ = (screen.header.kicker, screen.header.title, screen.header.lineHTML, screen.fraction, screen.progressLine, screen.isToday)
        _ = (screen.notTodayNote, screen.notices.shinCheckForYesterday, screen.notices.missedYesterday, screen.notices.retestWeek,
             screen.notices.retestIncludesTripCheck, screen.notices.cycleComplete, screen.shinPromptDay, screen.cycleCompleteText)
        _ = (screen.showSundayCheckIn, screen.sundayCheckInDone, screen.noteLabel, screen.eveningFreeLine, screen.isPreStart)
        XCTAssertTrue(screen.showSundayCheckIn)
        let plan = engine.plan(for: day)
        let doc = core.data.dayDoc(day)
        for session in plan.morning + plan.evening {
            _ = (session.id, session.title, session.tickAll, session.line, session.why, session.hasHikePicker, session.swapWhy,
                 session.hasRestTimer, session.foot, session.hasBackCheck, session.hasShinCheck)
            _ = engine.cardSubtitle(for: session, in: doc)
            let swap = engine.activeSwap(for: session, in: doc)
            _ = (swap?.key, swap?.option.keepsSession, swap?.option.text, swap?.option.label, swap?.option.demos, swap?.option.intervals)
            _ = engine.swapTimerSpec(for: session, in: doc, day: day)
            for o in session.swapOptions ?? [] { _ = (o.key, o.label) }
            for item in session.items {
                _ = (item.id, item.label, item.name, item.dose, item.cue, item.why, item.link, item.demos, item.lift, item.timerSeconds)
                _ = (item.phases != nil, item.steps?.first?.text, item.steps?.first?.demos)
                _ = engine.timerButtonTitle(for: item)
                _ = engine.timerSpec(for: item, in: session, day: day)
                if let lift = item.lift {
                    let h = engine.liftHint(lift, on: day)
                    _ = (h.unit, h.lastWeight, h.text, h.chipLabel, h.feltEasyOn, h.currentWeightText)
                }
            }
        }
        _ = engine.hikeWeekday(for: day)
        let hinge = engine.hingeStatus(at: day)
        _ = (hinge.text, hinge.canGoBack, hinge.canMoveUp, hinge.moveUpRecommended)
        let run = engine.runStatus(at: day)
        _ = (run.text, run.canUndo)
        _ = (engine.prepDoneCount, engine.tripDoneCount, core.data.prepDone(0), core.data.tripDone(0))
        _ = (doc.backLight, doc.shinLight, doc.note, doc.isTicked("x"))
        for l in Content.backLights + Content.shinLights { _ = (l.key, l.name, l.text) }
        for p in Content.prepItems { _ = (p.text, p.why) }
        _ = Content.swapLabels["easy"]
        _ = PlanEngine.demoName("tbdl"); _ = PlanEngine.demoVideo("tbdl")?.url; _ = PlanEngine.demoVideo("tbdl")?.shortName; _ = PlanEngine.demoVideo("tbdl")?.title
        _ = (PlanEngine.exerciseMedia("tbdl")?.aspectRatio, PlanEngine.exerciseMedia("tbdl")?.isIllustration)

        // every UserAction the views build
        let mon = day.monday
        let actions: [UserAction] = [
            .toggleTick(key: "a:b", day: day), .toggleAll(sessionId: "ten", day: day), .toggleSwap(sessionId: "gym", option: "busy", day: day),
            .setHikeDay("sat", viewing: day), .setBackLight("g", day: day), .setShinLight("g", day: day), .startToday, .startNextMonday,
            .setStart(day), .changeHingeStage(1), .adjustRun(.repeatNextWeek, viewing: day), .adjustRun(.dropBackNow, viewing: day),
            .adjustRun(.undo, viewing: day), .toggleEasyWeek(monday: mon), .toggleThursdaySwap(option: "easy", day: day),
            .rate(question: "en", value: 3, viewing: mon), .togglePrep(0), .toggleTrip(0), .toggleLiftEasy(lift: "b1push", day: day),
            .setLiftWeight(lift: "b1push", weight: 50, day: day), .setBenchmark(column: "w0", key: "hang", value: .number(30)),
            .setBenchmark(column: "w0", key: "toe", value: .text("Palms")), .setSetting(key: "unit", value: "kg"),
            .setSetting(key: "pyr", value: "1"), .setSetting(key: "hike", value: "sun"), .setBodyweight(80), .setNote("n", day: day)
        ]
        for a in actions { core.apply(a) }

        // WeekView
        let w = engine.weekScreen(containing: day)
        _ = (w.header.title, w.monday, w.hasWeekCards, w.easyButtonTitle, w.easyHint, w.isForcedEasy)
        for r in w.rows { _ = (r.day, r.label, r.isToday, r.morning, r.evening, r.doneText) }
        for c in w.cards { _ = (c.title, c.body, c.bodyHTML, c.hintHTML) }
        // PlanView
        let p = engine.planScreen(viewing: day)
        for c in p.map { _ = (c.week, c.block, c.isEasy, c.isCurrent) }
        for b in p.bars { _ = (b.week, b.fraction, b.label, b.isCurrent) }
        for r in p.rows { _ = (r.week, r.weekText, r.lifts, r.thursday, r.run, r.vest, r.isCurrent) }
        for b in p.blocks {
            _ = (b.number, b.title, b.subtitle, b.fun, b.isCurrent, b.thursday.text, b.thursday.demos)
            for l in b.lifts { _ = (l.text, l.demos) }
        }
        _ = (p.hinge.text, p.currentHingeRow)
        for r in Content.hingeRoadmap { _ = (r.stage, r.when, r.what, r.moveOn) }
        // CheckInView
        let c = engine.checkInScreen(viewing: day)
        _ = (c.header.title, c.monday, c.trendWeeks, c.symmetryNotes)
        for r in c.ratings { _ = (r.question.key, r.question.name, r.value) }
        for s in c.suggestions { _ = (s.title, s.detail); for b in s.buttons { _ = (b.label, b.action, b.value, b.day, b.href, b.primary) } }
        for t in c.trend { _ = (t.key, t.name, t.values) }
        for d in Content.benchmarks { _ = (d.key, d.name, d.unitSuffix, d.tip, d.options); _ = engine.benchmarkDelta(d.key, column: "w8")?.text; _ = engine.benchmarkDelta(d.key, column: "w8")?.improved; _ = engine.benchmarkText(column: "w0", key: d.key) }
        _ = NavSection(href: "#back")
        // SetupView
        let cfg = engine.config
        _ = (cfg.start.date(), cfg.hike, cfg.isKg, cfg.bodyweightUnit, cfg.bodyweight, cfg.longHoldPyramid)
        _ = (engine.whereYouAreLine(viewing: day), engine.extraEasyWeeks.first?.monday, engine.extraEasyWeeks.first?.label)
        _ = Day(date: Date())
        // pages
        for page in [Content.backCare, Content.guide] {
            _ = (page.kicker, page.title, page.lineHTML)
            for card in page.cards {
                _ = (card.title, card.isRedFlag)
                for b in card.blocks { _ = (b.kind, b.text, b.summary); for i in b.items ?? [] { _ = (i.html, i.videos) }; for l in b.lights ?? [] { _ = (l.tone, l.html) } }
            }
        }
        for r in Content.rules { _ = (r.title, r.text, r.chapter) }
        for e in Content.excuses { _ = (e.quote, e.reply) }
        for ch in Content.chapters { _ = (ch.number, ch.title, ch.bullets) }
        for g in Content.demoGroups { _ = (g.title, g.ids) }
        for v in Content.followAlongVideos { _ = (v.label, v.description, v.url) }
        _ = (PlanEngine.whyHeader.title, PlanEngine.setupHeader.title, Content.extraCards.map(\.title))
        _ = NavSection.allCases.map { ($0.id, $0.title, $0.symbol) }

        // AppModel's use of AppCore and the timer
        _ = (core.viewing, core.today, core.message, core.storageLine, core.exportText(), core.timer == nil)
        core.moveDay(by: 1); core.moveWeek(by: -1); core.goToday(); core.clearMessage(); core.refreshToday(day)
        core.viewing = day
        let item = plan.morning[0].items.first { $0.timerSeconds != nil }!
        var events = core.startTimer(engine.timerSpec(for: item, in: plan.morning[0], day: day)!)
        events += core.tickTimer(); core.togglePauseTimer(); core.togglePauseTimer()
        let t = core.timer!
        _ = (t.title, t.remainingText, t.nextLabel, t.pauseButtonTitle, t.kind)
        events += core.skipTimer(); core.stopTimer()
        for e in events { switch e { case .beep(let f, let d, let n): _ = (f, d, n); case .finished(let k, let dd): _ = (k, dd) } }
        _ = TimerSpec.rest(day: day)
        _ = FileStore.defaultDirectory()
        try core.importData(core.exportText())
        _ = InlineMarkup.plainText("<b>x</b>"); _ = InlineMarkup.parse("x").first.map { ($0.text, $0.bold, $0.italic, $0.link) }
        XCTAssertEqual(AppData(jsonString: core.exportText()), core.data)
    }

    /// Imported or typed junk numbers must not trap the views.
    func testAbsurdNumbersDoNotTrap() {
        let day = Day(iso: "2027-01-10")!
        var core = AppCore(store: nil, today: day)
        core.apply(.setSetting(key: "hs", value: "abc"))
        core.apply(.setSetting(key: "bw", value: "1e300"))
        XCTAssertEqual(core.engine.config.hingeStage, 1)
        XCTAssertEqual(core.engine.config.bodyweight, 180)
        core.apply(.setBodyweight(.infinity))
        core.apply(.setLiftWeight(lift: "b1push", weight: .nan, day: day))
        XCTAssertNil(core.data.dayDoc(day).liftLog("b1push")?.weight?.numberValue)
        _ = core.engine.todayScreen(for: day)
        _ = core.engine.plan(for: day)
    }
}
