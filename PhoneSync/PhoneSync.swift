#if os(iOS)
import Foundation
import WatchConnectivity
import EarnTheViewCore

/// The iPhone half of phone ⇄ watch sync (the phone is the source of truth).
///
///   watch → phone   userInfo transfers, each one `ActionRecord`. Collected for 0.3 s so a burst is replayed in timestamp
///                   order, then applied through the app's data (`onActions`), skipping ids already applied.
///   phone → watch   `updateApplicationContext` with a `SyncEnvelope`: settings + the days around today (ticks and swaps only)
///                   + the ids applied so far. Sent ~1 s after `push()` (so a burst of edits is one send), on activation,
///                   and when the watch app gets installed.
///
/// INTEGRATION (3 lines in AppModel, which is the `@MainActor` object that owns `AppCore`):
///   1. in `init`:        `sync.dataProvider = { [weak self] in self?.core.data ?? AppData() }`
///   2. in `init`:        `sync.onActions = { [weak self] recs, log in self?.core.applyRemote(recs, log: &log); self?.objectWillChange.send() }`
///   3. after every save: `sync.push()`   (end of `act(_:)`, after import, after reset)
///   where `let sync = PhoneSync()` is a stored property of AppModel (created once, kept alive for the app's lifetime).
@MainActor
final class PhoneSync: NSObject, ObservableObject {

    /// The phone's full current data (read when pushing).
    var dataProvider: () -> AppData = { AppData() }
    /// Apply these watch actions to the app's data and save. Implement with `AppCore.applyRemote(_:log:)`.
    /// It must apply only what `log` doesn't already contain and add the ids it applies (the core method does both).
    var onActions: ([ActionRecord], inout AppliedLog) -> Void = { _, _ in }
    /// "Today" for the window of days sent to the watch.
    var today: () -> Day = { Day.today() }

    /// Short status for a settings screen: "No Apple Watch paired", "Watch app not installed", "Synced 14:02", …
    @Published private(set) var status = "Not started"

    private let wc: WCSession? = WCSession.isSupported() ? WCSession.default : nil
    private var log: AppliedLog
    private let logURL: URL
    private var incoming: [ActionRecord] = []
    private var applyTask: Task<Void, Never>?
    private var pushTask: Task<Void, Never>?

    /// - Parameter directory: where the applied-ids log is kept (default: the data folder).
    init(directory: URL = FileStore.defaultDirectory()) {
        logURL = directory.appendingPathComponent("sync-applied.json")
        if let d = try? Data(contentsOf: logURL), let l = try? JSONDecoder().decode(AppliedLog.self, from: d) { log = l } else { log = AppliedLog() }
        super.init()
        wc?.delegate = self
        wc?.activate()
    }

    /// Call after every local change (debounced: many calls make one send).
    func push() {
        pushTask?.cancel()
        pushTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            guard !Task.isCancelled else { return }
            self?.sendContext()
        }
    }

    // MARK: sending

    private func sendContext() {
        guard let wc = wc, wc.activationState == .activated else { return }
        guard wc.isPaired else { status = "No Apple Watch paired"; return }
        guard wc.isWatchAppInstalled else { status = "Watch app not installed"; return }
        let now = Date()
        let env = SyncEnvelope.make(from: dataProvider(), applied: log, today: today(), sentAt: now.timeIntervalSince1970)
        do {
            try wc.updateApplicationContext(env.contextDictionary())
            status = "Sent to watch " + now.formatted(date: .omitted, time: .shortened)
        } catch {
            status = "Couldn’t sync: \(error.localizedDescription)"
        }
    }

    // MARK: receiving

    private func received(_ record: ActionRecord) {
        incoming.append(record)
        scheduleApply(after: 0.3)
    }

    /// Wait a moment so a burst arrives as one batch (replayed in timestamp order), then apply.
    private func scheduleApply(after seconds: Double) {
        guard applyTask == nil else { return }
        applyTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            self?.applyIncoming()
        }
    }

    private func applyIncoming() {
        applyTask = nil
        let batch = incoming; incoming = []
        guard !batch.isEmpty else { return }
        let before = log
        onActions(batch, &log)
        if log != before {
            saveLog()            // after the app saved its data: a crash between the two could replay one action
            push()
        }
        // Records the app did not apply (it could not save): keep them and try again shortly.
        let leftover = batch.filter { !log.contains($0.id) }
        if !leftover.isEmpty { incoming = leftover + incoming; scheduleApply(after: 5) }
    }

    private func saveLog() {
        try? FileManager.default.createDirectory(at: logURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(log).write(to: logURL, options: .atomic)
    }
}

// MARK: - WCSessionDelegate (iOS needs all three lifecycle methods)

extension PhoneSync: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in self.push() }
    }
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // The user switched to another paired watch: activate again to talk to the new one.
        session.activate()
    }
    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in self.push() }
    }
    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let record = ActionRecord(userInfo: userInfo) else { return }
        Task { @MainActor in self.received(record) }
    }
}
#endif
