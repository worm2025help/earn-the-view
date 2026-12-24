import SwiftUI
import EarnTheViewCore

/// What the timer bar shows. Equatable so the bar only redraws when something visible changes.
struct TimerDisplay: Equatable {
    var title: String
    var time: String
    var next: String
    var pauseTitle: String
    var kind: String
    var phase: String
    var fraction: Double
    /// Whole seconds left in the phase.
    var seconds: Int = 0
    var running: Bool = true
    /// The timer ended by itself: the dock shows `title` ("Rest done. Go.") for 3 s, then leaves.
    var finished: Bool = false
    var isRest: Bool = false
    var phases: [Phase] = []
    var phaseIndex: Int = 0
}

/// Separate from `AppModel` so the 4×-a-second timer ticks redraw only the bar, not every screen.
@MainActor
final class TimerBarModel: ObservableObject {
    @Published var display: TimerDisplay?
}

/// Owns the app's state (an `AppCore`) and publishes changes to the views.
/// All the logic is in `AppCore` (tested on Linux); this class only publishes, ticks and plays sounds.
@MainActor
final class AppModel: ObservableObject {
    private(set) var core: AppCore
    let timerBar = TimerBarModel()

    @Published var section: NavSection = .today
    @Published var enlarged: GIFRef?
    /// Mac, wide window: the row picked on Today, shown in the Now panel (nil = the next unticked item).
    @Published var selectedKey: String?
    @Published var errorText: String?

    private var ticker: Timer?
    /// Clears the "Rest done. Go." state of the dock 3 s after a timer ends.
    private var doneTask: Task<Void, Never>?
    private var lastAnnounced = -1
    #if os(iOS)
    /// Pushes today's plan to the Apple Watch and applies actions ticked there.
    let sync = PhoneSync()
    #endif

