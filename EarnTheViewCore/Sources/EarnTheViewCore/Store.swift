import Foundation

/// The whole saved state: the web app's `S` object, i.e. the JSON stored under
/// localStorage key `etv-v1`. Every document is kept as raw JSON, so fields that
/// this package doesn't know about survive a round trip, and a string exported
/// from the web app can be imported here (and back) unchanged.
///
/// Document keys: `settings`, `d<YYYY-MM-DD>` (day docs), `c<monday>` (check-ins),
/// `bench`, `prep`, `trip`.
public struct AppData: Hashable, Sendable, Codable {
    public var documents: [String: JSONValue]

    public init(documents: [String: JSONValue] = [:]) { self.documents = documents }

    public init(from decoder: Decoder) throws {
        let v = try JSONValue(from: decoder)
        self.documents = v.objectValue ?? [:]
    }
    public func encode(to encoder: Encoder) throws {
        try JSONValue.object(documents).encode(to: encoder)
    }

    /// Import the web app's saved JSON text (`localStorage['etv-v1']`). Invalid or non-object text gives empty data, like the web app's `loadLocal`.
    public init(jsonString: String) {
        if let v = try? JSONValue(jsonString: jsonString), let o = v.objectValue { documents = o } else { documents = [:] }
    }
    /// Export as JSON text the web app can load.
    public func jsonString() -> String {
        let enc = JSONEncoder()
        enc.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let d = (try? enc.encode(self)) ?? Data("{}".utf8)
        return String(decoding: d, as: UTF8.self)
    }

    // MARK: typed views

    public var settings: Settings {
        get { Settings(raw: documents["settings"]?.objectValue ?? [:]) }
        set { documents["settings"] = .object(newValue.raw) }
    }
    public func dayDoc(_ d: Day) -> DayDoc { DayDoc(raw: documents["d" + d.iso]?.objectValue ?? [:]) }
    public mutating func setDayDoc(_ doc: DayDoc, for d: Day) { documents["d" + d.iso] = .object(doc.raw) }
    public func checkIn(weekOf monday: Day) -> CheckInDoc { CheckInDoc(raw: documents["c" + monday.iso]?.objectValue ?? [:]) }
    /// Benchmarks: `{w0:{hang:…}, w8:{…}, w12:{…}}`.
    public var benchmarks: [String: [String: JSONValue]] {
        (documents["bench"]?.objectValue ?? [:]).compactMapValues { $0.objectValue }
    }
    /// "Before Week 1" ticks, by index.
    public func prepDone(_ i: Int) -> Bool { documents["prep"]?["t"]?[String(i)]?.isTruthy ?? false }
    /// Trip-ready marker ticks, by index.
    public func tripDone(_ i: Int) -> Bool { documents["trip"]?["t"]?[String(i)]?.isTruthy ?? false }
}

/// Plan settings (`settings` document). Unknown keys are kept in `raw`.
public struct Settings: Hashable, Sendable {
    public var raw: [String: JSONValue]
    public init(raw: [String: JSONValue] = [:]) { self.raw = raw }

    /// Week 1 start, if saved.
    public var start: Day? { raw["start"]?.stringValue.flatMap(Day.init(iso:)) }
}

/// Settings with the web app's defaults applied (`cfg()`).
public struct Config: Hashable, Sendable {
    public var start: Day
    /// "sat" or "sun" (anything else behaves as Saturday).
    public var hike: String
    /// "lb" or "kg" (anything else behaves as lb).
    public var unit: String
    public var bodyweight: Double
    public var bodyweightUnit: String
    public var longHoldPyramid: Bool
    public var hingeStage: Int
    public var runAdjustments: [RunAdjustment]
    /// Mondays (ISO) flagged as extra easy weeks.
    public var easyWeeks: Set<String>
    /// Per-weekend hike day overrides, keyed by the weekend's Monday (ISO).
    public var hikeOverrides: [String: String]

    public var isKg: Bool { unit == "kg" }

