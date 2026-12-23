import Foundation

// Everything the screens show that is more than a lookup: dates, headers, the Today screen's derived text,
// the Week / 12-weeks / Check-in tables and timer specs. It lives here (Foundation only) so `swift test` covers it
// and the SwiftUI views only lay it out.

// MARK: - Dates (en-CA style, like `toLocaleDateString('en-CA', …)`)

extension Day {
    static let weekdayNames = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    static let monthNames = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    /// "Saturday, March 14" (`LONGD`).
    public var longText: String { "\(Day.weekdayNames[weekday]), \(Day.monthNames[month - 1]) \(day)" }
    /// "Sat, Mar 14" (`SHORTD`).
    public var shortText: String { "\(Day.weekdayNames[weekday].prefix(3)), \(Day.monthNames[month - 1].prefix(3)) \(day)" }
    /// "March 14".
    public var monthDayText: String { "\(Day.monthNames[month - 1]) \(day)" }
    /// "Mar 14".
    public var shortMonthDayText: String { "\(Day.monthNames[month - 1].prefix(3)) \(day)" }
}

// MARK: - Shared small types

/// The coloured top band of a screen.
public struct ScreenHeader: Hashable, Sendable {
    public var kicker: String
    public var title: String
    /// Inline HTML (`<b>`).
    public var lineHTML: String
    public init(kicker: String, title: String, lineHTML: String) { self.kicker = kicker; self.title = title; self.lineHTML = lineHTML }
}

/// A prompt card/note above the sessions on Today.
public struct TodayScreen: Hashable, Sendable {
    public var header: ScreenHeader
    public var day: Day
    public var isToday: Bool
    public var isPreStart: Bool
    public var done: Int
    public var total: Int
    public var fraction: Double
    /// "3 of 7 morning items done · evening: Vest walk".
    public var progressLine: String
    /// "You’re looking at …, not today."
    public var notTodayNote: String?
    public var notices: TodayNotices
    public var shinPromptDay: Day
    public var showSundayCheckIn: Bool
    public var sundayCheckInDone: Bool
    public var noteLabel: String
    public var eveningFreeLine: String?
    public var cycleCompleteText: String
}

/// Fixed wording of the Today prompts (from the web app).
public enum TodayText {
    public static let shinTitle = "Shin check"
    public static let shinLead = "You ran yesterday. How are your shins this morning?"
    public static let shinHint = "0–2/10: move up next week. Above 2/10: repeat the level. 48 h+ or building during a run: drop back now."
    public static let missedHTML = "<b>You missed yesterday.</b> Nothing resets. The comeback is the workout: do today’s card."
    public static func retestHTML(includingTrip: Bool) -> String {
        "<b>Retest week.</b> Do the benchmarks fresh this week (Check-in tab)\(includingTrip ? ", and the Trip-ready check" : "")."
    }
    public static let cycleCompleteTitle = "Twelve weeks, done."
    public static let eveningHeading = "Evening, together"
    public static let sundayTitle = "Sunday check-in"
    public static let sundayLead = "Six ratings, 1 to 5. The app turns low scores into next week’s changes."
    public static let preStartTitle = "Before Week 1"
    public static let backCheckTitle = "Back check after the session"
    public static let backCheckHint = "Green 0–2/10 · Yellow 3–5/10 · Red above 5/10 or worse next morning. Come back tomorrow and change it if your back is worse."
    public static let shinBoxTitle = "Shins, the next morning"
    public static let shinBoxHint = "Log it tomorrow: Today will ask."
    public static let swapDoneTitle = "Swap done"
    public static let swapDoneCue = "Log it in Hevy or on your watch like any other session."
    public static let hikeDayLabel = "Hike day this weekend:"
    public static let restTimerTitle = "Rest timer 90 s"
    public static let backToToday = "Back to today"
    public static let tickAll = "Tick all"
    public static let swapLabel = "Swap:"
    public static let whySession = "Why this session"
    public static let whySwap = "Why this swap"
    public static let why = "Why"
    public static let sundayButton = "Open the check-in"
    public static let startTimer = "Start"
    public static let weightLabel = "Weight"
    public static func sundaySub(done: Bool) -> String { "2 minutes · \(done ? "done" : "not done yet")" }
    public static func prepSub(done: Int, total: Int) -> String { "\(done) of \(total) done" }
    public static let saturday = "Saturday"
    public static let sunday = "Sunday"
    public static let previousDay = "Previous day"
    public static let nextDay = "Next day"
    public static let todayButton = "Today"
    public static let previousWeek = "Previous week"
    public static let nextWeek = "Next week"
    public static let thisWeekButton = "This week"
}

