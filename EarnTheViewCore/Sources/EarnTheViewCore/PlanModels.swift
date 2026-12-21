import Foundation

/// A timer phase (e.g. "Run 2 of 4", 330 s, kind "run"). Kinds: run, walk, hard, easy, hold.
public struct Phase: Hashable, Sendable, Codable {
    public var name: String
    public var seconds: Int
    public var kind: String
}

/// A numbered warm-up/cool-down step with demo ids.
public struct Step: Hashable, Sendable, Codable {
    public var text: String
    public var demos: [String]
}

/// One checklist line in a session. Text fields may contain the web app's inline HTML (`<b>…</b>`).
public struct PlanItem: Hashable, Sendable, Codable {
    public var id: String
    /// Superset label such as "A1".
    public var label: String?
    public var name: String
    public var dose: String
    public var cue: String?
    public var why: String?
    /// Single hold/countdown timer, seconds.
    public var timerSeconds: Int?
    /// True for the Big 3 holds that progress by adding reps.
    public var hold: Bool
    /// Demo (GIF/video) ids.
    public var demos: [String]?
    /// Weight-log key such as "b1push" or "h1" (the item has a weight box).
    public var lift: String?
    /// Auto-advancing interval timer.
    public var phases: [Phase]?
    public var steps: [Step]?
    /// External link (yoga video).
    public var link: String?
}

/// A session card (morning or evening).
public struct Session: Hashable, Sendable, Codable {
    public var id: String
    public var title: String
    public var sub: String
    public var mins: String
    public var line: String?
    public var why: String?
    public var foot: String?
    /// Show a "Tick all" button.
    public var tickAll: Bool
    /// Swap group id ("gym", "run", "runw", "thu", "vest", "yoga", "yogaf", "hike").
    public var swapGroup: String?
    public var swapOptions: [SwapOption]?
    public var swapWhy: String?
    public var hasRestTimer: Bool
    public var hasBackCheck: Bool
    public var hasShinCheck: Bool
    public var hasHikePicker: Bool
    public var items: [PlanItem]
}

/// Thursday interval parameters for a week.
public struct ThursdayPlan: Hashable, Sendable, Codable {
    public var reps: Int
    public var hardSeconds: Int
    public var restSeconds: Int
    public var machine: String
    public var note: String
}

/// Per-week parameters (`P(w)`).
public struct WeekParams: Hashable, Sendable, Codable {
    public var week: Int
    /// min(week, 13): the plan holds Week 13 targets afterwards.
    public var effectiveWeek: Int
    public var block: Int
    public var isEasy: Bool
    public var isScheduledEasy: Bool
    public var isForcedEasy: Bool
    public var thursday: ThursdayPlan
    public var vestLb: Int
    public var vestDuration: String
    public var vestNote: String
    public var hikeText: String
}

/// What to do on a date (`plan(s)`).
public struct DayPlan: Hashable, Sendable, Codable {
    /// 0 before Week 1.
    public var week: Int
    public var isPreStart: Bool
    public var params: WeekParams?
    public var morning: [Session]
    public var evening: [Session]
}

/// Run table result for a week (`runFor`).
public struct RunPrescription: Hashable, Sendable, Codable {
    public var tableRow: Int
    public var text: String
    public var total: String
    public var phases: [Phase]
    public var isContinuous: Bool
}
