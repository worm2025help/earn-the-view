import XCTest

/// Throwaway probe: the back button's label and size, a tap on it, and the edge swipe, for each variant.
final class iOSUITests: XCTestCase {
    func testBackVariants() {
        let app = XCUIApplication()
        let screen = app.descendants(matching: .any).matching(identifier: "screen-back").firstMatch
        func popped() -> Bool {
            let end = Date().addingTimeInterval(8)
            while Date() < end {
                if !screen.exists { return true }
                RunLoop.current.run(until: Date().addingTimeInterval(0.3))
            }
            return false
        }
        for v in ["a", "b", "c", "d", "e", "f"] {
            for way in ["tap", "swipe"] {
                app.launchArguments = ["-ETVDemo", "YES", "-ETVDate", "2026-12-21", "-ETVTab", "back", "-ETVBack", v]
                app.launch()
                guard screen.waitForExistence(timeout: 40) else { print("PROBE \(v) \(way): no screen"); continue }
                RunLoop.current.run(until: Date().addingTimeInterval(2))
                let buttons = app.navigationBars.buttons
                let button = buttons.firstMatch
                if way == "tap" {
                    let all = buttons.allElementsBoundByIndex.map { "label='\($0.label)' frame=\($0.frame)" }
                    print("PROBE \(v) buttons: \(all.joined(separator: "; "))")
                    if button.exists { button.tap() }
                } else {
                    let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.5))
                    let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5))
                    from.press(forDuration: 0.05, thenDragTo: to)
                }
                print("PROBE \(v) \(way): popped=\(popped())")
                app.terminate()
            }
        }
    }
}