extension PlanEngine {

    // MARK: Today

    public func todayScreen(for s: Day) -> TodayScreen {
        let pl = plan(for: s)
        let c = config
        let isT = s == today
        let prog = dayProgress(s)
        let kick: String
        if pl.isPreStart {
            let n = c.start.daysSinceEpoch - s.daysSinceEpoch
            kick = "Week 1 starts \(c.start.longText) · \(n) day\(n > 1 ? "s" : "") away"
        } else if let p = pl.params {
            kick = pl.week > 12 ? "Week \(pl.week) · 12-week cycle complete"
                : "Week \(pl.week) of 12 · Block \(p.block): \(Content.blocks[p.block - 1].name)\(p.isEasy ? " · easy week" : "")"
        } else { kick = "" }
        let eve: String
        if !pl.evening.isEmpty { eve = " · evening: " + pl.evening.map { $0.title.components(separatedBy: " with")[0] }.joined(separator: ", ") }
        else { eve = pl.isPreStart ? "" : " · evening free" }
        let header = ScreenHeader(kicker: kick, title: (isT ? "Today, " : "") + s.longText, lineHTML: headline(for: s))
        let sun = s.weekday == 0 && !pl.isPreStart
        let hasHike = pl.morning.contains { $0.id == "hike" }
        let cwText = "From here: the same five slots with new variations (for example safety-bar squats, weighted dips or Pendlay rows), runs 3 times a week if your shins have been quiet, never on back-to-back days, every run within about 10% of your longest in the previous month, and the vest at \(weightRange(30, 35)). Today keeps showing Week 13 targets until you pick a new start date in Setup."
        return TodayScreen(
            header: header, day: s, isToday: isT, isPreStart: pl.isPreStart,
            done: prog.done, total: prog.total, fraction: prog.total > 0 ? Double(prog.done) / Double(prog.total) : 0,
            progressLine: "\(prog.done) of \(prog.total) morning items done" + eve,
            notTodayNote: isT ? nil : "You’re looking at \(s.longText), not today.",
            notices: notices(for: s), shinPromptDay: s.adding(days: -1),
            showSundayCheckIn: sun, sundayCheckInDone: data.documents["c" + s.monday.iso] != nil,
            noteLabel: hasHike ? "Hike log: one line (where, how it felt)" : "One line about today",
            eveningFreeLine: (pl.evening.isEmpty && !pl.isPreStart) ? "Evening: free. Rest is part of the plan." : nil,
            cycleCompleteText: cwText)
    }

    /// "Sub · 25 min · 2/5 done" under a card's title.
    public func cardSubtitle(for session: Session, in doc: DayDoc) -> String {
        let p = progress(of: session, in: doc)
        return "\(session.sub) · \(session.mins) · \(p.done)/\(p.total) done"
    }

    /// Setup's "Hinge stage 1. Runs 0 week(s) behind the calendar."
    public func whereYouAreLine(viewing s: Day) -> String {
        "Hinge stage \(config.hingeStage). Runs \(runBack(max(week(of: s), 1))) week(s) behind the calendar."
    }
    /// Extra easy weeks you switched on, oldest first, as (Monday, "Mar 8").
    public var extraEasyWeeks: [(monday: Day, label: String)] {
        config.easyWeeks.sorted(by: jsLess).compactMap { iso in Day(iso: iso).map { ($0, $0.shortMonthDayText) } }
    }

    /// Checklist progress "n of 6 done" for the Before Week 1 card.
    public var prepDoneCount: Int { Content.prepItems.indices.filter { data.prepDone($0) }.count }
    public var tripDoneCount: Int { Content.tripMarkers.indices.filter { data.tripDone($0) }.count }

    // MARK: timers

    /// The button label for an item's timer: "Start" for phase timers, "45 s" / "1:00" for holds. nil = no timer.
    public func timerButtonTitle(for item: PlanItem) -> String? {
        if item.phases != nil { return "Start" }
        if let t = item.timerSeconds { return t < 60 ? "\(t) s" : SessionTimer.format(t) }
        return nil
    }

