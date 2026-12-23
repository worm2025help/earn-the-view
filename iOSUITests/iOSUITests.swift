import XCTest

/// Drives the real iPhone app (a fresh, empty store; "today" is pinned to Monday 2026-12-21) by tapping.
final class iOSUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ETVFreshStore", "YES", "-ETVDate", "2026-12-21"]
        app.launch()
        XCTAssertTrue(el("screen-today").waitForExistence(timeout: 30), "Today did not appear\n\(app.debugDescription)")
    }

    // MARK: helpers

    func el(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    func dump(_ why: String) {
        print("=== UI DUMP: \(why)\n\(app.debugDescription)\n=== END")
        let a = XCTAttachment(string: "\(why)\n\(app.debugDescription)")
        a.lifetime = .keepAlways
        add(a)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.lifetime = .keepAlways
        shot.name = "failure: \(why)"
        add(shot)
    }

    @discardableResult
    func wait(_ what: String, timeout: TimeInterval = 8, _ cond: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if cond() { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        if cond() { return true }
        dump("timed out waiting for: \(what)")
        XCTFail("timed out waiting for: \(what)")
        return false
    }

    func reveal(_ id: String) {
        let e = el(id)
        _ = e.waitForExistence(timeout: 8)
        var n = 0
        while !(e.exists && e.isHittable) && n < 30 {
            if n < 15 { app.swipeUp(velocity: .slow) } else { app.swipeDown(velocity: .slow) }
            n += 1
        }
    }

    func tap(_ id: String) {
        reveal(id)
        let e = el(id)
        guard e.exists else { dump("no element \(id)"); XCTFail("no element \(id)"); return }
        e.tap()
        RunLoop.current.run(until: Date().addingTimeInterval(0.35))
    }

    func value(_ id: String) -> String { (el(id).value as? String) ?? "" }
    func label(_ id: String) -> String { el(id).label }
    func expectValue(_ id: String, _ v: String) { wait("\(id) value == \(v) (is '\(value(id))')") { self.value(id) == v } }
    func expectLabel(_ id: String, contains s: String) { wait("\(id) label contains '\(s)' (is '\(label(id))')") { self.label(id).localizedCaseInsensitiveContains(s) } }
    func expectThere(_ id: String) { wait("\(id) exists") { self.el(id).exists } }
    func expectGone(_ id: String) { wait("\(id) disappears") { !self.el(id).exists } }

    func tab(_ name: String) {
        let b = app.tabBars.buttons[name]
        XCTAssertTrue(b.waitForExistence(timeout: 8), "no tab \(name)")
        b.tap()
    }

    func openMore(_ title: String, screen: String) {
        tab("More")
        let row = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", title)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8), "no More row \(title)")
        row.tap()
        expectThere("screen-" + screen)
    }

    func typeIn(_ id: String, _ text: String) {
        tap(id)
        let e = el(id)
        if let current = e.value as? String, !current.isEmpty, current != e.placeholderValue {
            e.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        }
        e.typeText(text)
    }

    /// A weight stepper's number opens a sheet: type the exact weight, then Done.
    func enterWeight(_ lift: String, _ text: String) {
        tap("weight-" + lift)
        expectThere("weight-field-" + lift)
        typeIn("weight-field-" + lift, text)
        tap("weight-done")
        expectGone("weight-field-" + lift)
    }

    /// Opens a session's swap menu and picks an option (a button in the menu).
    func chooseSwap(_ session: String, _ option: String) {
        tap("swap-menu-" + session)
        let item = app.buttons[option]
        XCTAssertTrue(item.waitForExistence(timeout: 8), "no menu item \(option)")
        item.tap()
        RunLoop.current.run(until: Date().addingTimeInterval(0.35))
    }

    func swapMenuText(_ session: String) -> String { label("swap-menu-" + session) + " " + value("swap-menu-" + session) }

    func closeKeyboard() {
        let done = app.buttons["Done"]
        if done.exists { done.tap() }
    }

    func startToday() {
        openMore("Setup", screen: "setup")
        tap("setup-start-today")
        tab("Today")
        expectThere("screen-today")
        expectLabel("band-kicker", contains: "Week 1 of 12")
    }

    // MARK: tests

    func testEveryTabAndMoreOpens() {
        for (t, s) in [("Week", "week"), ("12 weeks", "plan"), ("Check-in", "checkin"), ("Today", "today")] {
            tab(t); expectThere("screen-" + s)
        }
        for (t, s) in [("Setup", "setup"), ("Why", "why")] { openMore(t, screen: s) }
        tab("Today"); expectThere("screen-today")
    }

    func testTodayCoreFlow() {
        startToday()

        expectValue("tick-ten:br", "not done")
        tap("tick-ten:br")
        expectValue("tick-ten:br", "done")
        tap("tick-ten:br")
        expectValue("tick-ten:br", "not done")

        tap("why-session-gym")
        expectValue("why-session-gym", "expanded")
        tap("why-session-gym")
        expectValue("why-session-gym", "collapsed")

        wait("swap menu starts closed (is '\(swapMenuText("gym"))')") { self.swapMenuText("gym").contains("Can") }
        chooseSwap("gym", "Bad weather")
        wait("swap menu shows the swap (is '\(swapMenuText("gym"))')") { self.swapMenuText("gym").contains("Swapped: Bad weather") }
        chooseSwap("gym", "Bad weather")
        wait("swap menu closes again (is '\(swapMenuText("gym"))')") { self.swapMenuText("gym").contains("Can") }
        expectThere("tick-gym:a1")

        // the second lift of a pair starts the 90 s rest; un-ticking does not
        tap("tick-gym:a2")
        expectValue("tick-gym:a2", "done")
        expectThere("timer-pause")
        tap("timer-expand")                       // Stop lives in the timer sheet on the iPhone
        tap("timer-stop")
        expectGone("timer-stop")
        tap("tick-gym:a2")
        expectValue("tick-gym:a2", "not done")
        XCTAssertFalse(el("timer-stop").exists, "un-ticking started the rest")

        enterWeight("h1", "185")
        expectValue("weight-h1", "185 pounds")
        tap("weight-plus-h1")
        expectValue("weight-h1", "190 pounds")
        tap("weight-minus-h1")
        expectValue("weight-h1", "185 pounds")
        tap("easy-h1")
        expectValue("easy-h1", "on")
        tap("easy-h1")
        expectValue("easy-h1", "off")

        tap("timer-ten:hf")
        expectThere("timer-pause")
        tap("timer-pause")
        expectLabel("timer-pause", contains: "Resume")
        tap("timer-expand")                       // Stop lives in the timer sheet on the iPhone
        tap("timer-stop")
        expectGone("timer-stop")

        tap("safety-chip-back")                   // the chip scrolls Today to the back check
        wait("the back check is on screen after the chip tap") { self.el("back-g").isHittable }
        tap("back-g")
        expectValue("back-g", "on")
        expectLabel("safety-chip-back", contains: "green")

        tap("day-prev")
        expectLabel("screen-today", contains: "Sunday, December 20")
        tap("back-to-today")
        expectLabel("screen-today", contains: "Today, Monday, December 21")
    }

    func testSafetyPages() {
        // Back care: the red-flag card is on the page and the traffic lights carry glyph + word
        openMore("Back care", screen: "back")
        expectThere("red-flag-card")
        expectThere("traffic-light-g"); expectThere("traffic-light-y"); expectThere("traffic-light-r")

        // Why: rules are disclosure rows, collapsed by default
        openMore("Why", screen: "why")
        expectValue("why-rule-1", "collapsed")
        tap("why-rule-1")
        expectValue("why-rule-1", "expanded")
        tap("why-rule-1")
        expectValue("why-rule-1", "collapsed")

        // Videos: search narrows the list; a miss shows the empty state with a way out
        openMore("Videos + Outdoors", screen: "guide")
        tap("videos-search")
        app.typeText("zzzzqq")
        expectThere("videos-no-match")
        tap("videos-no-match-clear")
        expectGone("videos-no-match")
    }

    func testSetupSettings() {
        openMore("Setup", screen: "setup")
        tap("setup-next-monday")
        tap("setup-start-today")
        tap("setup-hike-sun")
        expectValue("setup-hike-sun", "on")
        tap("setup-hike-sat")
        expectValue("setup-hike-sat", "on")
        tap("setup-unit-kg")
        expectValue("setup-unit-kg", "on")
        tap("setup-unit-lb")
        expectValue("setup-unit-lb", "on")
        tap("setup-rest-off")
        expectValue("setup-rest-off", "on")
        tap("setup-rest-on")
        expectValue("setup-rest-on", "on")
        tap("setup-pyr-on")
        expectValue("setup-pyr-on", "on")
        tap("setup-pyr-off")
        expectValue("setup-pyr-off", "on")
        tap("setup-appearance-dark")
        expectValue("setup-appearance-dark", "on")
        tap("setup-appearance-system")
        expectValue("setup-appearance-system", "on")
        expectLabel("setup-where", contains: "Hinge stage 1")
        tap("hinge-up")
        expectLabel("setup-where", contains: "Hinge stage 2")
        tap("hinge-back")
        expectLabel("setup-where", contains: "Hinge stage 1")
        let before = label("setup-where")
        tap("run-drop")
        expectThere("run-undo")
        wait("weeks-behind line changes") { self.label("setup-where") != before }
        tap("run-undo")
        expectGone("run-undo")
        typeIn("setup-bodyweight", "82.5")
        closeKeyboard()
        tap("export-copy")
        expectLabel("data-status", contains: "Copied")
    }

    func testWeekPlanCheckIn() {
        startToday()
        tab("Week"); expectThere("screen-week")
        tap("week-day-2026-12-23")
        expectLabel("screen-today", contains: "Wednesday, December 23")
        tab("Check-in"); expectThere("screen-checkin")
        tap("rate-en-4")
        expectValue("rate-en-4", "on")
        tap("trip-0")
        expectValue("trip-0", "done")
    }

    // MARK: accessibility: every control on Today has a spoken name (4.9)

    func testTodayControlsHaveLabels() {
        startToday()
        let prefixes = ["tick-", "weight-minus-", "weight-plus-", "day-", "easy-", "more-", "timer-"]
        let pred = NSPredicate(format: prefixes.map { "identifier BEGINSWITH '\($0)'" }.joined(separator: " OR "))
        let buttons = app.buttons.matching(pred)
        wait("Today shows its tick, stepper and day buttons") { buttons.count >= 4 }
        var unlabelled: [String] = []
        for i in 0..<buttons.count {
            let b = buttons.element(boundBy: i)
            if b.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { unlabelled.append(b.identifier) }
        }
        dump("accessibility tree of Today (\(buttons.count) controls checked)")      // attached for the ci-ui branch
        XCTAssertTrue(unlabelled.isEmpty, "buttons without an accessibility label: \(unlabelled)")
        // the tick says what it ticks and whether it is done
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tick-'")).firstMatch.label.isEmpty)
    }
}