    init() {
        if DemoMode.isOn {
            let day = DemoMode.date
            var data = DemoMode.start.map { DemoData.withHistory(today: day, start: $0) } ?? DemoData.make(today: day)
            if DemoMode.dayDone { data = DemoData.completingDay(data, today: day) }
            core = AppCore(data: data, today: day)
            section = DemoMode.section ?? .today
        } else if DemoMode.freshStore {
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent("etv-ui-" + UUID().uuidString, isDirectory: true)
            core = AppCore(store: FileStore(directory: dir), today: DemoMode.fixedToday ?? Day.today())
        } else {
            core = AppCore(store: FileStore(directory: FileStore.defaultDirectory()))
        }
        errorText = core.message
        updateTicker()
        if DemoMode.isOn {
            if DemoMode.timer { startTimer(demoTimerSpec()) }
            if DemoMode.sheet != nil, let id = GIFLibrary.firstAvailable { DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in self?.enlarged = GIFRef(id: id) } }
            return
        }
        #if os(iOS)
        sync.dataProvider = { [weak self] in self?.core.data ?? AppData() }
        sync.onActions = { [weak self] recs, log in self?.core.applyRemote(recs, log: &log); self?.objectWillChange.send() }
        sync.push()
        #endif
    }

    // MARK: reading

    var engine: PlanEngine { core.engine }
    var viewing: Day { core.viewing }
    var data: AppData { core.data }
    var storageLine: String { core.storageLine }

    // MARK: changing (every change publishes first, then mutates; the views re-read after)

    func act(_ action: UserAction) {
        let completing = Self.dayToCheck(action)
        let wasComplete = completing.map { core.engine.dayCompleteSummary(for: $0) != nil } ?? false
        let oldError = errorText
        objectWillChange.send()
        core.apply(action)
        errorText = core.message
        if errorText != nil, errorText != oldError { Haptics.error() }
        else if let d = completing, !wasComplete, core.engine.dayCompleteSummary(for: d) != nil { Haptics.dayComplete() }
        else if case .setBackLight("r", _) = action { Haptics.warning() }
        else if case .setShinLight("r", _) = action { Haptics.warning() }
        pushToWatch()
    }

    /// The day an action can finish (a tick), so a "day complete" haptic fires once when the last item goes on.
    private static func dayToCheck(_ a: UserAction) -> Day? {
        switch a {
        case .toggleTick(_, let d), .toggleAll(_, let d), .toggleSwap(_, _, let d), .markDone(_, let d): return d
        default: return nil
        }
    }

    func moveDay(by n: Int) { objectWillChange.send(); core.moveDay(by: n) }
    func moveWeek(by n: Int) { objectWillChange.send(); core.moveWeek(by: n) }
    func goToday() { objectWillChange.send(); core.goToday() }
    func show(day: Day) { objectWillChange.send(); core.viewing = day; section = .today }

    func importData(_ text: String) throws {
        objectWillChange.send()
        try core.importData(text)
        errorText = core.message
        if errorText != nil { Haptics.error() }
        pushToWatch()
    }
    func exportText() -> String { core.exportText() }
    func dismissError() { errorText = nil; core.clearMessage() }

    private func pushToWatch() {
        #if os(iOS)
        sync.push()
        #endif
    }

    // MARK: timers

    func startTimer(_ spec: TimerSpec?) {
        guard let spec = spec else { return }
        doneTask?.cancel(); doneTask = nil
        let events = core.startTimer(spec)
        Platform.play(events, spec: spec)
        if !DemoMode.isOn && !DemoMode.freshStore {
            // The first time, the answer arrives after the call below: schedule again once notifications are allowed.
            TimerNotifications.requestPermissionIfNeeded { [weak self] _ in self?.syncNotifications() }
        }
        refreshTimerBar()
        syncNotifications()
    }
    func togglePause() { core.togglePauseTimer(); refreshTimerBar(); syncNotifications() }
    func skipTimer() { let spec = core.timer?.spec; finishTimerStep(core.skipTimer(), spec: spec); syncNotifications() }
    func stopTimer() {
        doneTask?.cancel(); doneTask = nil
        core.stopTimer()
        timerBar.display = nil
        refreshTimerBar()
        syncNotifications()
    }
    /// "+15 s" (or −15 with a negative number) on the current phase.
    func addTimerSeconds(_ seconds: Int) { core.addTimerSeconds(seconds); refreshTimerBar(); syncNotifications() }

    /// One local notification per phase end, so the rest still buzzes with the phone locked (and on a paired Watch).
    private func syncNotifications() {
        guard !DemoMode.isOn else { return }
        TimerNotifications.schedule(for: core.timer)
    }

    /// Called at launch and when the app comes back to the front: catch up the clock now instead of at the next tick.
    /// With no timer, this also drops notifications left over from a run that was closed mid-timer.
    func appBecameActive() {
        guard !DemoMode.isOn else { return }
        tick()
        if core.timer == nil { syncNotifications() }
    }

    /// The timer shown in demo screenshots: the first timed item of today's plan.
    private func demoTimerSpec() -> TimerSpec? {
        let plan = core.engine.plan(for: core.today)
        for s in plan.morning + plan.evening {
            for i in s.items where i.phases != nil { if let t = core.engine.timerSpec(for: i, in: s, day: core.today) { return t } }
        }
        return TimerSpec.rest(day: core.today)
    }

    /// 4 ticks a second while a timer runs; otherwise 1, which is enough to notice midnight.
    private func updateTicker() {
        let interval = core.timer?.isRunning == true ? 0.25 : 1.0
        if ticker?.timeInterval == interval { return }
        ticker?.invalidate()
        ticker = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.tick() }
        }
    }

    private func tick() {
        // Follow midnight: if the date changed and we were looking at today, move along.
        let now = DemoMode.isOn ? core.today : (DemoMode.fixedToday ?? Day.today())
        if now != core.today { objectWillChange.send(); core.refreshToday(now) }
        guard core.timer != nil else { return }
        let spec = core.timer?.spec
        finishTimerStep(core.tickTimer(), spec: spec)
    }

    private func finishTimerStep(_ events: [TimerEvent], spec: TimerSpec?) {
        Platform.play(events, spec: spec)
        let finished = events.contains { if case .finished = $0 { return true }; return false }
        if finished {
            updateTicker()
            objectWillChange.send(); pushToWatch()     // an auto-tick changed the saved data
            if let spec = spec { showDone(spec) }
            TimerNotifications.clearDelivered()
            Platform.announce(spec?.isRest == true ? "Rest finished. Go." : "Timer finished.")
            return
        }
        refreshTimerBar()
    }

    /// "Rest done. Go." in the dock for 3 s, then the dock slides away.
    private func showDone(_ spec: TimerSpec) {
        let title = spec.isRest ? "Rest done. Go." : (spec.phases.count > 1 ? "\(spec.label) done" : "Done")
        timerBar.display = TimerDisplay(title: title, time: "0:00", next: "", pauseTitle: "Pause", kind: "done", phase: "",
                                        fraction: 1, seconds: 0, running: false, finished: true, isRest: spec.isRest,
                                        phases: spec.phases, phaseIndex: spec.phases.count)
        Platform.setKeepAwake(false)
        doneTask?.cancel()
        doneTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard let self = self, !Task.isCancelled, self.core.timer == nil else { return }
            self.timerBar.display = nil
        }
    }

    private func refreshTimerBar() {
        updateTicker()
        if !DemoMode.isOn { TimerLiveActivity.sync(core.timer) }
        guard let t = core.timer else {
            if timerBar.display?.finished != true, timerBar.display != nil { timerBar.display = nil }
            lastAnnounced = -1
            Platform.setKeepAwake(false)
            return
        }
        let d = TimerDisplay(title: t.spec.label, time: t.remainingText, next: t.nextLabel, pauseTitle: t.pauseButtonTitle, kind: t.kind,
                             phase: t.spec.isRest ? "Rest" : t.phase.name, fraction: t.phaseFraction, seconds: t.remainingSeconds,
                             running: t.isRunning, finished: false, isRest: t.spec.isRest, phases: t.spec.phases, phaseIndex: t.phaseIndex)
        if timerBar.display != d { timerBar.display = d }
        // VoiceOver: say the time at 30 and 10 seconds, not every second.
        if t.isRunning, (t.remainingSeconds == 30 || t.remainingSeconds == 10), lastAnnounced != t.remainingSeconds {
            lastAnnounced = t.remainingSeconds
            Platform.announce("\(t.remainingSeconds) seconds")
        }
        Platform.setKeepAwake(t.isRunning)      // iPhone: no auto-lock while a timer runs; a paused one lets the phone sleep
    }
}
