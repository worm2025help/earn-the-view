import SwiftUI
import WatchConnectivity
import WatchKit
import EarnTheViewCore

/// Everything the watch app does apart from drawing it: its copy of the data (`WatchReplica`, saved as one file),
/// the queue of actions waiting for the phone, WatchConnectivity, the day on screen, and the timer.
///
/// Threading: this class is `@MainActor`. WatchConnectivity and WKExtendedRuntimeSession call their delegates on
/// background queues, so those methods are `nonisolated`, copy out only `Sendable` values (`SyncEnvelope`,
/// `ObjectIdentifier`) and hop to the main actor with a `Task`.
@MainActor
final class WatchModel: NSObject, ObservableObject {

    // MARK: published state

    /// Today's plan for the day on screen. nil until the phone has sent data once ("Not synced yet").
    @Published private(set) var screen: WatchToday?
    @Published private(set) var viewing: Day
    @Published private(set) var lastSync: Date?
    /// A short line about the connection, for the "Not synced yet" screen.
    @Published private(set) var connectionNote = ""
    @Published private(set) var pendingCount = 0
    /// The running (or just finished) timer.
    @Published private(set) var timer: SessionTimer?
    /// Drives the full-screen timer sheet.
    @Published var timerShown = false

    // MARK: private state

    private var today: Day
    private var replica: WatchReplica
    private let store: ReplicaStore
    private let wc: WCSession? = WCSession.isSupported() ? WCSession.default : nil
    private var sentIds = Set<String>()
    private var ticker: Timer?
    private var machine: SessionTimer?
    private struct TimerSignature: Equatable { var seconds: Int, phase: Int, running: Bool, finished: Bool }
    private var shown = TimerSignature(seconds: -1, phase: -1, running: false, finished: false)
    private var runtime: WKExtendedRuntimeSession?
    private var retryPlayed = false
    /// The finished-timer screen goes back to Now after 2 s unless the user touched it.
    private var finishedHold = false
    private var returnTask: Task<Void, Never>?
    private let clock: () -> TimeInterval = { Date().timeIntervalSince1970 }

    override init() {
        let demo = WatchDemo.isOn
        // Demo mode (screenshots): a throwaway store and a replica built from the sample data; no WatchConnectivity.
        store = ReplicaStore(directory: demo ? FileManager.default.temporaryDirectory.appendingPathComponent("etv-demo-\(UUID().uuidString)")
                                             : FileStore.defaultDirectory())
        let t = demo ? WatchDemo.date : Day.today()
        var r = demo ? WatchReplica(installTag: "demo") : store.load()
        if demo {
            r.receive(SyncEnvelope.make(from: DemoData.make(today: t), applied: AppliedLog(), today: t, sentAt: Date().timeIntervalSince1970))
        }
        replica = r
        today = t; viewing = t
        super.init()
        refresh()
        if demo {
            if WatchDemo.timer, let spec = WatchDemo.timerSpec(screen) { startTimer(spec) }
            return
        }
        wc?.delegate = self
        wc?.activate()
    }

    // MARK: day navigation

    func canMove(by n: Int) -> Bool { !replica.hasSynced || replica.isInWindow(viewing.adding(days: n)) }
    func moveDay(by n: Int) {
        guard canMove(by: n) else { return }
        viewing = viewing.adding(days: n); refresh()
    }
    func goToday() { viewing = today; refresh() }

    /// Midnight passed (or the app came to the front): follow "today" if that is what was on screen.
    func becameActive() {
        if WatchDemo.isOn { return }
        let now = Day.today()
        if now != today {
            let following = viewing == today
            today = now
            if following { viewing = now }
            refresh()
        }
        // The system keeps the newest context even while the app was not running: pick it up.
        if let wc = wc, wc.activationState == .activated { receive(SyncEnvelope(context: wc.receivedApplicationContext)) }
    }

    private func refresh() {
        screen = replica.hasSynced ? PlanEngine(data: replica.data, today: today).watchToday(for: viewing) : nil
        pendingCount = replica.pending.count
        lastSync = replica.lastSentAt.map { Date(timeIntervalSince1970: $0) }
    }

    // MARK: user actions

    /// The Today list's tick circle: ticking on goes through `markDone`, un-ticking through `toggleTick`.
    func toggle(_ item: WatchItem) {
        if item.isDone { untick(item) } else { markDone(item) }
    }

