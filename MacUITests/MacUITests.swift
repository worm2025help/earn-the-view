import XCTest

/// Drives the real Mac app (a fresh, empty store; "today" is pinned to Monday 2026-12-21) the way a person does: it clicks.
/// If a control can't be clicked, or a click changes nothing, the test fails and the log shows the accessibility tree.
final class MacUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // Monday 2026-12-21, except the Setup test, which needs a day where "Next Monday" is not today (Wednesday the 23rd)
        let date = name.contains("testSetupEverySetting") ? "2026-12-23" : "2026-12-21"
        // no window-state restoration: a relaunched app must open a fresh window, not restore the last run's
        app.launchArguments = ["-ETVFreshStore", "YES", "-ETVDate", date, "-ApplePersistenceIgnoreState", "YES", "-NSQuitAlwaysKeepsWindows", "NO"]
        app.launch()
        app.activate()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 30), "the app opened no window (app state \(app.state.rawValue): 1 = not running, 4 = foreground)\n\(app.debugDescription)")
        // the first screen is Today
        XCTAssertTrue(el("screen-today").waitForExistence(timeout: 20), "Today did not appear\n\(app.debugDescription)")
    }

    override func tearDownWithError() throws { app.terminate() }

    // MARK: helpers

    func el(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    func dump(_ why: String) {
        print("=== UI DUMP: \(why)\n\(app.debugDescription)\n=== END")
        let a = XCTAttachment(string: "\(why)\n\(app.debugDescription)")
        a.lifetime = .keepAlways
        add(a)
        let shot = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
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

    /// The widest scroll view: the detail pane (the sidebar's is narrow).
    func detailScrollView() -> XCUIElement {
        let win = app.windows.firstMatch.frame
        let all = app.scrollViews.allElementsBoundByIndex.filter { $0.frame.minX > win.minX + 150 && $0.frame.height > 300 }
        // the Now panel's scroll view sits beside it (340 pt wide): the content column is the widest
        return all.max(by: { $0.frame.width < $1.frame.width }) ?? app.scrollViews.firstMatch
    }

    /// Scrolls the detail pane until the element can be clicked.
    func reveal(_ id: String) {
        let e = el(id)
        _ = e.waitForExistence(timeout: 8)
        let win = app.windows.firstMatch.frame
        func comfortable() -> Bool {
            if id.hasPrefix("nav-") || id.hasPrefix("timer-p") || id.hasPrefix("timer-s") { return e.exists }   // sidebar and timer bar are fixed in place
            guard e.exists, e.isHittable else { return false }
            let f = e.frame
            return f.minY > win.minY + 90 && f.maxY < win.maxY - 70      // clear of the toolbar and the timer bar
        }
        // Scroll by the distance the element is away, learning how far one scroll unit moves the content.
        var ratio: CGFloat = 0
        var n = 0
        while !comfortable() && n < 20 && e.exists {
            let y0 = e.frame.midY
            var delta: CGFloat = n % 2 == 0 ? -300 : 300
            if ratio != 0 { delta = max(-4000, min(4000, (win.midY - y0) / ratio)) }
            if abs(delta) < 30 { delta = delta < 0 ? -30 : 30 }
            detailScrollView().scroll(byDeltaX: 0, deltaY: delta)
            RunLoop.current.run(until: Date().addingTimeInterval(0.15))
            let moved = e.frame.midY - y0
            if abs(moved) > 1 { ratio = moved / delta }
            n += 1
        }
    }

    func click(_ id: String) {
        reveal(id)
        let e = el(id)
        guard e.exists else { dump("no element \(id)"); XCTFail("no element \(id)"); return }
        // the timer dock slides in: give it a moment to settle before the click
        let settled = Date().addingTimeInterval(4)
        while !e.isHittable && Date() < settled { RunLoop.current.run(until: Date().addingTimeInterval(0.2)) }
        if e.isHittable {
            e.click()
        } else {
            // The runner's screen is narrower than the 1100 pt window, so a control at the right edge (the timer's
            // stop button) can have its centre just off screen. Click the part of it that is on screen.
            dump("\(id) not hittable; clicking its left part")
            e.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5)).click()
        }
        RunLoop.current.run(until: Date().addingTimeInterval(0.35))
    }

    /// A button of the alert sheet (the plain query also finds Touch Bar copies, which can't be clicked).
    func clickAlert(_ title: String) {
        let b = app.sheets.buttons[title]
        if !b.waitForExistence(timeout: 8) { dump("no alert button \(title)"); XCTFail("no alert button \(title)"); return }
        b.click()
        RunLoop.current.run(until: Date().addingTimeInterval(0.35))
    }

    func value(_ id: String) -> String { (el(id).value as? String) ?? "" }
    /// SwiftUI text shows up as `label` or as `value` depending on the element; read whichever is set.
    func label(_ id: String) -> String {
        let e = el(id)
        if !e.label.isEmpty { return e.label }
        return (e.value as? String) ?? ""
    }

    func expectValue(_ id: String, _ v: String) {
        wait("\(id) value == \(v) (is '\(value(id))')") { self.value(id) == v }
    }
    func expectLabel(_ id: String, contains s: String) {
        wait("\(id) label contains '\(s)' (is '\(label(id))')") { self.label(id).localizedCaseInsensitiveContains(s) }
    }
    func expectGone(_ id: String) {
        wait("\(id) disappears") { !self.el(id).exists }
    }
    func expectThere(_ id: String) {
        wait("\(id) exists") { self.el(id).exists }
    }

    func go(_ section: String) {
        click("nav-" + section)
        expectThere("screen-" + section)
    }

    func typeIn(_ id: String, _ text: String, replace: Bool = true) {
        click(id)
        if replace { app.typeKey("a", modifierFlags: .command) }
        app.typeText(text)
    }

    func textValue(_ id: String) -> String {
        if let s = el(id).value as? String { return s }
        for q in [app.textViews, app.textFields] {
            let m = q.matching(identifier: id).firstMatch
            if m.exists, let s = m.value as? String { return s }
        }
        return ""
    }

    /// A weight stepper's number opens a sheet: type the exact weight, then Done.
    func enterWeight(_ lift: String, _ text: String) {
        click("weight-" + lift)
        let f = el("weight-field-" + lift)
        if !f.waitForExistence(timeout: 8) { dump("weight sheet did not open"); XCTFail("weight sheet did not open"); return }
        f.click()
        app.typeKey("a", modifierFlags: .command)
        app.typeText(text)
        el("weight-done").click()
        expectGone("weight-field-" + lift)
    }

    /// Opens a session's swap menu and picks an option (a menu item on the Mac).
    func chooseSwap(_ session: String, _ option: String) {
        click("swap-menu-" + session)
        let item = app.menuItems[option]
        if !item.waitForExistence(timeout: 8) { dump("no menu item \(option)"); XCTFail("no menu item \(option)"); return }
        item.click()
        RunLoop.current.run(until: Date().addingTimeInterval(0.35))
    }

    /// On the Mac the swap menu is a pop-up button whose current text is its `title`; label/value stay empty.
    func swapMenuText(_ session: String) -> String {
        let e = el("swap-menu-" + session)
        var parts: [String] = []
        for p in [e.title, e.label, (e.value as? String) ?? ""] where !p.isEmpty && !parts.contains(p) { parts.append(p) }
        return parts.joined(separator: " ")
    }

    func startToday() {
        go("setup")
        click("setup-start-today")
        go("today")
        expectLabel("band-kicker", contains: "Week 1 of 12")
    }

    // MARK: 1. every sidebar section

    func testEverySidebarSectionOpens() {
        let sections = ["week", "plan", "checkin", "back", "why", "guide", "setup", "today"]
        for s in sections { go(s) }
        // and in the other direction, twice, to be sure the selection keeps working
        for s in sections.reversed() { go(s) }
        for s in sections { go(s) }
    }

    // MARK: 2. Today

    func testTodayEveryControl() {
        startToday()

        XCTContext.runActivity(named: "tick an item") { _ in
            expectValue("tick-ten:br", "not done")
            click("tick-ten:br")
            expectValue("tick-ten:br", "done")
            click("tick-ten:br")
            expectValue("tick-ten:br", "not done")
        }
        XCTContext.runActivity(named: "tick all") { _ in
            click("tickall-ten")
            expectValue("tick-ten:cc", "done")
            click("tickall-ten")
            expectValue("tick-ten:cc", "not done")
        }
        XCTContext.runActivity(named: "why this session") { _ in
            expectValue("why-session-gym", "collapsed")
            click("why-session-gym")
            expectValue("why-session-gym", "expanded")
            click("why-session-gym")
            expectValue("why-session-gym", "collapsed")
        }
        XCTContext.runActivity(named: "swap menu") { _ in
            wait("swap menu starts closed (is '\(swapMenuText("gym"))')") { self.swapMenuText("gym").contains("Can") }
            chooseSwap("gym", "Bad weather")
            wait("swap menu shows the swap (is '\(swapMenuText("gym"))')") { self.swapMenuText("gym").contains("Swapped: Bad weather") }
            chooseSwap("gym", "Bad weather")
            wait("swap menu closes again (is '\(swapMenuText("gym"))')") { self.swapMenuText("gym").contains("Can") }
            expectThere("tick-gym:a1")
        }
        XCTContext.runActivity(named: "second lift of a pair starts the rest") { _ in
            click("tick-gym:a2")
            expectValue("tick-gym:a2", "done")
            expectThere("timer-pause")
            click("timer-stop")
            expectGone("timer-stop")
            click("tick-gym:a2")                       // un-ticking never starts the rest
            expectValue("tick-gym:a2", "not done")
            RunLoop.current.run(until: Date().addingTimeInterval(0.6))
            XCTAssertFalse(el("timer-stop").exists, "un-ticking started the rest")
        }
        XCTContext.runActivity(named: "weight stepper, typing and Felt easy") { _ in
            enterWeight("h1", "185")
            expectValue("weight-h1", "185 pounds")
            click("weight-plus-h1")
            expectValue("weight-h1", "190 pounds")
            click("weight-minus-h1")
            expectValue("weight-h1", "185 pounds")
            click("easy-h1")
            expectValue("easy-h1", "on")
            click("easy-h1")
            expectValue("easy-h1", "off")
            go("week")
            go("today")
            expectValue("weight-h1", "185 pounds")
        }
        XCTContext.runActivity(named: "item timer") { _ in
            click("timer-ten:hf")
            expectThere("timer-pause")
            click("timer-pause")
            expectLabel("timer-pause", contains: "Resume")
            click("timer-stop")
            expectGone("timer-stop")
        }
        XCTContext.runActivity(named: "back check and hinge") { _ in
            click("back-g")
            expectValue("back-g", "on")
            click("back-y")
            expectValue("back-y", "on")
            expectValue("back-g", "off")
            click("hinge-up")
            go("setup")
            expectLabel("setup-where", contains: "Hinge stage 2")
            click("hinge-back")
            expectLabel("setup-where", contains: "Hinge stage 1")
            go("today")
        }
        XCTContext.runActivity(named: "day navigation") { _ in
            click("day-prev")
            expectLabel("screen-today", contains: "Sunday, December 20")
            expectThere("back-to-today")
            click("back-to-today")
            expectLabel("screen-today", contains: "Today, Monday, December 21")
            click("day-next")
            expectLabel("screen-today", contains: "Tuesday, December 22")
            click("day-today")
            expectLabel("screen-today", contains: "Today, Monday, December 21")
        }
        XCTContext.runActivity(named: "note") { _ in
            typeIn("note-text", "felt strong", replace: false)
            RunLoop.current.run(until: Date().addingTimeInterval(1.5))
            go("week")
            go("today")
            wait("note kept (is '\(textValue("note-text"))')") { self.textValue("note-text").contains("felt strong") }
        }
    }

    // MARK: 3. Setup: every setting

    func testSetupEverySetting() {
        go("setup")

        XCTContext.runActivity(named: "start date") { _ in
            click("setup-next-monday")
            go("today")
            expectLabel("band-kicker", contains: "Week 1 starts")
            expectThere("prestart-today")
            click("prestart-today")                // "Start today" on the Before Week 1 card
            expectLabel("band-kicker", contains: "Week 1 of 12")
            go("setup")
            click("setup-next-monday")
            click("setup-start-today")
            go("today")
            expectLabel("band-kicker", contains: "Week 1 of 12")
            go("setup")
        }
        XCTContext.runActivity(named: "hike day") { _ in
            click("setup-hike-sun")
            expectValue("setup-hike-sun", "on"); expectValue("setup-hike-sat", "off")
            click("setup-hike-sat")
            expectValue("setup-hike-sat", "on"); expectValue("setup-hike-sun", "off")
        }
        XCTContext.runActivity(named: "units") { _ in
            click("setup-unit-kg")
            expectValue("setup-unit-kg", "on"); expectValue("setup-unit-lb", "off")
            click("setup-unit-lb")
            expectValue("setup-unit-lb", "on"); expectValue("setup-unit-kg", "off")
        }
        XCTContext.runActivity(named: "rest timer") { _ in
            click("setup-rest-off")
            expectValue("setup-rest-off", "on"); expectValue("setup-rest-on", "off")
            click("setup-rest-on")
            expectValue("setup-rest-on", "on"); expectValue("setup-rest-off", "off")
        }
        XCTContext.runActivity(named: "bodyweight") { _ in
            typeIn("setup-bodyweight", "82.5")
            app.typeKey(.return, modifierFlags: [])
            go("today")
            go("setup")
            wait("bodyweight kept (is '\(textValue("setup-bodyweight"))')") { self.textValue("setup-bodyweight") == "82.5" }
        }
        XCTContext.runActivity(named: "pyramid") { _ in
            click("setup-pyr-on")
            expectValue("setup-pyr-on", "on"); expectValue("setup-pyr-off", "off")
            click("setup-pyr-off")
            expectValue("setup-pyr-off", "on"); expectValue("setup-pyr-on", "off")
        }
        XCTContext.runActivity(named: "hinge stage") { _ in
            expectLabel("setup-where", contains: "Hinge stage 1")
            click("hinge-up")
            expectLabel("setup-where", contains: "Hinge stage 2")
            click("hinge-back")
            expectLabel("setup-where", contains: "Hinge stage 1")
        }
        XCTContext.runActivity(named: "run hold, drop back, undo") { _ in
            let before = label("setup-where")
            XCTAssertFalse(el("run-undo").exists)
            click("run-repeat")
            expectThere("run-undo")
            click("run-undo")
            expectGone("run-undo")
            click("run-drop")
            expectThere("run-undo")
            wait("drop back changes the weeks-behind line (still '\(label("setup-where"))')") { self.label("setup-where") != before }
            click("run-undo")
            expectGone("run-undo")
            wait("undo restores the line") { self.label("setup-where") == before }
        }
        XCTContext.runActivity(named: "extra easy week") { _ in
            go("week")
            click("week-easy")
            go("setup")
            expectThere("easy-undo-2026-12-21")
            click("easy-undo-2026-12-21")
            expectGone("easy-undo-2026-12-21")
        }
        XCTContext.runActivity(named: "pre-start checklist") { _ in
            click("prep-0")
            expectValue("prep-0", "done")
            click("prep-0")
            expectValue("prep-0", "not done")
        }
    }

    // MARK: 4. import and export

    func testImportAndExport() {
        go("setup")
        XCTAssertFalse(el("import-go").isEnabled, "Import must be disabled while the box is empty")

        XCTContext.runActivity(named: "export, paste, import") { _ in
            click("export-copy")
            expectLabel("data-status", contains: "Copied")
            click("import-paste")
            wait("Import becomes enabled after pasting") { self.el("import-go").isEnabled }
            click("import-go")
            clickAlert("Replace")                   // the confirmation alert
            expectLabel("data-status", contains: "Imported")
        }
        XCTContext.runActivity(named: "bad data is refused") { _ in
            typeIn("import-text", "this is not json")
            click("import-go")
            clickAlert("Replace")
            expectLabel("data-status", contains: "JSON")
        }
        XCTContext.runActivity(named: "file panels open") { _ in
            click("export-file")
            wait("the save panel opens") { self.app.sheets.firstMatch.exists }
            app.typeKey(.escape, modifierFlags: [])
            wait("the save panel closes") { !self.app.sheets.firstMatch.exists }
            click("import-file")
            wait("the open panel opens") { self.app.sheets.firstMatch.exists }
            // Escape does not always reach the remote open panel; press its Cancel button, then fall back to Escape.
            let cancel = app.sheets.firstMatch.buttons["Cancel"]
            if cancel.waitForExistence(timeout: 5) { cancel.click() } else { app.typeKey(.escape, modifierFlags: []) }
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            if app.sheets.firstMatch.exists { app.typeKey(.escape, modifierFlags: []) }
            wait("the open panel closes") { !self.app.sheets.firstMatch.exists }
        }
    }

    // MARK: 5. Week, 12 weeks, Check-in, Back care, Videos

    func testWeekAndPlan() {
        startToday()
        go("week")
        let first = label("screen-week")
        click("day-next")
        wait("next week changes the title (still '\(label("screen-week"))')") { self.label("screen-week") != first || self.label("band-kicker") != "" }
        click("day-today")
        click("week-day-2026-12-23")
        expectThere("screen-today")
        expectLabel("screen-today", contains: "Wednesday, December 23")
        go("plan")
        click("hinge-up")
        go("setup")
        expectLabel("setup-where", contains: "Hinge stage 2")
        click("hinge-back")
        expectLabel("setup-where", contains: "Hinge stage 1")
    }

    func testCheckInBackCareVideos() {
        startToday()
        go("checkin")
        click("rate-en-4")
        expectValue("rate-en-4", "on")
        click("rate-en-2")
        expectValue("rate-en-2", "on"); expectValue("rate-en-4", "off")
        typeIn("bench-hang-w0", "45")
        app.typeKey(.return, modifierFlags: [])
        go("today")
        go("checkin")
        wait("benchmark kept (is '\(textValue("bench-hang-w0"))')") { self.textValue("bench-hang-w0") == "45" }
        click("trip-0")
        expectValue("trip-0", "done")
        click("trip-0")
        expectValue("trip-0", "not done")

        go("back")
        go("why")
        go("guide")
        let link = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Watch'")).firstMatch
        wait("a demo link is on the Videos page") { link.exists }
    }

    // MARK: 6. Menus, shortcuts, toolbar, Now panel, Session window

    func tickedCount() -> Int {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'tick-' AND value == 'done'")).count
    }

    func testMenusShortcutsAndToolbar() {
        startToday()
        XCTContext.runActivity(named: "View shortcuts") { _ in
            app.typeKey("2", modifierFlags: .command)
            expectThere("screen-week")
            app.typeKey("1", modifierFlags: .command)
            expectThere("screen-today")
        }
        XCTContext.runActivity(named: "Plan menu and toolbar date control") { _ in
            app.typeKey("]", modifierFlags: .command)
            expectLabel("screen-today", contains: "Tuesday, December 22")
            app.typeKey("t", modifierFlags: .command)
            expectLabel("screen-today", contains: "Today, Monday, December 21")
            click("toolbar-day-next")
            expectLabel("screen-today", contains: "Tuesday, December 22")
            click("toolbar-day-prev")
            expectLabel("screen-today", contains: "Today, Monday, December 21")
        }
        XCTContext.runActivity(named: "Session menu ticks the next item") { _ in
            let before = tickedCount()
            let item = app.menuBars.menuBarItems["Session"]
            XCTAssertTrue(item.waitForExistence(timeout: 8), "no Session menu\n\(app.debugDescription)")
            item.click()
            app.menuBars.menuItems["Tick Next Item"].click()
            wait("one more item is ticked (was \(before), is \(tickedCount()))") { self.tickedCount() == before + 1 }
        }
    }

    func testNowPanelAndSessionWindow() {
        startToday()
        expectThere("now-panel")
        let before = tickedCount()
        app.typeKey(.return, modifierFlags: .command)
        wait("the panel's item was ticked") { self.tickedCount() == before + 1 }
        app.typeKey("s", modifierFlags: [.command, .option])
        expectThere("session-window")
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
