import Foundation

/// A button offered under a check-in suggestion. `action` mirrors the web app's `data-a`:
/// "easyw" (toggle easy week `value`), "thuswap" (toggle Thursday swap `value` on `day`),
/// "hs" (change hinge stage by `value`), or "link" (`href`).
public struct CheckInButton: Hashable, Sendable, Codable {
    public var label: String
    public var action: String
    public var day: String?
    public var value: String?
    public var href: String?
    public var primary: Bool
}

/// One "What changes next week" entry.
public struct CheckInSuggestion: Hashable, Sendable, Codable {
    public var title: String
    public var detail: String
    public var buttons: [CheckInButton]
}

/// Left/right asymmetry or benchmark delta display.
public struct BenchmarkDelta: Hashable, Sendable, Codable {
    public var text: String
    /// false when the value went down (the web app greys it).
    public var improved: Bool
}

extension PlanEngine {

    /// The automatic actions (tripwires) from a week's check-in: low scores two weeks running, and low energy/back this week.
    /// `monday` is the Monday of the week being rated.
    public func checkInSuggestions(forWeekOf monday: Day) -> [CheckInSuggestion] {
        let r = data.checkIn(weekOf: monday), prev = data.checkIn(weekOf: monday.adding(days: -7))
        let nm = monday.adding(days: 7), nthu = monday.adding(days: 10)
        func tsb(_ v: String, _ l: String) -> CheckInButton {
            let on = data.dayDoc(nthu).raw["sw"]?["thu"]?.stringValue == v
            let label = on ? "Next Thursday is set (\(Content.swapLabels[v]!.lowercased())). Undo" : l
            return CheckInButton(label: label, action: "thuswap", day: nthu.iso, value: v, href: nil, primary: !on)
        }
        var acts: [CheckInSuggestion] = []
        for q in Content.checkInQuestions {
            guard let a = r.rating(q.key), a <= 2, let b = prev.rating(q.key), b <= 2 else { continue }
            var btns: [CheckInButton] = []
            switch q.key {
            case "en":
                btns = [CheckInButton(label: config.easyWeeks.contains(nm.iso) ? "Next week is easy (undo)" : "Make next week easy", action: "easyw", day: nil, value: nm.iso, href: nil, primary: true)]
            case "sl": btns = [tsb("easy", "Make next Thursday easy")]
            case "hk": btns = [tsb("energy", "Ease off next Thursday")]
            case "bk":
                btns = [CheckInButton(label: "Drop one hinge stage", action: "hs", day: nil, value: "-1", href: nil, primary: true),
                        CheckInButton(label: "Back care", action: "link", day: nil, value: nil, href: "#back", primary: false)]
            case "mo": btns = [CheckInButton(label: "Where to go outside", action: "link", day: nil, value: nil, href: "#guide", primary: false)]
            default: break
            }
            acts.append(CheckInSuggestion(title: "\(q.name): 2 or below two weeks running.", detail: q.action, buttons: btns))
        }
        let en = r.rating("en"), bk = r.rating("bk")
        if (en != nil && en! <= 2) || (bk != nil && bk! <= 2) {
            acts.append(CheckInSuggestion(title: "Energy or back comfort at 2 or below this week.", detail: "Swap a hard day for an easy one.",
                                          buttons: [tsb("easy", "Make next Thursday easy")]))
        }
        return acts
    }

    /// Left/right asymmetry warnings for the benchmark columns w0, w8, w12.
    public func benchmarkSymmetryNotes() -> [String] {
        let B = data.benchmarks
        var notes: [String] = []
        for cn in ["w0", "w8", "w12"] {
            let x = B[cn] ?? [:]
            func chk(_ l: String, _ r: String, _ lim: Double, _ n: String) {
                let a = x[l]?.jsNumber ?? .nan, b = x[r]?.jsNumber ?? .nan
                if a > 0 && b > 0 {
                    let d = abs(a - b) / max(a, b) * 100
                    if d > lim { notes.append("\(cn.uppercased()): \(n) left and right differ by \(jsNum(jsRound(d)))%; aim for within \(lim == 20 ? "about 20%" : "5–10%").") }
                }
            }
            chk("bl", "br", 20, "balance")
            chk("sl", "sr", 10, "side plank")
        }
        return notes
    }

    /// Change from the Week 0 value to column `cn` ("w8" / "w12") for a benchmark key, when both exist.
    public func benchmarkDelta(_ k: String, column cn: String) -> BenchmarkDelta? {
        let B = data.benchmarks
        func present(_ v: JSONValue?) -> Bool { guard let v = v, !v.isNull else { return false }; if case .string(let s) = v, s.isEmpty { return false }; return true }
        guard present(B["w0"]?[k]), present(B[cn]?[k]) else { return nil }
        let a = B["w0"]![k]!.jsNumber, b = B[cn]![k]!.jsNumber
        if a.isNaN || b.isNaN { return nil }
        return BenchmarkDelta(text: (b - a >= 0 ? "+" : "") + jsNum(jsRound((b - a) * 10) / 10), improved: b >= a)
    }
}