    /// `TM[k]` for an item.
    public func timerSpec(for item: PlanItem, in session: Session, day: Day) -> TimerSpec? {
        let key = session.id + ":" + item.id
        if let ph = item.phases, !ph.isEmpty { return TimerSpec(label: item.name, phases: ph, autoTickKey: key, day: day) }
        if let t = item.timerSeconds {
            return TimerSpec(label: item.name, phases: [Phase(name: item.name, seconds: t, kind: "hold")], autoTickKey: nil, day: day)
        }
        return nil
    }

    /// The interval timer of an active "replace the card" swap, if the swap has intervals.
    public func swapTimerSpec(for session: Session, in doc: DayDoc, day: Day) -> TimerSpec? {
        guard let x = activeSwap(for: session, in: doc), !x.option.keepsSession, let iv = x.option.intervals, iv.count == 3 else { return nil }
        return TimerSpec(label: "\(Content.swapLabels[x.key] ?? x.option.label): intervals",
                         phases: PlanEngine.intervalPhases(iv), autoTickKey: session.id + ":swap", day: day)
    }

    /// Names for a demo id (`gname`) and its video, if any.
    public static func demoName(_ id: String) -> String { Content.videos.first { $0.id == id }?.shortName ?? id }
    public static func demoVideo(_ id: String) -> VideoRef? { Content.videos.first { $0.id == id } }
    public static func exerciseMedia(_ id: String) -> ExerciseMedia? { Content.exerciseMedia.first { $0.id == id } }

    // MARK: Week

    public struct WeekRow: Hashable, Sendable {
        public var day: Day
        public var label: String
        public var isToday: Bool
        public var morning: String
        public var evening: String?
        public var doneText: String
    }
    public struct MiniCard: Hashable, Sendable {
        public var title: String
        public var body: String
        public var hintHTML: String
        public var bodyHTML: String? = nil
    }
    public struct WeekScreen: Hashable, Sendable {
        public var header: ScreenHeader
        public var monday: Day
        public var rows: [WeekRow]
        public var cards: [MiniCard]
        public var hasWeekCards: Bool
        public var isForcedEasy: Bool
        public var easyButtonTitle: String
        public var easyHint: String
    }

