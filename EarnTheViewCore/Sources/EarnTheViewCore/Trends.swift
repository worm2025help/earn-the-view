import Foundation

// Read-only views over the saved data for the check-in charts, the 12-week map and the day-complete card (Iteration 3).
// Nothing here writes or changes the saved-data format, and none of it touches the web-app parity paths.

/// One logged weight of a lift, in the current unit.
public struct LiftHistoryPoint: Hashable, Sendable {
    public var day: Day
    /// Plan week of `day` (0 = before Week 1).
    public var week: Int
    /// The weight converted to the current unit, rounded to the nearest 0.5 (as the hints show it).
    public var weight: Double
    public var feltEasy: Bool
    public var allThreeHit8: Bool
    /// Position on a week axis: week 3 Monday = 3.0, week 3 Wednesday ≈ 3.29.
    public var weekPosition: Double { Double(week) + Double((day.weekday + 6) % 7) / 7 }
}

/// A value at a plan week.
public struct TrendPoint: Hashable, Sendable {
    public var week: Int
    public var value: Double
    public init(week: Int, value: Double) { self.week = week; self.value = value }
}

/// One check-in question over the plan: the raw ratings, the 3-week trailing mean (split at missed weeks) and a sentence.
public struct RatingTrend: Hashable, Sendable {
    public var key: String
    public var name: String
    /// Raw ratings by plan week, oldest first (missed weeks have no point).
    public var points: [TrendPoint]
    /// The trend line: a 3-week trailing mean at each rated week, one array per run of consecutive weeks. Empty under 3 ratings.
    public var segments: [[TrendPoint]]
    /// The newest rating.
    public var latest: TrendPoint? { points.last }
    /// Change of the trend line over (up to) the last 3 weeks, and over how many weeks.
    public var change: Double?
    public var changeWeeks: Int
    /// True when there are at least 3 ratings, so a line is drawn.
    public var hasTrend: Bool { !segments.isEmpty }
    /// "up 0.7 over 3 weeks", "down 1 over 2 weeks", "steady over 3 weeks", or "" when there is no change to report.
    public var changeText: String {
        guard let c = change, changeWeeks > 0 else { return "" }
        let r = (abs(c) * 10).rounded() / 10
        let span = "over \(changeWeeks) week\(changeWeeks == 1 ? "" : "s")"
        if r < 0.1 { return "steady \(span)" }
        return "\(c > 0 ? "up" : "down") \(jsNum(r)) \(span)"
    }
    /// Back comfort fell by 1 or more: the card adds a note pointing at Back care.
    public var backWarning: Bool { key == "bk" && (change ?? 0) <= -1 }
    /// One sentence for VoiceOver and the chart's text summary.
    public var summary: String {
        guard let l = latest else { return "\(name): no check-ins yet." }
        let now = "\(name): \(jsNum(l.value)) in week \(l.week)"
        return changeText.isEmpty ? now + "." : now + ", " + changeText + "."
    }
}

/// A lift over the plan, for the working-weight step chart.
public struct LiftTrend: Hashable, Sendable {
    public var key: String
    public var name: String
    public var unit: String
    public var points: [LiftHistoryPoint]
    public var summary: String {
        guard let f = points.first, let l = points.last else { return "\(name): nothing logged yet." }
        if points.count == 1 { return "\(name): \(jsNum(l.weight)) \(unit), logged once." }
        let d = l.weight - f.weight
        let move = d == 0 ? "the same as the first session" : "\(d > 0 ? "up" : "down") \(jsNum(abs(d))) \(unit) since week \(f.week)"
        return "\(name): \(jsNum(l.weight)) \(unit) now, \(move)."
    }
}

