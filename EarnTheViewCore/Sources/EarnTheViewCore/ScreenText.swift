import Foundation

/// The sidebar / tab sections, in the web app's order.
public enum NavSection: String, CaseIterable, Identifiable, Hashable, Sendable {
    case today, week, plan, checkin, back, why, guide, setup
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .today: return "Today"
        case .week: return "Week"
        case .plan: return "12 weeks"
        case .checkin: return "Check-in"
        case .back: return Content.backCare.title
        case .why: return "Why"
        case .guide: return Content.guide.title
        case .setup: return "Setup"
        }
    }
    /// An SF Symbol name for the sidebar.
    public var symbol: String {
        switch self {
        case .today: return "sun.max"
        case .week: return "calendar"
        case .plan: return "map"
        case .checkin: return "checklist"
        case .back: return "cross.case"
        case .why: return "questionmark.circle"
        case .guide: return "play.rectangle"
        case .setup: return "gearshape"
        }
    }
    /// The web app's in-page links (`#back`, `#guide`, `#checkin`, `#setup`).
    public init?(href: String) { self.init(rawValue: href.hasPrefix("#") ? String(href.dropFirst()) : href) }
}

extension Day {
    /// Midday local time on this day (safe from DST edges), for date pickers.
    public func date(calendar: Calendar = .current) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? Date(timeIntervalSince1970: Double(daysSinceEpoch) * 86400)
    }
    public init(date: Date, calendar: Calendar = .current) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year ?? 1970, month: c.month ?? 1, day: c.day ?? 1)
    }
}

/// Headings, labels and hint lines of the screens, copied from the web app so views never retype them.
public enum ScreenText {
    // Week
    public static let weekColumns = ["Day", "Morning", "Evening", "Done"]
    public static let freeEvening = "Free"
    // 12 weeks
    public static let mapTitle = "The map"
    public static let mapHint = "Light, mid and dark green: Blocks 1, 2 and 3. Striped: easy weeks. Outlined: this week."
    public static let longestTitle = "Longest run, week by week"
    public static let longestHint = "From 3-minute bouts to 25–27 minutes continuous, then 30. No single run more than about 10% longer than your longest in the previous 30 days."
    public static let tableTitle = "Week by week"
    public static let tableColumns = ["Week", "Lifts", "Thursday", "Run/walk", "Vest"]
    public static let hingeColumns = ["Stage", "When", "What", "Move on when"]
    public static let hingeBack = "Back a stage"
    public static let hingeUp = "Move up a stage"
    public static let runRepeat = "Repeat this level next week"
    public static let runDrop = "Drop back a week now"
    public static let runUndo = "Undo last change"
    // Check-in
    public static let ratingsTitle = "This week"
    public static let changesTitle = "What changes next week"
    public static let changesNothing = "Nothing. Keep following the card."
    public static let tripwires = "Tripwires any day: resting heart rate 5+ bpm above normal two mornings in a row, or under 6 hours’ sleep, means that day’s hard session becomes an easy one."
    public static let trendTitle = "Trend, last 8 weeks"
    public static let trendHint = "One bad week is noise. Two or three in a row is a signal."
    public static let benchmarksTitle = "Benchmarks"
    public static let benchmarksLead = "Week 0, then Weeks 8 and 12, done fresh. Compare only with yourself."
    public static let benchmarkColumns = ["Test", "Week 0", "Week 8", "Week 12"]
    public static let tripTitle = "Trip-ready markers"
    public static let tripHint = "A multi-day hiking trip averages about 17 km and 1,000 m of climbing a day. The difficulty is stringing days together with a pack. These test exactly that, smaller."
    // Before Week 1 card
    public static let prepWeek0 = "Week 0 benchmarks"
    public static let prepChangeStart = "Change the start date"
    public static let startToday = "Start today"
    // Why
    public static let excuseTitle = "The excuse audit"
    public static let excuseLead = "Decided now, so you don’t argue with yourself at 6 a.m."
    public static let bottomLineTitle = "The bottom line, chapter by chapter"
    // Videos
    public static let demosTitle = "Every exercise, demonstrated"
    public static let demosLead = "Each button opens a short demonstration video in YouTube, outside this page. The same buttons sit under every exercise on your daily cards."
    public static let demosCredit = "Photos: from the free-exercise-db project's image set; copyright belongs to their original owners. Tags on each animation say whether it is a photo or an illustration drawn for this plan."
    public static let demosFollowAlong = "Your daily yoga and follow-along routines are listed below. Videos belong to their creators; this page only links to them."
    public static let followAlongTitle = "Follow-along videos, in order"
    // Setup
    public static let setupPlanTitle = "Your plan"
    public static let setupStartLabel = "Week 1 starts (any day; weeks run Mon–Sun)"
    public static let setupNextMonday = "Next Monday"
    public static let setupHikeLabel = "Default hike day"
    public static let setupHikeHint = "You can switch it for any single weekend from the hike card."
    public static let setupUnits = "Units"
    public static let setupBodyweightHint = "Used for vest percentages and the Stage 3 hinge target."
    public static let setupPyramid = "The 10: hold pyramid"
    public static let setupPyramidHint = "Progress by adding reps, not seconds."
    public static let setupWhereTitle = "Where you are"
    public static let setupEasyWeeks = "Extra easy weeks:"
    public static let setupEasyWeekOf = "week of"
    public static let setupUndo = "Undo"
    public static let pyramidLabels = ["5, 3, 1", "6, 4, 2"]
    public static let unitLabels = ["lb", "kg"]
    // Data (native app)
    public static let dataTitle = "Your data"
    public static let importTitle = "Import data from the web app"
    public static let importHowTo = "In the web app, open it in Safari, choose Develop › Show Web Inspector (turn on the Develop menu in Safari Settings › Advanced first), open the Console and run: copy(localStorage['etv-v1']). Then paste it below, or save it to a text file and choose the file. Importing replaces everything in this app."
    public static let importAccountNote = "If you used the web app inside a hosted page, your data lives in your account on that service, not in the browser; that page has no export button. The page also keeps a copy in the browser when it is allowed to, so the console command may work; if it prints undefined or an empty value, the data is only in your account on that service, and the page needs an export button added before it can be moved."
    public static let exportTitle = "Export data"
    public static let exportHint = "The same JSON the web app uses, so it can be loaded back into either one."
}
