import Foundation

/// Counts shown as "a/b done".
public struct Progress: Hashable, Sendable, Codable {
    public var done: Int
    public var total: Int
}

/// A swap chosen for a session on a day (`swapOf`).
public struct ActiveSwap: Hashable, Sendable {
    public var key: String
    public var option: SwapOption
}

/// One-line summary of a day for the week table (`short`).
public struct DaySummary: Hashable, Sendable, Codable {
    public var morning: String
    public var evening: String
}

/// Today-screen notices (the prompts the web app shows above the cards).
public struct TodayNotices: Hashable, Sendable, Codable {
    /// "You ran yesterday. How are your shins?" (yesterday had a run tick and no shin rating)
    public var shinCheckForYesterday: Bool
    /// "You missed yesterday. Nothing resets." (only when viewing the real today)
    public var missedYesterday: Bool
    /// Weeks 8 and 12, Monday: "Retest week."
    public var retestWeek: Bool
    public var retestIncludesTripCheck: Bool
    /// After week 12: "Twelve weeks, done."
    public var cycleComplete: Bool
}

/// Hinge-stage control state (`hingeCtl`).
public struct HingeStatus: Hashable, Sendable, Codable {
    public var stage: Int
    public var calendarStage: Int
    /// Hint line (inline HTML with `<b>`).
    public var text: String
    public var lastTwoBackChecksGreen: Bool
    public var canGoBack: Bool
    public var canMoveUp: Bool
    public var moveUpRecommended: Bool
}

/// Run-table control state (`runCtl`).
public struct RunStatus: Hashable, Sendable, Codable {
    public var weeksBehind: Int
    public var text: String
    public var canUndo: Bool
}

/// The weight box + hint for a lift (`liftRow`).
public struct LiftHint: Hashable, Sendable, Codable {
    public var unit: String
    /// Placeholder: the weight last time (in the current unit), if any.
    public var lastWeight: Double?
    /// Hint line (inline HTML with `<b>`), if there is any history.
    public var text: String?
    /// "All 3 sets hit 8" on heavy Monday press/pull/squat rows, else "Felt easy".
    public var chipLabel: String
    public var isHeavyRow: Bool
    /// Text for the weight box on this day.
    public var currentWeightText: String
    public var feltEasyOn: Bool
}

extension PlanEngine {

    // MARK: swaps and counts

    /// `swapOf`: the swap picked for this session on this day, if it names a real option.
    public func activeSwap(for session: Session, in doc: DayDoc) -> ActiveSwap? {
        guard let k = doc.swap(for: session.id), let o = session.swapOptions?.first(where: { $0.key == k }) else { return nil }
        return ActiveSwap(key: k, option: o)
    }

    /// `sessCount`.
    public func progress(of session: Session, in doc: DayDoc) -> Progress {
        if let x = activeSwap(for: session, in: doc), !x.option.keepsSession {
            return Progress(done: doc.isTicked(session.id + ":swap") ? 1 : 0, total: 1)
        }
        return Progress(done: session.items.filter { doc.isTicked(session.id + ":" + $0.id) }.count, total: session.items.count)
    }

    /// `dayCount`: items done / total across the morning or evening sessions.
    public func dayProgress(_ s: Day, evening: Bool = false) -> Progress {
        let doc = data.dayDoc(s), pl = plan(for: s)
        var a = 0, b = 0
        for ss in (evening ? pl.evening : pl.morning) { let p = progress(of: ss, in: doc); a += p.done; b += p.total }
        return Progress(done: a, total: b)
    }

    /// `short`.
    public func summary(for s: Day) -> DaySummary {
        let pl = plan(for: s)
        let am = pl.morning.map { x -> String in
            switch x.id {
            case "gym":
                if x.title == "Gym: Heavy Monday" { return "Gym heavy" }
                let a = x.sub.components(separatedBy: " · ")[0].components(separatedBy: ",")[0].components(separatedBy: ":")[0]
                return "Gym \(a)"
            case "run": return "Run/walk"
            case "thu": return "Intervals"
            case "hike": return "Hike"
            default: return "The 10"
            }
        }.joined(separator: " + ")
        let pm = pl.evening.map { x in x.id == "vest" ? "Vest walk \(weight(Double(params(week: pl.week).vestLb)))" : "Yoga" }.joined()
        return DaySummary(morning: am, evening: pm)
    }