    /// Tick on. Idempotent (`.markDone`), so a double tap or a tick on both devices cannot cancel out (06, section 9).
    /// A lift with an empty weight box records last time's weight first (same rule as the phone); the second lift of a pair
    /// (A2, B2) starts the 90 s rest at once.
    func markDone(_ item: WatchItem) {
        guard !item.isDone else { return }
        let engine = PlanEngine(data: replica.data, today: today)
        let day = viewing
        let startsRest = engine.startsRest(afterTicking: item.id, on: day)
        for c in engine.carriedWeights(for: .toggleTick(key: item.id, day: day)) {
            perform(.setLiftWeight(lift: c.lift, weight: c.weight, day: c.day))
        }
        let dayDone = perform(.markDone(key: item.id, day: day))
        if dayDone { WatchHaptics.play(.dayComplete) } else { WatchHaptics.tickOn() }
        if startsRest { startTimer(TimerSpec.rest(day: day)) }
    }

    func untick(_ item: WatchItem) {
        guard item.isDone else { return }
        perform(.toggleTick(key: item.id, day: viewing))
        WatchHaptics.tickOff()
    }

    /// Save the Crown's weight for a lift. `day` is the day it was entered on, which may no longer be on screen.
    func setWeight(_ weight: Double, lift: String, day: Day) {
        perform(.setLiftWeight(lift: lift, weight: weight, day: day))
    }

    /// Apply now (so the screen answers at once), save, and queue for the phone.
    /// Returns true when this action ticked the last open item of the day.
    @discardableResult
    private func perform(_ action: UserAction) -> Bool {
        let wasComplete = screen?.isDayComplete ?? false
        let r = replica.applyLocal(action, today: today)
        save()
        send(r)
        refresh()
        watchForUnsynced(r.id)
        return !wasComplete && (screen?.isDayComplete ?? false)
    }

    /// One `.retry` haptic if an action is still waiting for the phone after 10 s, once per session (06, section 9).
    private func watchForUnsynced(_ id: String) {
        guard !retryPlayed else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 10_000_000_000)
            if !retryPlayed, replica.pending.contains(where: { $0.id == id }) {
                retryPlayed = true
                WatchHaptics.syncRetry()
            }
        }
    }

    private func save() { try? store.save(replica) }

    // MARK: WatchConnectivity

    private func send(_ r: ActionRecord) {
        guard let wc = wc, wc.activationState == .activated, !sentIds.contains(r.id) else { return }
        wc.transferUserInfo(r.userInfo())
        sentIds.insert(r.id)
    }

    /// After activation: (re)queue anything pending that WatchConnectivity isn't already holding.
    /// A repeat is harmless: the phone skips ids it has applied.
    private func flushPending() {
        guard let wc = wc, wc.activationState == .activated else { return }
        let queued = Set(wc.outstandingUserInfoTransfers.compactMap { ActionRecord(userInfo: $0.userInfo)?.id })
        sentIds.formUnion(queued)
        for r in replica.pending { send(r) }
    }

    private func receive(_ env: SyncEnvelope?) {
        guard let env = env, replica.receive(env) else { return }
        save()
        refresh()
    }

    private func activated(_ env: SyncEnvelope?, state: WCSessionActivationState) {
        connectionNote = state == .activated ? "Waiting for your iPhone." : "Can’t reach your iPhone."
        receive(env)
        flushPending()
    }

    /// "Check again" on the Not-synced screen.
    func checkAgain() {
        guard let wc = wc else { return }
        if wc.activationState != .activated { wc.activate(); return }
        receive(SyncEnvelope(context: wc.receivedApplicationContext))
        flushPending()
    }

    // MARK: timer

    func startTimer(_ spec: TimerSpec) {
        guard let t = SessionTimer(spec: spec, clock: clock) else { return }
        machine = t
        timer = t
        shown = Self.signature(t)
        timerShown = true
        finishedHold = false
        returnTask?.cancel()
        WatchHaptics.play(t.startEvents, spec: spec)
        startRuntime()
        ticker?.invalidate()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    private func tick() {
        guard var t = machine, !t.isFinished else { return }
        let ev = t.update()
        publish(t, ev)
    }
    func skipTimer() {
        guard var t = machine, !t.isFinished else { return }
        let ev = t.skip()
        publish(t, ev)
    }
    func togglePauseTimer() { guard var t = machine, !t.isFinished else { return }; t.togglePause(); publish(t, []) }
    /// The Crown: +15 s / −15 s on the running phase (ignored while paused, so a bump cannot change a held timer).
    func nudgeTimer(by seconds: Int) {
        guard var t = machine, !t.isFinished, t.isRunning else { return }
        t.addSeconds(seconds)
        publish(t, [])
    }
    /// The user touched the "Done" screen: keep it.
    func holdFinishedTimer() { finishedHold = true }

    /// Stop and clear (the sheet was dismissed, or Close was tapped). Ticks nothing.
    func stopTimer() {
        endTimerMachinery()
        machine = nil
        timer = nil
        timerShown = false
    }

    private static func signature(_ t: SessionTimer) -> TimerSignature {
        TimerSignature(seconds: t.remainingSeconds, phase: t.phaseIndex, running: t.isRunning, finished: t.isFinished)
    }

    /// `machine` always holds the newest state (it remembers which 3-2-1 beeps were already given);
    /// the published `timer` is only replaced when something visible changed, so SwiftUI redraws about once a second.
    private func publish(_ t: SessionTimer, _ events: [TimerEvent]) {
        machine = t
        WatchHaptics.play(events, spec: t.spec)
        for e in events {
            if case .finished(let key?, let day) = e { perform(.markDone(key: key, day: day ?? viewing)) }
        }
        if t.isFinished { endTimerMachinery(); returnToNowSoon() }
        let sig = Self.signature(t)
        if sig != shown { shown = sig; timer = t }
    }

    private func endTimerMachinery() {
        ticker?.invalidate(); ticker = nil
        returnTask?.cancel()      // a pending return belongs to the timer that just ended or is being cleared
        endRuntime()
    }

    private func returnToNowSoon() {
        returnTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            if let t = timer, t.isFinished, !finishedHold { stopTimer() }
        }
    }

    // MARK: extended runtime session
    // Type: physical therapy (Info.plist WKBackgroundModes = physical-therapy). These timers are guided exercise
    // (holds, lifts' warm-ups, run/walk intervals): that is what the type is for, it runs up to an hour, and the app keeps
    // running with the wrist down so the haptics still fire. "Mindfulness" is for breathing/meditation sessions and
    // would misdescribe them to the system and the user.

    private func startRuntime() {
        if let r = runtime, r.state != .invalid { return }     // includes one still starting
        let s = WKExtendedRuntimeSession()
        s.delegate = self
        s.start()                        // must be called while the app is in the foreground: it is, the user just tapped
        runtime = s
    }
    private func endRuntime() {
        if let r = runtime, r.state != .invalid { r.invalidate() }     // also one that has not started running yet
        runtime = nil
    }
}

