import Foundation

/// What a timer should run: a label and its phases (a single hold is one phase of kind "hold").
public struct TimerSpec: Hashable, Sendable {
    public var label: String
    public var phases: [Phase]
    /// Tick key (`<sessionId>:<itemId>` or `<sessionId>:swap`) to mark done when the timer finishes by itself.
    public var autoTickKey: String?
    /// The day the timer was started on (the tick lands there even if you navigate away).
    public var day: Day?

    public init(label: String, phases: [Phase], autoTickKey: String? = nil, day: Day? = nil) {
        self.label = label; self.phases = phases; self.autoTickKey = autoTickKey; self.day = day
    }

    /// A single countdown hold (the web app's `it.t`).
    public static func hold(label: String, seconds: Int, day: Day? = nil) -> TimerSpec {
        TimerSpec(label: label, phases: [Phase(name: label, seconds: seconds, kind: "hold")], day: day)
    }
    /// A hold done on each side: "Left side", rest-free switch, "Right side".
    public static func perSide(label: String, seconds: Int, day: Day? = nil) -> TimerSpec {
        TimerSpec(label: label, phases: [Phase(name: "Left side", seconds: seconds, kind: "hold"),
                                         Phase(name: "Right side", seconds: seconds, kind: "hold")], day: day)
    }
    /// The 90 s rest between pairs (`TM.rest`).
    public static func rest(day: Day? = nil) -> TimerSpec {
        TimerSpec(label: "Rest between pairs", phases: [Phase(name: "Rest", seconds: 90, kind: "easy")], day: day)
    }
    /// True for the 90 s rest between pairs (whatever day it was started on).
    public var isRest: Bool { self == TimerSpec.rest(day: day) }
}

/// When a phase of a running timer ends, counted from now. Used to schedule one local notification per phase end.
public struct PhaseEnd: Hashable, Sendable {
    public var phaseIndex: Int
    public var secondsFromNow: Double
    /// True for the end of the whole timer.
    public var isLast: Bool
    /// The phase that starts when this one ends (nil for the last one).
    public var next: Phase?
}

/// Something the app should do: play a tone, or tick the item off.
public enum TimerEvent: Hashable, Sendable {
    /// `count` tones of `frequency` Hz, each `duration` seconds long.
    case beep(frequency: Double, duration: Double, count: Int)
    /// The last phase ended. `autoTickKey`/`day` say what to tick (if anything).
    case finished(autoTickKey: String?, day: Day?)
}

/// A pure state machine for the web app's timer (`tStart`/`tNext`/`tDraw` and the Pause/Skip/Stop buttons).
/// It holds no real clock: every call that needs the time reads the injected `clock`, so tests can drive it.
/// Call `update()` regularly (the JS calls `tDraw` every 250 ms) to advance phases and get countdown beeps.
public struct SessionTimer {
    public let spec: TimerSpec
    public private(set) var phaseIndex: Int = 0
    public private(set) var isRunning: Bool = true
    /// True once the last phase has ended or `stop()` was called.
    public private(set) var isFinished: Bool = false
    private var endTime: TimeInterval
    private var secondsLeftWhenPaused: TimeInterval = 0
    private var lastCountdown: Int = 99
    private let clock: () -> TimeInterval
    /// Length of the current phase in seconds, including time added with `addSeconds(_:)`.
    public private(set) var phaseLength: Int

    /// Starts immediately. `startEvents` holds the start beep (988 Hz twice for hard/run, else 660 Hz twice).
    public init?(spec: TimerSpec, clock: @escaping () -> TimeInterval) {
        guard let first = spec.phases.first else { return nil }
        self.spec = spec
        self.clock = clock
        self.endTime = clock() + Double(first.seconds)
        self.phaseLength = first.seconds
        self.startEvents = [SessionTimer.startBeep(for: first)]
    }
    /// Events produced by starting.
    public private(set) var startEvents: [TimerEvent]

    // MARK: display

    public var phase: Phase { spec.phases[min(phaseIndex, spec.phases.count - 1)] }
    /// "Rest between pairs · Rest".
    public var title: String { "\(spec.label) · \(phase.name)" }
    /// "Next: Walk 1 of 6, 1:00" or "Last one".
    public var nextLabel: String {
        guard phaseIndex + 1 < spec.phases.count else { return "Last one" }
        let n = spec.phases[phaseIndex + 1]
        return "Next: \(n.name), \(SessionTimer.format(n.seconds))"
    }
    public var pauseButtonTitle: String { isRunning ? "Pause" : "Resume" }
    /// Whole seconds shown (rounded up, never negative).
    public var remainingSeconds: Int { max(0, Int(ceil(remaining))) }
    /// "m:ss".
    public var remainingText: String { SessionTimer.format(remainingSeconds) }
    /// Phase kind: run, walk, hard, easy, hold (drives the bar's colour).
    public var kind: String { phase.kind }

