import Foundation

/// `UserAction` as a stable, versioned JSON object, for sending actions between devices.
///
/// Shape: `{"v":1,"t":"<case name>", ...fields}` with short field names (`k` key/id, `d` day as `YYYY-MM-DD`,
/// `s`/`s2` strings, `i` integer, `n` number, `b` benchmark kind). Case names and field names are part of the
/// wire format: never rename them. To change a case's meaning, add a new case name and bump `currentVersion`;
/// decoding refuses a newer version instead of guessing.
extension UserAction: Codable {
    public static let currentVersion = 1

    private struct Wire: Codable {
        var v: Int
        var t: String
        var k: String?
        var d: Day?
        var s: String?
        var s2: String?
        var i: Int?
        var n: Double?
        var b: String?   // benchmark value kind: "n" number, "c" cleared number, "t" text
    }

    public func encode(to encoder: Encoder) throws {
        var w = Wire(v: UserAction.currentVersion, t: "")
        switch self {
        case .toggleTick(let key, let day): w.t = "toggleTick"; w.k = key; w.d = day
        case .toggleAll(let sid, let day): w.t = "toggleAll"; w.k = sid; w.d = day
        case .toggleSwap(let sid, let opt, let day): w.t = "toggleSwap"; w.k = sid; w.s = opt; w.d = day
        case .setHikeDay(let v, let viewing): w.t = "setHikeDay"; w.s = v; w.d = viewing
        case .setBackLight(let v, let day): w.t = "setBackLight"; w.s = v; w.d = day
        case .setShinLight(let v, let day): w.t = "setShinLight"; w.s = v; w.d = day
        case .startToday: w.t = "startToday"
        case .startNextMonday: w.t = "startNextMonday"
        case .setStart(let d): w.t = "setStart"; w.d = d
        case .changeHingeStage(let n): w.t = "changeHingeStage"; w.i = n
        case .adjustRun(let kind, let viewing): w.t = "adjustRun"; w.s = kind.rawValue; w.d = viewing
        case .toggleEasyWeek(let mon): w.t = "toggleEasyWeek"; w.d = mon
        case .toggleThursdaySwap(let opt, let day): w.t = "toggleThursdaySwap"; w.s = opt; w.d = day
        case .rate(let q, let v, let viewing): w.t = "rate"; w.k = q; w.i = v; w.d = viewing
        case .togglePrep(let i): w.t = "togglePrep"; w.i = i
        case .toggleTrip(let i): w.t = "toggleTrip"; w.i = i
        case .toggleLiftEasy(let lift, let day): w.t = "toggleLiftEasy"; w.k = lift; w.d = day
        case .setLiftWeight(let lift, let weight, let day): w.t = "setLiftWeight"; w.k = lift; w.n = weight; w.d = day
        case .setBenchmark(let col, let key, let value):
            w.t = "setBenchmark"; w.k = col; w.s = key
            switch value {
            case .number(let n?): w.b = "n"; w.n = n
            case .number(nil): w.b = "c"
            case .text(let s): w.b = "t"; w.s2 = s
            }
        case .setSetting(let key, let value): w.t = "setSetting"; w.k = key; w.s = value
        case .setBodyweight(let n): w.t = "setBodyweight"; w.n = n
        case .setNote(let text, let day): w.t = "setNote"; w.s = text; w.d = day
        case .markDone(let key, let day): w.t = "markDone"; w.k = key; w.d = day
        }
        try w.encode(to: encoder)
    }

    public init(from decoder: Decoder) throws {
        let w = try Wire(from: decoder)
        func bad(_ why: String) -> DecodingError {
            .dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "UserAction \(w.t): \(why)"))
        }
        guard w.v <= UserAction.currentVersion else { throw bad("version \(w.v) is newer than this app understands") }
        func k() throws -> String { guard let x = w.k else { throw bad("missing k") }; return x }
        func s() throws -> String { guard let x = w.s else { throw bad("missing s") }; return x }
        func d() throws -> Day { guard let x = w.d else { throw bad("missing d") }; return x }
        func i() throws -> Int { guard let x = w.i else { throw bad("missing i") }; return x }
        switch w.t {
        case "toggleTick": self = .toggleTick(key: try k(), day: try d())
        case "toggleAll": self = .toggleAll(sessionId: try k(), day: try d())
        case "toggleSwap": self = .toggleSwap(sessionId: try k(), option: try s(), day: try d())
        case "setHikeDay": self = .setHikeDay(try s(), viewing: try d())
        case "setBackLight": self = .setBackLight(try s(), day: try d())
        case "setShinLight": self = .setShinLight(try s(), day: try d())
        case "startToday": self = .startToday
        case "startNextMonday": self = .startNextMonday
        case "setStart": self = .setStart(try d())
        case "changeHingeStage": self = .changeHingeStage(try i())
        case "adjustRun":
            guard let kind = RunAdjustKind(rawValue: try s()) else { throw bad("unknown run adjustment") }
            self = .adjustRun(kind, viewing: try d())
        case "toggleEasyWeek": self = .toggleEasyWeek(monday: try d())
        case "toggleThursdaySwap": self = .toggleThursdaySwap(option: try s(), day: try d())
        case "rate": self = .rate(question: try k(), value: try i(), viewing: try d())
        case "togglePrep": self = .togglePrep(try i())
        case "toggleTrip": self = .toggleTrip(try i())
        case "toggleLiftEasy": self = .toggleLiftEasy(lift: try k(), day: try d())
        case "setLiftWeight": self = .setLiftWeight(lift: try k(), weight: w.n, day: try d())
        case "setBenchmark":
            let value: BenchValue
            switch w.b {
            case "n"?: guard let n = w.n else { throw bad("missing n") }; value = .number(n)
            case "c"?: value = .number(nil)
            case "t"?: value = .text(w.s2 ?? "")
            default: throw bad("bad value kind")
            }
            self = .setBenchmark(column: try k(), key: try s(), value: value)
        case "setSetting": self = .setSetting(key: try k(), value: try s())
        case "setBodyweight":
            guard let n = w.n else { throw bad("missing n") }
            self = .setBodyweight(n)
        case "setNote": self = .setNote(try s(), day: try d())
        case "markDone": self = .markDone(key: try k(), day: try d())
        default: throw bad("unknown action")
        }
    }
}

extension RunAdjustKind: Codable {}
