import Foundation

// "Same as last time": ticking a lift without typing a weight records last session's weight, so the history keeps growing
// and the progression hint ("Two easy sessions in a row: add 5 lb") has something to read.
// This lives next to `AppCore.apply`, not inside `AppData.apply`, so the web-app parity of the plain actions is untouched.

extension PlanEngine {

    /// (session, item) for a tick key "<sessionId>:<itemId>" on a day, if the plan has it.
    func itemForTick(_ key: String, on day: Day) -> (session: Session, item: PlanItem)? {
        guard let colon = key.firstIndex(of: ":") else { return nil }
        let sid = String(key[key.startIndex..<colon]), iid = String(key[key.index(after: colon)...])
        let pl = plan(for: day)
        guard let s = (pl.morning + pl.evening).first(where: { $0.id == sid }), let i = s.items.first(where: { $0.id == iid }) else { return nil }
        return (s, i)
    }

    /// The weight to record for a lift when its item is ticked: last session's weight (in the current unit), but only when the weight box is empty.
    public func carriedWeight(forLift lift: String, on day: Day) -> Double? {
        let h = liftHint(lift, on: day)
        guard h.currentWeightText.isEmpty else { return nil }
        return h.lastWeight
    }

    /// The lifts (and the weights to save for them) that applying `action` would tick ON while their weight box is empty.
    public func carriedWeights(for action: UserAction) -> [(lift: String, weight: Double, day: Day)] {
        var out: [(lift: String, weight: Double, day: Day)] = []
        func consider(_ lift: String?, _ day: Day) {
            guard let lift = lift, !out.contains(where: { $0.lift == lift && $0.day == day }),
                  let w = carriedWeight(forLift: lift, on: day) else { return }
            out.append((lift, w, day))
        }
        switch action {
        case .toggleTick(let key, let day):
            if !data.dayDoc(day).isTicked(key), let hit = itemForTick(key, on: day) { consider(hit.item.lift, day) }
        case .toggleAll(let sid, let day):
            guard let s = plan(for: day).morning.first(where: { $0.id == sid }) else { return [] }
            let doc = data.dayDoc(day)
            guard !s.items.allSatisfy({ doc.isTicked(sid + ":" + $0.id) }) else { return [] }     // this press un-ticks everything
            for i in s.items where !doc.isTicked(sid + ":" + i.id) { consider(i.lift, day) }
        default: break
        }
        return out
    }

    /// True when ticking this item ON should start the 90 s rest: the second lift of a pair (A2, B2) in a session that has a rest timer.
    /// Un-ticking never starts it.
    public func startsRest(afterTicking key: String, on day: Day) -> Bool {
        guard !data.dayDoc(day).isTicked(key), let hit = itemForTick(key, on: day) else { return false }
        return hit.session.hasRestTimer && hit.item.lift != nil && (hit.item.label?.hasSuffix("2") ?? false)
    }

    /// The weight the progression rule suggests next (last weight plus one step) when the hint says to add weight, else nil.
    public func suggestedWeight(forLift lift: String, on day: Day) -> Double? {
        let L = lastLifts(lift, before: day)
        guard let a = L.first, let l0 = convertedWeight(a) else { return nil }
        let earned = (a.allThreeHit8 && a.feltEasy) || (L.count == 2 && L[0].feltEasy && L[1].feltEasy)
        guard earned else { return nil }
        return l0 + (config.unit == "kg" ? 2.5 : 5)
    }
}
