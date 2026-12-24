import SwiftUI
import EarnTheViewCore

/// One checklist line of the day being viewed, with the session it belongs to.
struct NowItem {
    let session: Session
    let item: PlanItem
    var key: String { session.id + ":" + item.id }
}

/// What the menu commands, the Now panel and the Session window do to "the next item".
/// All of it goes through `AppModel.act`, so the core stays the single place that changes data.
extension AppModel {
    var nowItems: [NowItem] {
        let plan = engine.plan(for: viewing)
        return (plan.morning + plan.evening).flatMap { s in s.items.map { NowItem(session: s, item: $0) } }
    }

    /// The first item of the viewed day that is not ticked yet.
    var nextItem: NowItem? {
        let doc = data.dayDoc(viewing)
        return nowItems.first { !doc.isTicked($0.key) }
    }

    /// The row picked on Today, if any.
    var selectedItem: NowItem? { nowItems.first { $0.key == selectedKey } }

    var autoRestOn: Bool { (UserDefaults.standard.object(forKey: "etv.autoRest") as? Bool) ?? true }

    /// Ticks the next item (and starts the rest after the second lift of a pair, like a tap on the tick does).
    func tickNext() {
        guard let n = nextItem else { return }
        let day = viewing
        let startsRest = autoRestOn && engine.startsRest(afterTicking: n.key, on: day)
        act(.toggleTick(key: n.key, day: day))
        if startsRest { startTimer(TimerSpec.rest(day: day)) }
    }

    /// The lift the keyboard acts on: `picked` if it is a lift, else the next item that has a weight box, else the last one of the day.
    private func liftTarget(_ picked: NowItem?) -> PlanItem? {
        if let p = picked, p.item.lift != nil { return p.item }
        if let n = nextItem, n.item.lift != nil { return n.item }
        let doc = data.dayDoc(viewing)
        return nowItems.first { $0.item.lift != nil && !doc.isTicked($0.key) }?.item ?? nowItems.last { $0.item.lift != nil }?.item
    }

    /// Weight up or down by one step (5 lb or 2.5 kg), the same arithmetic as the stepper.
    func bumpWeight(up: Bool, picked: NowItem? = nil) {
        guard let lift = liftTarget(picked)?.lift else { return }
        let hint = engine.liftHint(lift, on: viewing)
        let step: Double = hint.unit == "kg" ? 2.5 : 5
        let typed = Double(hint.currentWeightText.replacingOccurrences(of: ",", with: "."))
        let current: Double? = typed ?? hint.lastWeight
        let value = up ? (current ?? 0) + step : max(0, (current ?? step) - step)
        act(.setLiftWeight(lift: lift, weight: value, day: viewing))
    }

    func toggleFeltEasy(picked: NowItem? = nil) {
        guard let lift = liftTarget(picked)?.lift else { return }
        act(.toggleLiftEasy(lift: lift, day: viewing))
    }

    /// Moves the picked row up or down the day's list, starting from the next item.
    func moveSelection(by step: Int) {
        let keys = nowItems.map(\.key)
        guard let from = keys.firstIndex(of: selectedKey ?? nextItem?.key ?? keys.first ?? "") else { return }
        selectedKey = keys[max(0, min(keys.count - 1, from + step))]
    }

    func startRest() { startTimer(TimerSpec.rest(day: viewing)) }

    func toggleEasyWeekOfViewing() {
        act(.toggleEasyWeek(monday: engine.weekScreen(containing: viewing).monday))
    }
}
