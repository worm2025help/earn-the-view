import Foundation

extension AppData {
    /// Mark an item as done (not a toggle): what the web app does when a timer finishes by itself.
    public mutating func setTick(_ key: String, on day: Day) {
        var D = editableDay(day); var t = D["t"]?.objectValue ?? [:]
        t[key] = .number(1); D["t"] = .object(t); putDay(day, D)
    }
}

/// Everything the app does apart from drawing, as one value type: the saved data, which day is on screen,
/// the running timer, saving, and import/export. The platform `AppModel` just wraps one of these in an
/// `ObservableObject`. Fully testable on Linux.
public struct AppCore {
    public private(set) var data: AppData
    public private(set) var today: Day
    /// The day shown on the Today screen (and the week shown on Week / Check-in).
    public var viewing: Day
    public private(set) var timer: SessionTimer?
    /// Last problem to tell the user about (load/save/import failures).
    public private(set) var message: String?
    /// True when the saved file was unreadable: saving is blocked so the file isn't overwritten until the user imports or resets.
    public private(set) var saveBlocked = false

    private let store: FileStore?
    private let clock: () -> TimeInterval

    public init(store: FileStore?, today: Day = Day.today(), clock: @escaping () -> TimeInterval = { Date().timeIntervalSince1970 }) {
        self.store = store
        self.clock = clock
        self.today = today
        self.viewing = today
        self.data = AppData()
        if let store = store {
            do { data = try store.load() }
            catch {
                saveBlocked = true
                message = "Your saved data couldn’t be read, so nothing will be saved until you import a backup or reset. \(error)"
            }
        }
        if !saveBlocked { data.ensureStart(today: today); persist() }
    }

    /// In-memory core (no store, nothing is saved): demo mode and previews.
    public init(data: AppData, today: Day, clock: @escaping () -> TimeInterval = { Date().timeIntervalSince1970 }) {
        self.store = nil
        self.clock = clock
        self.today = today
        self.viewing = today
        self.data = data
    }

    public var engine: PlanEngine { PlanEngine(data: data, today: today) }
    public var storageLine: String {
        store == nil ? "Not saved (no storage)." : "Saved on this device, in \(store!.directory.path)."
    }

    // MARK: data

    /// Every user change goes through here.
    public mutating func apply(_ action: UserAction) {
        // Ticking a lift on with an empty weight box first saves last time's weight ("same as last time").
        for c in engine.carriedWeights(for: action) { data.apply(.setLiftWeight(lift: c.lift, weight: c.weight, day: c.day), today: today) }
        data.apply(action, today: today)
        persist()
    }

    private mutating func persist() {
        guard let store = store, !saveBlocked else { return }
        do { try store.save(data, today: today) } catch { message = "\(error)" }
    }

    public mutating func clearMessage() { message = nil }

    /// Replace everything with pasted/loaded web-app JSON. Throws (and changes nothing) when it doesn't validate.
    public mutating func importData(_ text: String) throws {
        let imported = try FileStore.validate(text)
        store?.snapshot(label: "before-import", today: today)
        data = imported
        saveBlocked = false
        data.ensureStart(today: today)
        persist()
        message = nil
    }
    public func exportText() -> String { data.jsonString() }

    /// Apply actions that another device (the watch) made, oldest first and each only once (`log` remembers ids). Saves.
    /// Returns the records applied. When saving is blocked (unreadable file) nothing is applied and nothing is logged,
    /// so the caller can try again later.
    @discardableResult
    public mutating func applyRemote(_ records: [ActionRecord], log: inout AppliedLog) -> [ActionRecord] {
        guard !saveBlocked else { return [] }
        let applied = SyncEngine.applyIncoming(records, to: &data, log: &log)
        if !applied.isEmpty { persist() }
        return applied
    }

    // MARK: days

    public mutating func moveDay(by n: Int) { viewing = viewing.adding(days: n) }
    public mutating func goToday() { viewing = today }
    public mutating func moveWeek(by n: Int) { viewing = viewing.adding(days: 7 * n) }

    /// Call when the app comes to the front or on a timer: if midnight passed and you were looking at "today", follow it.
    public mutating func refreshToday(_ now: Day = Day.today()) {
        guard now != today else { return }
        let following = viewing == today
        today = now
        if following { viewing = now }
    }

    // MARK: timer

    /// Start (replacing any running timer). Returns the start beep.
    public mutating func startTimer(_ spec: TimerSpec) -> [TimerEvent] {
        guard let t = SessionTimer(spec: spec, clock: clock) else { return [] }
        timer = t
        return t.startEvents
    }
    /// Advance the running timer; ticks the item off when it finishes by itself. Call about 4 times a second.
    public mutating func tickTimer() -> [TimerEvent] {
        guard var t = timer else { return [] }
        let ev = t.update()
        return finish(&t, ev)
    }
    public mutating func skipTimer() -> [TimerEvent] {
        guard var t = timer else { return [] }
        let ev = t.skip()
        return finish(&t, ev)
    }
    public mutating func togglePauseTimer() { timer?.togglePause() }
    /// "+15 s" / "−15 s" on the running timer's current phase.
    public mutating func addTimerSeconds(_ seconds: Int) { timer?.addSeconds(seconds) }
    public mutating func stopTimer() { timer = nil }

    private mutating func finish(_ t: inout SessionTimer, _ ev: [TimerEvent]) -> [TimerEvent] {
        if t.isFinished {
            timer = nil
            for e in ev { if case .finished(let key?, let day) = e { data.setTick(key, on: day ?? viewing); persist() } }
        } else { timer = t }
        return ev
    }
}
