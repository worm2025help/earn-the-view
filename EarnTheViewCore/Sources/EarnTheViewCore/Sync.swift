import Foundation

// Phone ⇄ watch sync, as pure logic (no WatchConnectivity here, so it is all testable on Linux).
//
//   watch → phone   `ActionRecord`   one user action, sent with WCSession.transferUserInfo (queued, in order, guaranteed)
//   phone → watch   `SyncEnvelope`   a trimmed copy of the data + the ids of the actions applied so far,
//                                    sent with WCSession.updateApplicationContext (latest wins)
//
// The phone is the source of truth. The watch applies its own actions at once (so ticks feel instant and work with
// the phone out of reach), queues them, and whenever a new envelope arrives it replaces its data with the phone's and
// re-applies the actions the phone has not acknowledged yet.

/// One user action made on the watch, with what the phone needs to replay it exactly.
public struct ActionRecord: Codable, Hashable, Sendable {
    public static let userInfoKey = "etv.action"
    public static let currentVersion = 1

    public var v: Int
    /// Unique per action (and compact: it is echoed back in `SyncEnvelope.appliedIds`).
    public var id: String
    /// Seconds since 1970 when the action was made; the phone replays a batch in this order.
    public var timestamp: Double
    /// The watch's "today" when the action was made. `AppData.apply` needs it (start-date defaults, hinge stage).
    public var today: Day
    public var action: UserAction

    public init(id: String, timestamp: Double, today: Day, action: UserAction) {
        self.v = ActionRecord.currentVersion
        self.id = id; self.timestamp = timestamp; self.today = today; self.action = action
    }

    /// The `userInfo` dictionary for `transferUserInfo` (property-list types only: one JSON string).
    public func userInfo() -> [String: Any] {
        [ActionRecord.userInfoKey: (try? SyncCoding.jsonString(self)) ?? ""]
    }
    /// Read one back; nil when it isn't ours, is malformed, or is from a newer version.
    public init?(userInfo: [String: Any]) {
        guard let s = userInfo[ActionRecord.userInfoKey] as? String,
              let r = try? SyncCoding.decode(ActionRecord.self, from: s),
              r.v <= ActionRecord.currentVersion else { return nil }
        self = r
    }
}

/// The phone's answer: the data the watch needs, and which watch actions are already in it.
public struct SyncEnvelope: Codable, Hashable, Sendable {
    public static let contextKey = "etv.ctx"
    public static let currentVersion = 1
    /// What `SyncEnvelope.make` keeps under (the system limit for a context is not documented precisely; ~65 KB is the figure to stay far below).
    public static let defaultBudgetBytes = 40_000

    public var v: Int
    /// Seconds since 1970 when the phone made this; the watch ignores one older than what it already has.
    public var sentAt: Double
    /// Ids of watch actions the phone has applied (most recent last, capped by `AppliedLog.capacity`).
    public var appliedIds: [String]
    /// The days (inclusive) whose day documents are included. Outside it the watch has no tick data.
    public var windowFrom: Day
    public var windowTo: Day
    public var data: AppData

    public init(sentAt: Double, appliedIds: [String], windowFrom: Day, windowTo: Day, data: AppData) {
        self.v = SyncEnvelope.currentVersion
        self.sentAt = sentAt; self.appliedIds = appliedIds
        self.windowFrom = windowFrom; self.windowTo = windowTo; self.data = data
    }

    public func contains(_ day: Day) -> Bool { day >= windowFrom && day <= windowTo }

    /// Build the envelope the phone sends: the settings and a window of day documents around `today`, cut down to what
    /// the watch shows (ticks and swaps), shrunk (14, 7, 3, 1, 0 days each side) until the JSON fits `budgetBytes`.
    /// Not sent at all: check-ins, benchmarks, notes, weight logs, lights, prep/trip lists.
    public static func make(from full: AppData, applied: AppliedLog, today: Day, sentAt: Double,
                            budgetBytes: Int = defaultBudgetBytes) -> SyncEnvelope {
        var result: SyncEnvelope? = nil
        for radius in [14, 7, 3, 1, 0] {
            let env = SyncEnvelope(sentAt: sentAt, appliedIds: applied.ids,
                                   windowFrom: today.adding(days: -radius), windowTo: today.adding(days: radius),
                                   data: full.watchSlice(from: today.adding(days: -radius), to: today.adding(days: radius)))
            result = env
            if env.encodedSize <= budgetBytes { break }
        }
        return result!
    }

    public var encodedSize: Int { (try? SyncCoding.jsonString(self).utf8.count) ?? 0 }

    /// The dictionary for `updateApplicationContext`: one `Data` value.
    public func contextDictionary() -> [String: Any] {
        [SyncEnvelope.contextKey: (try? SyncCoding.encoder().encode(self)) ?? Data()]
    }
    public init?(context: [String: Any]) {
        guard let d = context[SyncEnvelope.contextKey] as? Data,
              let e = try? JSONDecoder().decode(SyncEnvelope.self, from: d),
              e.v <= SyncEnvelope.currentVersion else { return nil }
        self = e
    }
}

extension AppData {
    /// The part of the data the watch needs: `settings`, plus for each day in range its ticks (only ticked ones) and swaps.
    public func watchSlice(from: Day, to: Day) -> AppData {
        var out: [String: JSONValue] = [:]
        if let s = documents["settings"] { out["settings"] = s }
        var d = from
        while d <= to {
            if let doc = documents["d" + d.iso]?.objectValue {
                var slim: [String: JSONValue] = [:]
                let ticks = (doc["t"]?.objectValue ?? [:]).filter { $0.value.isTruthy }
                if !ticks.isEmpty { slim["t"] = .object(ticks) }
                let swaps = (doc["sw"]?.objectValue ?? [:]).filter { !$0.value.isNull }
                if !swaps.isEmpty { slim["sw"] = .object(swaps) }
                if !slim.isEmpty { out["d" + d.iso] = .object(slim) }
            }
            d = d.adding(days: 1)
        }
        return AppData(documents: out)
    }
}

