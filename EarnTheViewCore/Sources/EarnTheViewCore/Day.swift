import Foundation

/// A plain local calendar date (year/month/day) with no time or zone, so day
/// arithmetic never depends on DST. Ports the web app's `dn`/`add`/`monday`/`dow`.
public struct Day: Hashable, Comparable, Sendable, Codable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    /// Normalises out-of-range months/days the way `Date.UTC` does.
    public init(year: Int, month: Int, day: Int) {
        let (y, m) = Day.normalizeMonth(year, month)
        self = Day(daysSinceEpoch: Day.daysFromCivil(y, m, day))
    }

    /// `fromDn`: days since 1970-01-01.
    public init(daysSinceEpoch n: Int) {
        let (y, m, d) = Day.civilFromDays(n)
        year = y; month = m; day = d
    }

    /// Parses `YYYY-MM-DD` (the web app's `okIso` shape). Returns nil otherwise.
    public init?(iso s: String) {
        let u = Array(s.utf8)
        guard u.count == 10, u[4] == 45, u[7] == 45 else { return nil }
        func num(_ r: Range<Int>) -> Int? {
            var v = 0
            for i in r { guard u[i] >= 48 && u[i] <= 57 else { return nil }; v = v * 10 + Int(u[i] - 48) }
            return v
        }
        guard let y = num(0..<4), let m = num(5..<7), let d = num(8..<10), m >= 1, m <= 12 else { return nil }
        self.init(year: y, month: m, day: d)
    }

    /// Today in the given calendar's (local) time zone.
    public static func today(calendar: Calendar = .current, now: Date = Date()) -> Day {
        let c = calendar.dateComponents([.year, .month, .day], from: now)
        return Day(year: c.year ?? 1970, month: c.month ?? 1, day: c.day ?? 1)
    }

    /// `YYYY-MM-DD`, the key format used in saved data.
    public var iso: String {
        func p(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        return "\(year)-\(p(month))-\(p(day))"
    }
    public var description: String { iso }

    /// `dn`: whole days since 1970-01-01.
    public var daysSinceEpoch: Int { Day.daysFromCivil(year, month, day) }

    /// `add(s, k)`.
    public func adding(days k: Int) -> Day { Day(daysSinceEpoch: daysSinceEpoch + k) }

    /// `dow`: 0 = Sunday … 6 = Saturday (same convention as the JS).
    public var weekday: Int { (daysSinceEpoch + 4) % 7 }

    /// `monday(s)`: the Monday on or before this day.
    public var monday: Day { adding(days: -((weekday + 6) % 7)) }

    public static func < (a: Day, b: Day) -> Bool { a.daysSinceEpoch < b.daysSinceEpoch }

    public init(from decoder: Decoder) throws {
        let s = try decoder.singleValueContainer().decode(String.self)
        guard let d = Day(iso: s) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Bad date \(s)"))
        }
        self = d
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer(); try c.encode(iso)
    }

    // Howard Hinnant's civil-date algorithms.
    private static func normalizeMonth(_ y: Int, _ m: Int) -> (Int, Int) {
        let z = m - 1
        let q = z >= 0 ? z / 12 : -((-z + 11) / 12)
        return (y + q, z - q * 12 + 1)
    }
    private static func daysFromCivil(_ y0: Int, _ m: Int, _ d: Int) -> Int {
        let y = m <= 2 ? y0 - 1 : y0
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 // day-of-year without d
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468 + (d - 1)
    }
    private static func civilFromDays(_ z0: Int) -> (Int, Int, Int) {
        let z = z0 + 719468
        let era = (z >= 0 ? z : z - 146096) / 146097
        let doe = z - era * 146097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
        let y = yoe + era * 400
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        return (m <= 2 ? y + 1 : y, m, d)
    }
}