    public func weekScreen(containing s: Day) -> WeekScreen {
        let mon = s.monday, w = week(of: mon.adding(days: 6))
        var kick = "Before Week 1", title = "Week of \(mon.monthDayText)"
        var ln = "Prep week: the 10 every morning, the Before Week 1 list, and the Week 0 benchmarks."
        var cards: [MiniCard] = []
        if w > 0 {
            let p = params(week: w), B = Content.blocks[p.block - 1], R = runPrescription(week: w)
            kick = "Week \(w)\(w <= 12 ? " of 12" : "") · Block \(p.block): \(B.name) · \(B.theme)"
            title = p.isEasy ? "Easy week" : "Week \(w)"
            ln = p.isEasy ? "Lifts 1 × 5 with no finisher, shorter intervals. Walks and hikes stay the same. <b>Planned, lighter, complete.</b>" : B.funThing
            cards = [
                MiniCard(title: "Gym",
                         body: (p.isEasy ? "Mon 2 × 5" : "Mon heavy: 3 × 6–8, deadlift 2 × 5") + " · Wed 5-3-2 · Fri 2 × 5",
                         hintHTML: "Block \(p.block) lifts: hinge, \(B.lifts.push), \(B.lifts.pull.components(separatedBy: " (")[0]), \(B.lifts.squat), \(B.lifts.carry).",
                         bodyHTML: p.isEasy ? "<b>This week: 1 × 5, no finisher</b>" : nil),
                MiniCard(title: "Thursday",
                         body: "\(p.thursday.reps) × \(jsNum(Double(p.thursday.hardSeconds) / 60)) min hard on the \(p.thursday.machine)",
                         hintHTML: p.thursday.note.isEmpty ? "The only hard cardio day." : p.thursday.note),
                MiniCard(title: "Run/walk", body: R.text, hintHTML: "Tuesday + the non-hike weekend day. Run table week \(R.tableRow)."),
                MiniCard(title: "Evenings + hike", body: "Vest \(weight(Double(p.vestLb))) Mon + Wed · yoga Tue + Fri", hintHTML: "Hike: \(p.hikeText)")
            ]
        }
        let forced = config.easyWeeks.contains(mon.iso)
        let rows = (0..<7).map { i -> WeekRow in
            let d = mon.adding(days: i), sm = summary(for: d), am = dayProgress(d), pm = dayProgress(d, evening: true)
            return WeekRow(day: d, label: d.shortText, isToday: d == today, morning: sm.morning,
                           evening: sm.evening.isEmpty ? nil : sm.evening,
                           doneText: "\(am.done)/\(am.total)" + (pm.total > 0 ? " · eve \(pm.done)/\(pm.total)" : ""))
        }
        return WeekScreen(header: ScreenHeader(kicker: kick, title: title, lineHTML: ln), monday: mon, rows: rows, cards: cards,
                          hasWeekCards: w > 0, isForcedEasy: forced,
                          easyButtonTitle: forced ? "Undo: make this a normal week" : "Make this an easy week",
                          easyHint: "Use this when two check-ins in a row show low energy. Easy weeks change lifts and Thursday; walks, runs and hikes stay as planned.")
    }

    // MARK: 12 weeks

    public struct MapCell: Hashable, Sendable { public var week: Int, block: Int, isEasy: Bool, isCurrent: Bool }
    public struct LongestRunBar: Hashable, Sendable { public var week: Int, minutes: Double, label: String, fraction: Double, isCurrent: Bool }
    public struct PlanTableRow: Hashable, Sendable {
        public var week: Int, weekText: String, lifts: String, thursday: String, run: String, vest: String, isCurrent: Bool
    }
    public struct BlockCard: Hashable, Sendable {
        public var number: Int, title: String, subtitle: String, hinge: String, isCurrent: Bool
        public var lifts: [(text: String, demos: [String])]
        public var thursday: (text: String, demos: [String])
        public var fun: String
        public static func == (a: BlockCard, b: BlockCard) -> Bool { a.number == b.number && a.title == b.title && a.isCurrent == b.isCurrent }
        public func hash(into h: inout Hasher) { h.combine(number) }
    }
    public struct PlanScreen {
        public var header: ScreenHeader
        public var map: [MapCell]
        public var bars: [LongestRunBar]
        public var rows: [PlanTableRow]
        public var blocks: [BlockCard]
        public var hinge: HingeStatus
        public var currentHingeRow: Int
    }

    func fm(_ x: Double) -> String { fraction(x) }

    public func planScreen(viewing s: Day) -> PlanScreen {
        let cw = week(of: s), hs = config.hingeStage
        let kick = cw > 0 ? (cw <= 12 ? "You’re in week \(cw)" : "Cycle complete") : "Week 1 starts \(config.start.longText)"
        let header = ScreenHeader(kicker: kick, title: "Your 12 weeks",
                                  lineHTML: "Three blocks of four. New lifts and a new interval machine each block. Weeks 4, 8 and 12 are easy weeks.")
        let map = (1...12).map { w -> MapCell in let p = params(week: w); return MapCell(week: w, block: p.block, isEasy: p.isEasy, isCurrent: w == cw) }
        let bars = (1...12).map { w -> LongestRunBar in
            let v = Content.longestRunMinutes[w - 1]
            return LongestRunBar(week: w, minutes: v, label: (w == 12 ? "25–27" : fm(v)) + " min", fraction: v / 30, isCurrent: w == cw)
        }
        let rows = (1...12).map { w -> PlanTableRow in
            let p = params(week: w), R = Content.runTable[w - 1]
            let run: String
            if R.reps > 0 { run = "\(R.reps) × (\(fm(R.minutes))/1)" }
            else if let hi = R.maxMinutes { run = "\(jsNum(R.minutes))–\(jsNum(hi)) min" }
            else { run = "\(jsNum(R.minutes)) min" }
            return PlanTableRow(week: w, weekText: "\(w)" + (p.isEasy ? " easy" : "") + ((w == 8 || w == 12) ? " · retest" : ""),
                                lifts: "B\(p.block)" + (p.isEasy ? " 1 × 5" : ""),
                                thursday: "\(p.thursday.reps) × \(jsNum(Double(p.thursday.hardSeconds) / 60)) min", run: run,
                                vest: weight(Double(p.vestLb)), isCurrent: w == cw)
        }
        let tb = ["", "Trap bar, high handles", "Trap bar, low handles", "Trap bar, low handles, heavier"]
        let blocks = Content.blocks.map { B -> BlockCard in
            let L = B.lifts
            return BlockCard(number: B.number, title: "Block \(B.number) · \(B.name)", subtitle: "\(B.theme) · Thursday on the \(B.machine)",
                             hinge: tb[B.number], isCurrent: cw > 0 && params(week: max(cw, 1)).block == B.number,
                             lifts: [(tb[B.number], ["tbdl"]), (L.push, L.pushDemos), (L.pull, L.pullDemos), (L.squat, L.squatDemos),
                                     ("\(L.carry), \(L.carryDose)", L.carryDemos), ("Finisher: \(L.finisher)", L.finisherDemos)],
                             thursday: ("Thursday: \(B.machine)", B.machineDemos), fun: B.funThing)
        }
        return PlanScreen(header: header, map: map, bars: bars, rows: rows, blocks: blocks, hinge: hingeStatus(at: s),
                          currentHingeRow: hs)
    }

    // MARK: Check-in

    public struct TrendRow: Hashable, Sendable { public var key: String, name: String, values: [Int?] }
    public struct CheckInScreen {
        public var header: ScreenHeader
        public var monday: Day
        public var ratings: [(question: CheckInQuestion, value: Int?)]
        public var suggestions: [CheckInSuggestion]
        public var trendWeeks: [String]
        public var trend: [TrendRow]
        public var symmetryNotes: [String]
    }
    public func checkInScreen(viewing s: Day) -> CheckInScreen {
        let mon = s.monday, w = week(of: mon.adding(days: 6))
        let doc = data.checkIn(weekOf: mon)
        let header = ScreenHeader(kicker: "Week of \(mon.monthDayText)\(w > 0 ? " · week \(w)" : "")", title: "Sunday check-in",
                                  lineHTML: "Rate each from 1 (poor) to 5 (great). Two minutes. <b>Watch the trend over 3–4 weeks, not single weeks.</b>")
        let mondays = (0..<8).map { mon.adding(days: ($0 - 7) * 7) }
        let labels = mondays.map { m -> String in let n = week(of: m.adding(days: 6)); return n > 0 ? "W\(n)" : "–" }
        let trend = Content.checkInQuestions.map { q in
            TrendRow(key: q.key, name: q.name, values: mondays.map { m in
                let v = data.checkIn(weekOf: m).rating(q.key); return (v != nil && v! > 0) ? safeInt(v!) : nil })
        }
        return CheckInScreen(header: header, monday: mon,
                             ratings: Content.checkInQuestions.map { q in (q, doc.rating(q.key).map { safeInt($0) }) },
                             suggestions: checkInSuggestions(forWeekOf: mon), trendWeeks: labels, trend: trend,
                             symmetryNotes: benchmarkSymmetryNotes())
    }

    /// The text of a benchmark cell as the web app would show it ("" when empty).
    public func benchmarkText(column: String, key: String) -> String {
        guard let v = data.benchmarks[column]?[key] else { return "" }
        switch v {
        case .string(let s): return s
        case .number(let d): return jsNum(d)
        default: return ""
        }
    }

    // MARK: static pages

    public static var whyHeader: ScreenHeader {
        ScreenHeader(kicker: "The reasons behind every card", title: "Why",
                     lineHTML: "<b>Simple, not easy.</b> Twelve rules. Learn them well enough to argue with yourself at 6 a.m.")
    }
    public static var setupHeader: ScreenHeader {
        ScreenHeader(kicker: "Make the plan fit your life", title: "Setup", lineHTML: "Change anything here and every card updates.")
    }
}

extension BenchmarkDef {
    /// Choices for a select-type benchmark (first is "" = not set); empty for number types.
    public var options: [String] {
        switch type {
        case "sel": return ["", "Not yet", "Fingertips", "Knuckles", "Palms"]
        case "yn": return ["", "Yes", "Not yet"]
        default: return []
        }
    }
    public var unitSuffix: String { type == "s" ? " (s)" : type == "reps" ? " (reps)" : "" }
}
