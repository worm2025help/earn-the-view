import Foundation

/// A value typed into a benchmark cell: a number (`reps`/seconds) or a choice string.
public enum BenchValue: Hashable, Sendable {
    case number(Double?)   // nil = cleared ("")
    case text(String)
}

/// How to change the run table.
public enum RunAdjustKind: String, Sendable { case repeatNextWeek = "next", dropBackNow = "now", undo = "undo" }

/// Everything a user can change. Applying one reproduces the web app's click/change handler on the saved data.
public enum UserAction: Hashable, Sendable {
    case toggleTick(key: String, day: Day)                       // key: "<sessionId>:<itemId>" or "<sessionId>:swap"
    case toggleAll(sessionId: String, day: Day)                  // "Tick all" on a morning session
    case toggleSwap(sessionId: String, option: String, day: Day)
    case setHikeDay(String, viewing: Day)                        // "sat" / "sun" for the weekend of `viewing`
    case setBackLight(String, day: Day)                          // "g" "y" "r"
    case setShinLight(String, day: Day)
    case startToday
    case startNextMonday
    case setStart(Day)
    case changeHingeStage(Int)                                   // -1 / +1
    case adjustRun(RunAdjustKind, viewing: Day)
    case toggleEasyWeek(monday: Day)
    case toggleThursdaySwap(option: String, day: Day)
    case rate(question: String, value: Int, viewing: Day)
    case togglePrep(Int)
    case toggleTrip(Int)
    case toggleLiftEasy(lift: String, day: Day)
    case setLiftWeight(lift: String, weight: Double?, day: Day)
    case setBenchmark(column: String, key: String, value: BenchValue)
    case setSetting(key: String, value: String)                  // hike / unit / pyr ("0"/"1")
    case setBodyweight(Double)
    case setNote(String, day: Day)
    /// Mark done (not a toggle): a timer finished by itself and auto-ticks its item. Idempotent, so safe to replay.
    case markDone(key: String, day: Day)
}

extension AppData {

    /// First-launch: save the start date if none is saved (`ensureStart`).
    public mutating func ensureStart(today: Day) {
        if documents["settings"]?["start"]?.isTruthy != true {
            putSettings(["start": .string(Config(settings: settings, today: today).start.iso)])
        }
    }

    mutating func putSettings(_ patch: [String: JSONValue]) {
        var s = documents["settings"]?.objectValue ?? [:]
        for (k, v) in patch { s[k] = v }
        documents["settings"] = .object(s)
    }

    /// `dayDoc(s)`: a copy of the day document with `t` ensured.
    func editableDay(_ d: Day) -> [String: JSONValue] {
        var D = documents["d" + d.iso]?.objectValue ?? [:]
        if !(D["t"]?.isTruthy ?? false) { D["t"] = .object([:]) }
        return D
    }
    mutating func putDay(_ d: Day, _ D: [String: JSONValue]) { documents["d" + d.iso] = .object(D) }