    /// `{start: nextMon(), ...DEF, ...settings}`. Missing or `null` keys take the defaults.
    public init(settings: Settings, today: Day) {
        let r = settings.raw
        func v(_ k: String) -> JSONValue? { if let x = r[k], !x.isNull { return x }; return nil }
        start = v("start")?.stringValue.flatMap(Day.init(iso:)) ?? today.adding(days: (8 - today.weekday) % 7)
        hike = v("hike")?.stringValue ?? "sat"
        unit = v("unit")?.stringValue ?? "lb"
        let bw = v("bw")?.jsNumber ?? 180
        bodyweight = bw.isFinite && abs(bw) <= 10_000 ? bw : 180
        bodyweightUnit = v("bwu")?.stringValue ?? "lb"
        longHoldPyramid = v("pyr")?.isTruthy ?? false
        hingeStage = safeInt(v("hs")?.jsNumber ?? 1, or: 1)
        runAdjustments = (v("runAdj")?.arrayValue ?? []).compactMap { a in
            guard let f = a["f"]?.stringValue else { return nil }
            return RunAdjustment(from: f, delta: safeInt(a["d"]?.jsNumber ?? 0))
        }
        easyWeeks = Set((v("easy")?.objectValue ?? [:]).filter { $0.value.isTruthy }.keys)
        hikeOverrides = (v("hikeWk")?.objectValue ?? [:]).compactMapValues { $0.stringValue }
    }
}

/// One "repeat this level" / "drop back" entry: from the Monday `from` on, the run table is `delta` weeks behind.
public struct RunAdjustment: Hashable, Sendable {
    public var from: String
    public var delta: Int
    public init(from: String, delta: Int) { self.from = from; self.delta = delta }
}

/// A day document (`d<YYYY-MM-DD>`): ticks `t`, weight logs `lw`, swaps `sw`, back light `bk`, shins `sh`, `note`.
public struct DayDoc: Hashable, Sendable {
    public var raw: [String: JSONValue]
    public init(raw: [String: JSONValue] = [:]) { self.raw = raw }

    /// Is `<sessionId>:<itemId>` (or `<sessionId>:swap`) ticked?
    public func isTicked(_ key: String) -> Bool { raw["t"]?[key]?.isTruthy ?? false }
    public var tickKeys: [String] { (raw["t"]?.objectValue ?? [:]).filter { $0.value.isTruthy }.map(\.key).sorted() }
    /// Chosen swap option for a session id, if any.
    public func swap(for sessionId: String) -> String? { raw["sw"]?[sessionId]?.stringValue.flatMap { $0.isEmpty ? nil : $0 } }
    /// Back traffic light: "g", "y" or "r".
    public var backLight: String? { raw["bk"]?.stringValue }
    /// Next-morning shin light: "g", "y" or "r".
    public var shinLight: String? { raw["sh"]?.stringValue }
    public var note: String? { raw["note"]?.stringValue }
    public func liftLog(_ key: String) -> LiftLog? { raw["lw"]?[key].flatMap { $0.objectValue == nil ? nil : LiftLog(raw: $0) } }
}

/// A logged lift: weight `w`, unit `u`, "felt easy" `e`, "all 3 sets hit 8" `m`.
public struct LiftLog: Hashable, Sendable {
    public var weight: JSONValue?
    public var unit: String?
    public var feltEasy: Bool
    public var allThreeHit8: Bool
    init(raw v: JSONValue) {
        weight = v["w"]
        unit = v["u"]?.stringValue
        feltEasy = v["e"]?.isTruthy ?? false
        allThreeHit8 = v["m"]?.isTruthy ?? false
    }
    /// Has a usable weight (not null / empty).
    var hasWeight: Bool {
        guard let w = weight else { return false }
        if w.isNull { return false }
        if case .string(let s) = w, s.isEmpty { return false }
        return true
    }
}

/// A weekly check-in document (`c<monday>`), ratings 1–5 under `r`.
public struct CheckInDoc: Hashable, Sendable {
    public var raw: [String: JSONValue]
    public init(raw: [String: JSONValue] = [:]) { self.raw = raw }
    /// Rating for a question key (en, sl, bk, mo, hk, lf), if set.
    public func rating(_ key: String) -> Double? {
        guard let v = raw["r"]?[key], v.isTruthy else { return nil }
        return v.jsNumber
    }
}
