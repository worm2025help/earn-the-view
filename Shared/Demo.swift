import Foundation
import EarnTheViewCore

/// Screenshot / preview mode, switched on by launch arguments (they appear in `UserDefaults` too):
///   -ETVDemo YES  -ETVDate 2026-12-21  -ETVTab <today|week|plan|checkin|more|back|why|guide|setup>  -ETVTimer YES  -ETVScrollTo gym
/// Demo mode uses in-memory sample data and never reads or writes the user's real store.
enum DemoMode {
    private static var d: UserDefaults { .standard }
    static var isOn: Bool { d.bool(forKey: "ETVDemo") }
    static var date: Day { d.string(forKey: "ETVDate").flatMap(Day.init(iso:)) ?? Day(iso: "2026-12-21")! }
    /// `-ETVStart 2026-10-05`: the plan started that day and has weeks of check-ins and lift logs (for the charts).
    static var start: Day? { d.string(forKey: "ETVStart").flatMap(Day.init(iso:)) }
    static var tab: String { d.string(forKey: "ETVTab") ?? "today" }
    /// `-ETVDayDone YES`: every morning item of today is ticked (the day-complete card).
    static var dayDone: Bool { d.bool(forKey: "ETVDayDone") }
    static var timer: Bool { d.bool(forKey: "ETVTimer") }
    /// `-ETVSheet gif` opens the enlarged-GIF sheet on a sample demo.
    static var sheet: String? { d.string(forKey: "ETVSheet") }
    /// `-ETVWindowSize 1280x860` (Mac): the window's size, placed at the top-left of the screen so a screenshot can crop to it.
    static var windowSize: (w: Double, h: Double)? {
        guard let t = d.string(forKey: "ETVWindowSize") else { return nil }
        let p = t.lowercased().split(separator: "x").compactMap { Double($0) }
        return p.count == 2 ? (p[0], p[1]) : nil
    }
    /// `-ETVFreshStore YES`: the real store code path on an empty temporary folder (never the user's file) - for the UI tests.
    /// With `-ETVDate yyyy-mm-dd` the app also treats that day as today, so the tests don't depend on the weekday they run on.
    static var freshStore: Bool { d.bool(forKey: "ETVFreshStore") }
    static var fixedToday: Day? { freshStore ? d.string(forKey: "ETVDate").flatMap(Day.init(iso:)) : nil }
    static var scrollTo: String? { d.string(forKey: "ETVScrollTo") }
    static var section: NavSection? {
        switch tab {
        case "more": return .today      // the iPhone shows the More list itself
        default: return NavSection(rawValue: tab)
        }
    }
}