    /// `lineFor`: the headline under the date on the Today screen (inline HTML with `<b>`).
    public func headline(for s: Day) -> String {
        let pl = plan(for: s)
        if pl.isPreStart { return "The 10 starts now. <b>Not next week.</b>" }
        let id = pl.morning[pl.morning.count - 1].id
        let base: String
        switch id {
        case "gym": base = (pl.params.map { !$0.isEasy } ?? false) && s.weekday == 1 ? "Heavy Monday. Hard sets, clean reps. <b>Stop 1–2 short, never at failure.</b>" : "Five lifts. Crisp reps. <b>Leave reps in the bank.</b>"
        case "run": base = "Talk-test pace. <b>Your shins set the schedule, not your ego.</b>"
        case "thu": base = "The one hard cardio day. <b>Earn it, then go home.</b>"
        case "hike": base = "<b>This is what everything else is for.</b>"
        default: base = ""
        }
        return ((pl.params?.isEasy ?? false) ? "Easy week: planned, lighter and complete. <b>Not skipped.</b> " : "") + base
    }

    /// The notices the Today screen shows for `s`. `viewingToday` is whether `s` is the real current day.
    public func notices(for s: Day) -> TodayNotices {
        let pl = plan(for: s)
        let y = s.adding(days: -1)
        let Y = data.dayDoc(y)
        let ranYesterday = (Y.raw["t"]?.objectValue ?? [:]).contains { $0.key.hasPrefix("run:") && $0.value.isTruthy }
        let shin = Y.raw["t"] != nil && Y.raw["t"]!.isTruthy && ranYesterday && !(Y.raw["sh"]?.isTruthy ?? false)
        let isToday = s == today
        let a = dayProgress(s).done
        let missed = isToday && !pl.isPreStart && week(of: y) > 0 && !plan(for: y).morning.isEmpty && dayProgress(y).done == 0 && a == 0
        let X = pl.params?.effectiveWeek ?? 0
        let retest = !pl.isPreStart && pl.week <= 12 && (X == 8 || X == 12) && s.weekday == 1
        return TodayNotices(shinCheckForYesterday: shin, missedYesterday: missed, retestWeek: retest,
                            retestIncludesTripCheck: retest && X == 12, cycleComplete: pl.week > 12)
    }

    // MARK: back / hinge / run controls

    /// `lastBk`: the last two back lights logged on or before `s`, newest first.
    func lastBackLights(upTo s: Day) -> [String] {
        let keys = data.documents.keys.filter { k in
            k.hasPrefix("d") && jsLessOrEqual(String(k.dropFirst()), s.iso) && (data.documents[k]?["bk"]?.isTruthy ?? false)
        }.sorted(by: jsLess).reversed()
        return keys.prefix(2).compactMap { data.documents[$0]?["bk"]?.stringValue }
    }

    /// `hingeCtl`.
    public func hingeStatus(at s: Day) -> HingeStatus {
        let w = week(of: s)
        let sched = w == 0 ? 1 : w <= 4 ? 1 : w <= 8 ? 2 : 3
        let hs = config.hingeStage
        let lb = lastBackLights(upTo: s)
        let green = lb.count == 2 && lb.allSatisfy { $0 == "g" }
        var t = "Hinge stage <b>\(hs)</b> · on the calendar: Stage \(sched)\(w > 12 ? " (Stage 4 RDLs optional)" : ""). "
        if hs < sched {
            t += green ? "Your last two hinge sessions were green: you’re cleared to move up." : "Move up only after two sessions in a row at 0–2/10 with a normal back the next morning."
        }
        return HingeStatus(stage: hs, calendarStage: sched, text: t, lastTwoBackChecksGreen: green, canGoBack: !(hs <= 1),
                           canMoveUp: !(hs >= (w > 12 ? 4 : 3)), moveUpRecommended: hs < sched && green)
    }