/// The ids of watch actions the phone has applied, oldest first, bounded. Persist it with the phone's data.
public struct AppliedLog: Codable, Hashable, Sendable {
    public static let capacity = 300
    public private(set) var ids: [String]
    public init(ids: [String] = []) { self.ids = Array(ids.suffix(AppliedLog.capacity)) }
    public func contains(_ id: String) -> Bool { ids.contains(id) }
    public mutating func add(_ id: String) {
        ids.append(id)
        if ids.count > AppliedLog.capacity { ids.removeFirst(ids.count - AppliedLog.capacity) }
    }
}

/// Pure sync rules.
public enum SyncEngine {
    /// The watch's "Last synced" line. `sentAt` and `now` are seconds since 1970; nil means the phone never sent data.
    /// A phone clock slightly ahead of the watch reads as "just now".
    public static func lastSyncedText(_ sentAt: Double?, now: Double) -> String {
        guard let sentAt = sentAt else { return "Not synced yet" }
        let minutes = Int(max(0, now - sentAt) / 60)
        if minutes < 1 { return "Last synced just now" }
        if minutes < 60 { return "Last synced \(minutes) min ago" }
        if minutes < 24 * 60 { return "Last synced \(minutes / 60) h ago" }
        return "Last synced \(minutes / (24 * 60)) d ago"
    }

    /// Phone side. Apply a batch of watch actions to the phone's data: oldest first (by timestamp, then id), skipping any
    /// whose id is in `log` (redelivery) or repeated within the batch. Returns the records actually applied.
    @discardableResult
    public static func applyIncoming(_ records: [ActionRecord], to data: inout AppData, log: inout AppliedLog) -> [ActionRecord] {
        var applied: [ActionRecord] = []
        for r in records.sorted(by: { ($0.timestamp, $0.id) < ($1.timestamp, $1.id) }) {
            guard !log.contains(r.id) else { continue }
            data.apply(r.action, today: r.today)
            log.add(r.id)
            applied.append(r)
        }
        return applied
    }
}

/// Watch side: its copy of the data and the actions not yet acknowledged. Codable so the whole thing is saved as one file
/// (one atomic write, so the data and the queue can never disagree).
public struct WatchReplica: Codable, Hashable, Sendable {
    public private(set) var data: AppData
    /// Actions made here that the phone has not yet confirmed, oldest first.
    public private(set) var pending: [ActionRecord]
    /// `sentAt` of the newest envelope received; nil until the phone has ever sent data.
    public private(set) var lastSentAt: Double?
    public private(set) var windowFrom: Day?
    public private(set) var windowTo: Day?
    private var installTag: String
    private var nextSeq: Int

    /// `installTag` makes ids unique per watch install; pass a random short string (the default is random).
    public init(installTag: String = String(UInt32.random(in: 0...UInt32.max), radix: 36)) {
        data = AppData(); pending = []; self.installTag = installTag; nextSeq = 1
    }

    public var hasSynced: Bool { lastSentAt != nil }
    public func isInWindow(_ d: Day) -> Bool {
        guard let f = windowFrom, let t = windowTo else { return false }
        return d >= f && d <= t
    }

    /// Apply a user action now and queue it for the phone. Returns the record to hand to `transferUserInfo`.
    @discardableResult
    public mutating func applyLocal(_ action: UserAction, today: Day, now: Double = Date().timeIntervalSince1970) -> ActionRecord {
        let r = ActionRecord(id: "\(installTag)-\(nextSeq)", timestamp: now, today: today, action: action)
        nextSeq += 1
        data.apply(action, today: today)
        pending.append(r)
        return r
    }

    /// A new envelope from the phone: replace our data with it, drop the actions it has applied, and re-apply the rest on top.
    /// Returns false (changing nothing) if it is older than the one we already have.
    @discardableResult
    public mutating func receive(_ env: SyncEnvelope) -> Bool {
        if let last = lastSentAt, env.sentAt < last { return false }
        let applied = Set(env.appliedIds)
        pending = pending.filter { !applied.contains($0.id) }
        var d = env.data
        for r in pending.sorted(by: { ($0.timestamp, $0.id) < ($1.timestamp, $1.id) }) { d.apply(r.action, today: r.today) }
        data = d
        lastSentAt = env.sentAt; windowFrom = env.windowFrom; windowTo = env.windowTo
        return true
    }

    /// Pending records in send order (for re-queuing after a reinstall of the session, if ever needed).
    public var unsent: [ActionRecord] { pending }
}

/// Saves a `WatchReplica` atomically as one JSON file.
public struct ReplicaStore {
    public let url: URL
    public init(directory: URL) { url = directory.appendingPathComponent("watch-replica.json") }
    public func load() -> WatchReplica {
        guard let d = try? Data(contentsOf: url), let r = try? JSONDecoder().decode(WatchReplica.self, from: d) else { return WatchReplica() }
        return r
    }
    public func save(_ r: WatchReplica) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try SyncCoding.encoder().encode(r).write(to: url, options: .atomic)
    }
}

enum SyncCoding {
    static func encoder() -> JSONEncoder {
        let e = JSONEncoder(); e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]; return e
    }
    static func jsonString<T: Encodable>(_ v: T) throws -> String { String(decoding: try encoder().encode(v), as: UTF8.self) }
    static func decode<T: Decodable>(_ t: T.Type, from s: String) throws -> T { try JSONDecoder().decode(t, from: Data(s.utf8)) }
}