    private var remaining: TimeInterval { isRunning ? endTime - clock() : secondsLeftWhenPaused }

    /// Share of the current phase that has run, 0...1 (counts added time).
    public var phaseFraction: Double {
        min(1, max(0, 1 - Double(remainingSeconds) / Double(max(1, phaseLength))))
    }

    /// Where each phase from the current one on ends, counted from now. Empty while paused or finished
    /// (a paused timer has no end time; reschedule after resuming).
    public var upcomingPhaseEnds: [PhaseEnd] {
        guard isRunning, !isFinished else { return [] }
        var t = remaining
        var out: [PhaseEnd] = []
        for i in phaseIndex..<spec.phases.count {
            if i > phaseIndex { t += Double(spec.phases[i].seconds) }
            let last = i == spec.phases.count - 1
            out.append(PhaseEnd(phaseIndex: i, secondsFromNow: max(0, t), isLast: last, next: last ? nil : spec.phases[i + 1]))
        }
        return out
    }

    /// `secs()`: m:ss.
    public static func format(_ seconds: Int) -> String {
        let s = max(0, seconds)
        return "\(s / 60):" + (s % 60 < 10 ? "0" : "") + "\(s % 60)"
    }

    // MARK: controls

    public mutating func pause() {
        guard isRunning, !isFinished else { return }
        secondsLeftWhenPaused = endTime - clock()
        isRunning = false
    }
    public mutating func resume() {
        guard !isRunning, !isFinished else { return }
        endTime = clock() + secondsLeftWhenPaused
        isRunning = true
    }
    public mutating func togglePause() { isRunning ? pause() : resume() }

    /// Skip to the next phase (or finish).
    public mutating func skip() -> [TimerEvent] {
        guard !isFinished else { return [] }
        var ev = advance()
        ev += countdown()
        return ev
    }

    /// Add (or with a negative number, remove) time on the current phase: the "+15 s" button and the Watch's Crown.
    /// Works running or paused. Never takes the phase below 1 s left, so removing time cannot skip a phase;
    /// the 3-2-1 countdown plays again if the phase gets back above 3 s.
    public mutating func addSeconds(_ seconds: Int) {
        guard !isFinished, seconds != 0 else { return }
        let current = remaining
        let target = max(1, current + Double(seconds))
        let delta = target - current
        if isRunning { endTime += delta } else { secondsLeftWhenPaused = target }
        phaseLength = max(1, phaseLength + Int(delta.rounded()))
        if Int(ceil(target)) > 3 { lastCountdown = 99 }
    }

    /// Stop without ticking anything.
    public mutating func stop() { isFinished = true; isRunning = false }

    /// Advance with the clock: move to the next phase when time is up, and give the 3-2-1 beeps.
    public mutating func update() -> [TimerEvent] {
        guard !isFinished else { return [] }
        var ev: [TimerEvent] = []
        if isRunning && endTime - clock() <= 0 {
            ev += advance()
            if isFinished { return ev }
        }
        ev += countdown()
        return ev
    }

    // MARK: internals

    private mutating func advance() -> [TimerEvent] {
        phaseIndex += 1
        if phaseIndex >= spec.phases.count {
            phaseIndex = spec.phases.count - 1
            isFinished = true; isRunning = false
            return [.beep(frequency: 1175, duration: 0.2, count: 3),
                    .finished(autoTickKey: spec.autoTickKey, day: spec.day)]
        }
        let p = spec.phases[phaseIndex]
        endTime = clock() + Double(p.seconds)
        phaseLength = p.seconds
        isRunning = true
        lastCountdown = 99
        let hard = SessionTimer.isHard(p)
        return [.beep(frequency: hard ? 988 : 523, duration: 0.22, count: hard ? 2 : 1)]
    }

    private mutating func countdown() -> [TimerEvent] {
        guard isRunning, !isFinished else { return [] }
        let s = Int(ceil(endTime - clock()))
        if s <= 3 && s >= 1 && s < lastCountdown {
            lastCountdown = s
            return [.beep(frequency: 440, duration: 0.08, count: 1)]
        }
        return []
    }

    private static func isHard(_ p: Phase) -> Bool { p.kind == "hard" || p.kind == "run" }
    private static func startBeep(for p: Phase) -> TimerEvent {
        .beep(frequency: isHard(p) ? 988 : 660, duration: 0.18, count: 2)
    }
}