    /// `runCtl`.
    public func runStatus(at s: Day) -> RunStatus {
        let rb = runBack(week(of: s))
        let t = rb != 0 ? "Your runs are \(rb) week\(rb > 1 ? "s" : "") behind the calendar. That’s the plan working, not failing." : "Your runs are on the calendar."
        return RunStatus(weeksBehind: rb, text: t, canUndo: !config.runAdjustments.isEmpty)
    }

    // MARK: weight log history and hints

    func isHeavyRow(_ key: String, on s: Day) -> Bool {
        let w = week(of: s)
        guard s.weekday == 1, w > 0, !params(week: w).isEasy else { return false }
        let u = Array(key.utf8)
        guard u.count >= 3, u[0] == 98, u[1] >= 48, u[1] <= 57 else { return false }
        let rest = String(key.dropFirst(2))
        return rest == "push" || rest == "pull" || rest == "squat"
    }

    /// `conv`: a logged weight in the current unit, rounded to the nearest 0.5.
    func convertedWeight(_ x: LiftLog) -> Double? {
        guard x.hasWeight, let wv = x.weight else { return nil }
        var w = wv.jsNumber
        let from = (x.unit?.isEmpty ?? true) ? "lb" : x.unit!
        if from != config.unit { w = config.unit == "kg" ? w * 0.4536 : w / 0.4536 }
        return jsRound(w * 2) / 2
    }

    /// `lastLifts`: the last two logs for a lift key before day `s`, newest first.
    public func lastLifts(_ key: String, before s: Day) -> [LiftLog] {
        var out: [LiftLog] = []
        let keys = data.documents.keys.filter { $0.hasPrefix("d") && jsLess(String($0.dropFirst()), s.iso) }.sorted(by: jsLess).reversed()
        for k in keys {
            if let x = data.documents[k]?["lw"]?[key], x.isTruthy, x.objectValue != nil {
                let l = LiftLog(raw: x)
                if l.hasWeight { out.append(l); if out.count == 2 { break } }
            }
        }
        return out
    }

    /// `liftRow`: weight box state and progression hint for a lift key, viewing day `s`.
    public func liftHint(_ key: String, on s: Day) -> LiftHint {
        let u = config.unit
        let cur = data.dayDoc(s).raw["lw"]?[key]
        let L = lastLifts(key, before: s)
        let l0 = L.first.flatMap(convertedWeight)
        let hv = isHeavyRow(key, on: s)
        var h = ""
        if let a = L.first {
            h = "Last time: \(l0.map(jsNum) ?? "null") \(u)\(a.feltEasy ? (a.allThreeHit8 ? ", all 3 sets hit 8" : ", felt easy") : "")."
        }
        let bump = jsNum((l0 ?? .nan) + (u == "kg" ? 2.5 : 5))
        if let a = L.first, a.allThreeHit8, a.feltEasy {
            h += " <b>All three sets hit 8 last Monday: add \(progressionStep) → \(bump) \(u).</b>"
        } else if L.count == 2, L[0].feltEasy, L[1].feltEasy {
            h += " <b>Two easy sessions in a row: add \(progressionStep) → \(bump) \(u).</b>"
        } else if L.first != nil {
            h += " Same weight until two sessions in a row feel easy."
        }
        var wText = ""
        if let w = cur?["w"], !w.isNull {
            switch w { case .string(let t): wText = t; case .number(let d): wText = jsNum(d); case .bool(let b): wText = b ? "true" : "false"; default: wText = "" }
        }
        return LiftHint(unit: u, lastWeight: l0, text: h.isEmpty ? nil : h, chipLabel: hv ? "All 3 sets hit 8" : "Felt easy", isHeavyRow: hv,
                        currentWeightText: wText, feltEasyOn: cur?["e"]?.isTruthy ?? false)
    }
}