/// The "Done." card on Today: what was lifted, what changes next time, what is next.
public struct DayCompleteSummary: Hashable, Sendable {
    public struct Lift: Hashable, Sendable {
        public var key: String
        public var name: String
        /// "95 lb", or "" when no weight was logged.
        public var weightText: String
        /// "+5 next time" when the progression rule now says to add weight.
        public var progression: String?
    }
    public var day: Day
    public var done: Int
    public var total: Int
    /// Titles of the morning sessions, with a swap named when one was used ("Gym: Heavy Monday, swapped for Low energy").
    public var sessions: [String]
    public var lifts: [Lift]
    /// "Add 5 lb next Monday on Press." style sentence, or nil.
    public var progressionNote: String?
    public var isEasyWeek: Bool
    /// The evening session(s) still to do, e.g. "Vest walk 20 lb", or nil when there is none or it is done.
    public var eveningOpen: String?
    /// Tomorrow's morning, e.g. "The 10 + Run/walk".
    public var tomorrow: String
}

extension PlanEngine {

    // MARK: lift history

    /// Every logged weight of a lift key, oldest first, up to and including `through` (default: all of it).
    /// Logs without a usable weight are skipped; weights are converted to the current unit.
    public func liftHistory(_ key: String, through last: Day? = nil) -> [LiftHistoryPoint] {
        var out: [LiftHistoryPoint] = []
        for k in data.documents.keys where k.hasPrefix("d") {
            guard let d = Day(iso: String(k.dropFirst())) else { continue }
            if let l = last, d > l { continue }
            guard let v = data.documents[k]?["lw"]?[key], v.isTruthy, v.objectValue != nil else { continue }
            let log = LiftLog(raw: v)
            guard let w = convertedWeight(log), w.isFinite else { continue }
            out.append(LiftHistoryPoint(day: d, week: week(of: d), weight: w, feltEasy: log.feltEasy, allThreeHit8: log.allThreeHit8))
        }
        return out.sorted { $0.day < $1.day }
    }

    /// The display name of a lift key ("h2", "b1push" …), or nil for an unknown key.
    public func liftName(_ key: String) -> String? {
        if key.count == 2, key.hasPrefix("h"), let n = Int(key.dropFirst()), n >= 1, n <= Content.hingeStages.count {
            return Content.hingeStages[n - 1].name
        }
        guard key.count > 2, key.hasPrefix("b"), let b = Int(String(key.dropFirst().prefix(1))), b >= 1, b <= Content.blocks.count else { return nil }
        let L = Content.blocks[b - 1].lifts
        let name: String
        switch String(key.dropFirst(2)) {
        case "push": name = L.push
        case "pull": name = L.pull
        case "squat": name = L.squat
        case "carry": name = L.carry
        default: return nil
        }
        return name.components(separatedBy: " (")[0]
    }

    /// Lift trends for every lift with at least one logged weight up to `through`, in plan order (hinge, then each block's four lifts).
    public func liftTrends(through last: Day? = nil) -> [LiftTrend] {
        var keys = (1...3).map { "h\($0)" }
        for b in 1...Content.blocks.count { keys += ["push", "pull", "squat", "carry"].map { "b\(b)\($0)" } }
        return keys.compactMap { k in
            let h = liftHistory(k, through: last)
            guard !h.isEmpty, let n = liftName(k) else { return nil }
            return LiftTrend(key: k, name: n, unit: config.unit == "kg" ? "kg" : "lb", points: h)
        }
    }

    // MARK: rating trends

    /// The six check-in questions over plan weeks 1…(the week of `s`, at most 13).
    public func ratingTrends(through s: Day) -> [RatingTrend] {
        let last = min(week(of: s), 13)
        return Content.checkInQuestions.map { q in
            var pts: [TrendPoint] = []
            if last >= 1 {
                for w in 1...last {
                    if let v = data.checkIn(weekOf: mondayOfWeek(w)).rating(q.key), v > 0 { pts.append(TrendPoint(week: w, value: v)) }
                }
            }
            return PlanEngine.ratingTrend(key: q.key, name: q.name, points: pts)
        }
    }

