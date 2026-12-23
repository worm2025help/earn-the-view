import Foundation

/// A compact, plain-text projection of one day's plan for the watch's small screen.
/// Built with `PlanEngine.watchToday(for:)`; has no markup, so the watch views need no HTML handling.
public struct WatchToday: Hashable, Sendable {
    public var day: Day
    public var isToday: Bool
    public var isPreStart: Bool
    /// "Today" or "Mon, Jan 4".
    public var title: String
    /// "Heavy Monday. Hard sets, clean reps. Stop 1–2 short, never at failure."
    public var headline: String
    /// "Week 3 of 12 · Block 1: Foundations" (or "Week 1 starts … · 3 days away").
    public var weekLine: String
    public var morning: [WatchSession]
    public var evening: [WatchSession]
    public var eveningFreeLine: String?
    /// Morning items done / total (what the web app's progress bar counts).
    public var done: Int
    public var total: Int
    /// The next day's morning, e.g. "The 10 + Run/walk" (computed on the watch; not part of the synced payload).
    public var tomorrow: String
}

public struct WatchSession: Hashable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var sub: String
    public var mins: String
    public var items: [WatchItem]
    public var done: Int
    public var total: Int
    /// For a swap that only adds a note ("Bad weather: …") and keeps the card.
    public var swapNote: String?
    /// 90 s rest timer between pairs, when the session has one.
    public var restTimer: TimerSpec?
    public var isComplete: Bool { total > 0 && done >= total }
}

public struct WatchItem: Hashable, Sendable, Identifiable {
    /// The tick key: `<sessionId>:<itemId>` (or `<sessionId>:swap`). Send `.toggleTick(key:day:)` with it.
    public var id: String
    /// Superset label such as "A1".
    public var label: String?
    public var name: String
    public var dose: String
    /// One short sentence (cut at the first full stop, at most 90 characters).
    public var cue: String?
    public var isDone: Bool
    /// A countdown for this item, if it has one. Phase timers carry `autoTickKey` (= `id`) so the watch sends `.markDone` when they finish.
    public var timer: TimerSpec?
    /// A demo id for a still frame later (`PlanEngine.exerciseMedia`); the watch does not show media yet.
    public var demoId: String?
    /// The lift key when this item is a lift (the Crown changes its weight), else nil.
    public var lift: String? = nil
    /// The weight typed for this day ("" when none), in `unit`.
    public var weightText: String = ""
    /// "lb" or "kg".
    public var unit: String = "lb"
    /// Last session's weight in `unit`, if there is history.
    public var lastWeight: Double? = nil
    /// The weight the progression rule suggests (last weight plus one step), only when the hint says to add weight.
    public var suggestedWeight: Double? = nil

    /// The weight typed today as a number, if it is one.
    public var weight: Double? { Double(weightText.trimmingCharacters(in: .whitespaces)) }
    /// One Crown detent: 5 lb or 2.5 kg.
    public var weightStep: Double { unit == "kg" ? 2.5 : 5 }
    /// Where the Crown starts: today's weight, else last time's, else 0.
    public var startingWeight: Double { weight ?? lastWeight ?? 0 }
    /// "95" or "42.5" (no trailing ".0").
    public static func format(weight w: Double) -> String { jsNum(w) }
}

extension WatchToday {
    /// All sessions of the day, morning first.
    public var sessions: [WatchSession] { morning + evening }

    /// What the Now page shows: the first unticked item of the first incomplete session (morning, then evening).
    public var nextUp: (session: WatchSession, item: WatchItem)? {
        for s in sessions {
            if let i = s.items.first(where: { !$0.isDone }) { return (s, i) }
        }
        return nil
    }

    /// Every item of every session is ticked (and there was something to tick).
    public var isDayComplete: Bool { sessions.contains { !$0.items.isEmpty } && nextUp == nil }
}