// MARK: - WCSessionDelegate (watchOS: no inactive/deactivate callbacks)

extension WatchModel: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let env = SyncEnvelope(context: session.receivedApplicationContext)
        Task { @MainActor in self.activated(env, state: activationState) }
    }
    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        let env = SyncEnvelope(context: applicationContext)
        Task { @MainActor in self.receive(env) }
    }
}

// MARK: - WKExtendedRuntimeSessionDelegate

extension WatchModel: WKExtendedRuntimeSessionDelegate {
    nonisolated func extendedRuntimeSessionDidStart(_ extendedRuntimeSession: WKExtendedRuntimeSession) {}
    nonisolated func extendedRuntimeSessionWillExpire(_ extendedRuntimeSession: WKExtendedRuntimeSession) {}
    nonisolated func extendedRuntimeSession(_ extendedRuntimeSession: WKExtendedRuntimeSession,
                                            didInvalidateWith reason: WKExtendedRuntimeSessionInvalidationReason,
                                            error: Error?) {
        let id = ObjectIdentifier(extendedRuntimeSession)
        Task { @MainActor in if let r = self.runtime, ObjectIdentifier(r) == id { self.runtime = nil } }
    }
}

/// Launch arguments for screenshots: -ETVDemo YES -ETVDate 2026-12-21 -ETVTab <now|today|session> -ETVTimer YES
enum WatchDemo {
    static var isOn: Bool { UserDefaults.standard.bool(forKey: "ETVDemo") }
    static var date: Day { UserDefaults.standard.string(forKey: "ETVDate").flatMap(Day.init(iso:)) ?? Day(iso: "2026-12-21")! }
    static var tab: String { UserDefaults.standard.string(forKey: "ETVTab") ?? "now" }
    static var timer: Bool { UserDefaults.standard.bool(forKey: "ETVTimer") }
    /// The first timer in today's plan, else the rest timer.
    static func timerSpec(_ s: WatchToday?) -> TimerSpec? {
        for session in (s?.morning ?? []) + (s?.evening ?? []) {
            for i in session.items { if let t = i.timer { return t } }
        }
        return TimerSpec.rest(day: s?.day)
    }
}