    /// Builds the trend for raw points (sorted by week). Public for previews and tests.
    public static func ratingTrend(key: String, name: String, points pts: [TrendPoint]) -> RatingTrend {
        var segs: [[TrendPoint]] = []
        if pts.count >= 3 {
            var cur: [TrendPoint] = []
            for (i, p) in pts.enumerated() {
                let window = pts.filter { $0.week >= p.week - 2 && $0.week <= p.week }
                let mean = window.map(\.value).reduce(0, +) / Double(window.count)
                if i > 0, p.week - pts[i - 1].week > 1, !cur.isEmpty { segs.append(cur); cur = [] }    // a missed week breaks the line
                cur.append(TrendPoint(week: p.week, value: mean))
            }
            if !cur.isEmpty { segs.append(cur) }
        }
        var change: Double? = nil, weeks = 0
        let line = segs.flatMap { $0 }
        if let l = line.last {
            // compare with the trend point 3 weeks back, or the oldest one within the last 3 weeks
            if let ref = line.last(where: { $0.week <= l.week - 3 && $0.week >= l.week - 4 }) ?? line.first(where: { $0.week >= l.week - 3 && $0.week < l.week }) {
                change = l.value - ref.value
                weeks = l.week - ref.week
            }
        }
        return RatingTrend(key: key, name: name, points: pts, segments: segs, change: change, changeWeeks: weeks)
    }

    // MARK: 12 weeks

    /// Share of all items (morning and evening) ticked over the 7 days of plan week `w`.
    public func weekDoneFraction(week w: Int) -> Double {
        guard w >= 1 else { return 0 }
        let mon = mondayOfWeek(w)
        var done = 0, total = 0
        for i in 0..<7 {
            let d = mon.adding(days: i)
            let a = dayProgress(d), b = dayProgress(d, evening: true)
            done += a.done + b.done; total += a.total + b.total
        }
        return total > 0 ? Double(done) / Double(total) : 0
    }

    // MARK: day complete

    /// The day-complete summary, when every morning item of `s` is ticked; nil otherwise (and before Week 1).
    public func dayCompleteSummary(for s: Day) -> DayCompleteSummary? {
        let pl = plan(for: s)
        guard !pl.isPreStart else { return nil }
        let am = dayProgress(s)
        guard am.total > 0, am.done >= am.total else { return nil }
        let doc = data.dayDoc(s)
        var sessions: [String] = [], lifts: [DayCompleteSummary.Lift] = []
        var notes: [String] = []
        let next = s.adding(days: 1)
        let step = config.isKg ? "2.5 kg" : "5 lb"
        for ss in pl.morning {
            if let sw = activeSwap(for: ss, in: doc) {
                sessions.append("\(ss.title), swapped for \((Content.swapLabels[sw.key] ?? sw.option.label).lowercased())")
                if !sw.option.keepsSession { continue }
            } else {
                sessions.append(ss.title)
            }
            for it in ss.items {
                guard let k = it.lift else { continue }
                let log = doc.liftLog(k)
                let w = log.flatMap(convertedWeight)
                var prog: String? = nil
                if let up = suggestedWeight(forLift: k, on: next), w != nil {
                    prog = "+\(step) next time"
                    notes.append("\(InlineMarkup.plainText(it.name).components(separatedBy: " (")[0]): \(jsNum(up)) \(config.unit == "kg" ? "kg" : "lb")")
                }
                lifts.append(.init(key: k, name: InlineMarkup.plainText(it.name).components(separatedBy: " (")[0],
                                   weightText: w.map { "\(jsNum($0)) \(config.unit == "kg" ? "kg" : "lb")" } ?? "", progression: prog))
            }
        }
        let pm = dayProgress(s, evening: true)
        let eve = summary(for: s).evening
        return DayCompleteSummary(day: s, done: am.done, total: am.total, sessions: sessions, lifts: lifts,
                                  progressionNote: notes.isEmpty ? nil : "Add \(step) next time. " + notes.joined(separator: ", ") + ".",
                                  isEasyWeek: pl.params?.isEasy ?? false,
                                  eveningOpen: (pm.total > 0 && pm.done < pm.total && !eve.isEmpty) ? eve : nil,
                                  tomorrow: summary(for: next).morning)
    }
}
