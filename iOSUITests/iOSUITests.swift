import XCTest

/// Throwaway check of the back button: label, size, tap, edge swipe, scrolling and a live appearance switch.
final class iOSUITests: XCTestCase {
    func testBack() throws {
        let dir = "/tmp/probe-shots"
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let app = XCUIApplication()
        func pause(_ s: TimeInterval) { RunLoop.current.run(until: Date().addingTimeInterval(s)) }
        func shot(_ name: String) {
            try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
        }
        func el(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
        func gone(_ e: XCUIElement) -> Bool {
            for _ in 0..<20 where e.exists { pause(0.5) }
            return !e.exists
        }
        func open(_ title: String, _ screen: String) {
            let row = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", title)).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 30), "no row \(title)")
            row.tap()
            XCTAssertTrue(el(screen).waitForExistence(timeout: 20), "no \(screen)")
            pause(3)
        }
        XCUIDevice.shared.appearance = .light
        app.launchArguments = ["-ETVDemo", "YES", "-ETVDate", "2026-12-21", "-ETVTab", "more"]
        app.launch()

        open("Back care", "screen-back")
        let buttons = app.navigationBars.buttons
        let all = buttons.allElementsBoundByIndex.map { "label='\($0.label)' id='\($0.identifier)' frame=\($0.frame) hittable=\($0.isHittable)" }
        print("PROBE buttons: \(all.joined(separator: "; "))")
        shot("1-light")
        app.swipeUp()
        pause(2)
        shot("2-scrolled")
        XCUIDevice.shared.appearance = .dark
        pause(5)
        shot("3-switched-dark")
        XCUIDevice.shared.appearance = .light
        pause(5)
        shot("4-switched-light")

        buttons.firstMatch.tap()
        print("PROBE tap popped=\(gone(el("screen-back")))")
        pause(2)
        shot("5-more-after-tap")

        open("Back care", "screen-back")
        shot("6-pushed-again")
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.5))
        let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5))
        from.press(forDuration: 0.05, thenDragTo: to)
        print("PROBE swipe popped=\(gone(el("screen-back")))")
        pause(2)

        XCUIDevice.shared.appearance = .dark
        pause(3)
        open("Back care", "screen-back")
        shot("7-pushed-in-dark")
        XCUIDevice.shared.appearance = .light
        app.terminate()
    }
}