    /// Apply a user action (the web app's event handlers).
    public mutating func apply(_ action: UserAction, today: Day) {
        let engine = PlanEngine(data: self, today: today)
        let c = engine.config
        func flip(_ v: JSONValue?) -> JSONValue { (v?.isTruthy ?? false) ? .number(0) : .number(1) }
        func toggleKey(_ D: inout [String: JSONValue], _ group: String, _ k: String, to v: String) {
            var g = D[group]?.objectValue ?? [:]
            g[k] = (g[k]?.stringValue == v) ? .null : .string(v)
            D[group] = .object(g)
        }
        switch action {
        case .toggleTick(let k, let day):
            var D = editableDay(day); var t = D["t"]?.objectValue ?? [:]
            t[k] = flip(t[k]); D["t"] = .object(t); putDay(day, D)
        case .toggleAll(let sid, let day):
            guard let ss = engine.plan(for: day).morning.first(where: { $0.id == sid }) else { return }
            var D = editableDay(day); var t = D["t"]?.objectValue ?? [:]
            let on = ss.items.allSatisfy { t[sid + ":" + $0.id]?.isTruthy ?? false }
            for i in ss.items { t[sid + ":" + i.id] = .number(on ? 0 : 1) }
            D["t"] = .object(t); putDay(day, D)
        case .toggleSwap(let sid, let opt, let day):
            var D = editableDay(day); toggleKey(&D, "sw", sid, to: opt); putDay(day, D)
        case .setHikeDay(let v, let viewing):
            var hw = documents["settings"]?["hikeWk"]?.objectValue ?? [:]
            hw[viewing.monday.iso] = .string(v)
            putSettings(["hikeWk": .object(hw)])
        case .setBackLight(let v, let day):
            var D = editableDay(day); D["bk"] = (D["bk"]?.stringValue == v) ? .null : .string(v); putDay(day, D)
        case .setShinLight(let v, let day):
            var D = editableDay(day); D["sh"] = (D["sh"]?.stringValue == v) ? .null : .string(v); putDay(day, D)
        case .startToday: putSettings(["start": .string(today.iso)])
        case .startNextMonday: putSettings(["start": .string(today.adding(days: (8 - today.weekday) % 7).iso)])
        case .setStart(let d): putSettings(["start": .string(d.iso)])
        case .changeHingeStage(let dlt):
            putSettings(["hs": .number(Double(max(1, min(4, c.hingeStage + dlt))))])
        case .adjustRun(let kind, let viewing):
            var adj = documents["settings"]?["runAdj"]?.arrayValue ?? []
            let m = viewing.monday
            switch kind {
            case .undo: if !adj.isEmpty { adj.removeLast() }
            case .repeatNextWeek: adj.append(.object(["f": .string(m.adding(days: 7).iso), "d": .number(1)]))
            case .dropBackNow: adj.append(.object(["f": .string(m.iso), "d": .number(1)]))
            }
            putSettings(["runAdj": .array(adj)])
        case .toggleEasyWeek(let mon):
            var ez = documents["settings"]?["easy"]?.objectValue ?? [:]
            if ez[mon.iso]?.isTruthy ?? false { ez[mon.iso] = nil } else { ez[mon.iso] = .number(1) }
            putSettings(["easy": .object(ez)])
        case .toggleThursdaySwap(let v, let day):
            var D = editableDay(day); toggleKey(&D, "sw", "thu", to: v); putDay(day, D)
        case .rate(let q, let v, let viewing):
            let key = "c" + viewing.monday.iso
            var d = documents[key]?.objectValue ?? [:]
            var r = (d["r"]?.isTruthy ?? false) ? (d["r"]?.objectValue ?? [:]) : [:]
            r[q] = (r[q]?.jsNumber == Double(v) && r[q] != nil) ? .null : .number(Double(v))
            d["r"] = .object(r); documents[key] = .object(d)
        case .togglePrep(let i), .toggleTrip(let i):
            let id: String
            if case .togglePrep = action { id = "prep" } else { id = "trip" }
            var d = documents[id]?.objectValue ?? [:]
            var t = (d["t"]?.isTruthy ?? false) ? (d["t"]?.objectValue ?? [:]) : [:]
            t[String(i)] = flip(t[String(i)]); d["t"] = .object(t); documents[id] = .object(d)
        case .toggleLiftEasy(let key, let day):
            var D = editableDay(day); var lw = D["lw"]?.objectValue ?? [:]
            var x = lw[key]?.objectValue ?? [:]
            x["e"] = flip(x["e"])
            if engine.isHeavyRow(key, on: day) { x["m"] = .number(1) }
            if !(x["u"]?.isTruthy ?? false) { x["u"] = .string(c.unit) }
            lw[key] = .object(x); D["lw"] = .object(lw); putDay(day, D)
        case .setLiftWeight(let key, let w, let day):
            var D = editableDay(day); var lw = D["lw"]?.objectValue ?? [:]
            var x = lw[key]?.objectValue ?? [:]
            x["w"] = w.flatMap { n -> JSONValue? in n.isFinite ? JSONValue.number(min(n, 10_000)) : nil } ?? .null
            if engine.isHeavyRow(key, on: day) { x["m"] = .number(1) }
            x["u"] = .string(c.unit)
            lw[key] = .object(x); D["lw"] = .object(lw); putDay(day, D)
        case .setBenchmark(let cn, let k, let v):
            var d = documents["bench"]?.objectValue ?? [:]
            var col = (d[cn]?.isTruthy ?? false) ? (d[cn]?.objectValue ?? [:]) : [:]
            switch v { case .number(let n): col[k] = n.map { .number($0) } ?? .string(""); case .text(let s): col[k] = .string(s) }
            d[cn] = .object(col); documents["bench"] = .object(d)
        case .setSetting(let k, let v):
            putSettings([k: k == "pyr" ? .number(JSONValue.string(v).jsNumber) : .string(v)])
        case .setBodyweight(let n):
            if n > 0 && n <= 10_000 { putSettings(["bw": .number(n), "bwu": .string(c.unit)]) }
        case .setNote(let text, let day):
            var D = editableDay(day); D["note"] = .string(text); putDay(day, D)
        case .markDone(let k, let day):
            setTick(k, on: day)
        }
    }
}