extension PlanEngine {
    /// The watch's view of `day`.
    public func watchToday(for day: Day) -> WatchToday {
        let pl = plan(for: day)
        let doc = data.dayDoc(day)
        let screen = todayScreen(for: day)
        func make(_ s: Session) -> WatchSession {
            let swap = activeSwap(for: s, in: doc)
            let p = progress(of: s, in: doc)
            let rest = s.hasRestTimer ? TimerSpec.rest(day: day) : nil
            if let sw = swap, !sw.option.keepsSession {
                let key = s.id + ":swap"
                let label = Content.swapLabels[sw.key] ?? sw.option.label
                let item = WatchItem(id: key, label: nil, name: TodayText.swapDoneTitle,
                                     dose: label + ": " + InlineMarkup.plainText(sw.option.text),
                                     cue: nil, isDone: doc.isTicked(key),
                                     timer: swapTimerSpec(for: s, in: doc, day: day), demoId: sw.option.demos?.first)
                return WatchSession(id: s.id, title: s.title, sub: s.sub, mins: s.mins, items: [item],
                                    done: p.done, total: p.total, swapNote: nil, restTimer: nil)
            }
            let items = s.items.map { i -> WatchItem in
                let key = s.id + ":" + i.id
                var w = WatchItem(id: key, label: i.label, name: InlineMarkup.plainText(i.name),
                                  dose: InlineMarkup.plainText(i.dose),
                                  cue: i.cue.map { PlanEngine.shortCue(InlineMarkup.plainText($0)) }.flatMap { $0.isEmpty ? nil : $0 },
                                  isDone: doc.isTicked(key),
                                  timer: timerSpec(for: i, in: s, day: day), demoId: i.demos?.first)
                if let lift = i.lift {
                    let h = liftHint(lift, on: day)
                    w.lift = lift; w.weightText = h.currentWeightText; w.unit = h.unit
                    w.lastWeight = h.lastWeight; w.suggestedWeight = suggestedWeight(forLift: lift, on: day)
                }
                return w
            }
            let note = swap.map { (Content.swapLabels[$0.key] ?? $0.option.label) + ": " + InlineMarkup.plainText($0.option.text) }
            return WatchSession(id: s.id, title: s.title, sub: s.sub, mins: s.mins, items: items,
                                done: p.done, total: p.total, swapNote: note, restTimer: rest)
        }
        return WatchToday(
            day: day, isToday: day == today, isPreStart: pl.isPreStart,
            title: day == today ? "Today" : day.shortText,
            headline: InlineMarkup.plainText(headline(for: day)),
            weekLine: screen.header.kicker,
            morning: pl.morning.map(make), evening: pl.evening.map(make),
            eveningFreeLine: screen.eveningFreeLine,
            done: screen.done, total: screen.total,
            tomorrow: summary(for: day.adding(days: 1)).morning)
    }

    /// First sentence of a cue, at most 90 characters (cut at a word, with "…").
    public static func shortCue(_ text: String, limit: Int = 90) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let r = s.range(of: ". ") { s = String(s[s.startIndex..<r.lowerBound]) + "." }
        guard s.count > limit else { return s }
        let cut = String(s.prefix(limit))
        let base = cut.lastIndex(of: " ").map { String(cut[cut.startIndex..<$0]) } ?? cut
        return base.trimmingCharacters(in: CharacterSet(charactersIn: " ,;:.")) + "…"
    }
}

/// What the watch should feel for a timer event. The watch maps these onto `WKHapticType`
/// (`.start`, `.stop`, `.notification`, `.click`); the phone uses the beeps instead.
public enum HapticCue: String, Hashable, Sendable {
    /// Start of a timer, or the start of a hard/run phase (988 Hz and 660 Hz beeps).
    case start
    /// Moving to an easy/walk/rest/hold phase (523 Hz).
    case stop
    /// The whole timer finished (1175 Hz x3).
    case notification
    /// The 3-2-1 countdown (440 Hz).
    case click
    /// A hard or run phase begins mid-timer (rising pattern on the wrist).
    case hardPhase
    /// The 90 s rest between pairs ended: the "go" cue.
    case restDone
    /// The last item of the day was ticked.
    case dayComplete

    public init?(event: TimerEvent) {
        guard case .beep(let hz, _, _) = event else { return nil }
        switch hz {
        case 440: self = .click
        case 523: self = .stop
        case 1175: self = .notification
        default: self = .start        // 988 (hard/run) and 660 (start of any timer)
        }
    }

    /// The finer map the Watch uses: like `init(event:)`, but a hard/run phase that begins mid-timer is `.hardPhase`
    /// and the end of the 90 s rest is `.restDone` (the end of any other timer stays `.notification`).
    public static func cues(for events: [TimerEvent], spec: TimerSpec) -> [HapticCue] {
        events.compactMap { e -> HapticCue? in
            guard case .beep(let hz, let duration, _) = e, let base = HapticCue(event: e) else { return nil }
            if hz == 988 && duration == 0.22 { return .hardPhase }      // advance() into a hard/run phase
            if base == .notification && spec.isRest { return .restDone }
            return base
        }
    }
}
