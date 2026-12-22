import Foundation
import EarnTheViewCore
#if os(iOS) && canImport(ActivityKit)
import ActivityKit
#endif

/// Starts, updates and ends the Lock Screen / Dynamic Island Live Activity that mirrors the running timer.
/// Local only (no push, no App Group, no entitlement). A no-op on the Mac and below iOS 16.2, and whenever the user
/// has switched Live Activities off. Called from `AppModel` whenever the timer's visible state may have changed.
@MainActor
enum TimerLiveActivity {
    #if os(iOS) && canImport(ActivityKit)
    private static var current: Any?          // Activity<TimerActivityAttributes>, type-erased so the property needs no availability
    private static var lastStateBox: Any?   // TimerActivityAttributes.ContentState, type-erased for the same reason
    #endif

    static func sync(_ timer: SessionTimer?) {
        #if os(iOS) && canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }
        guard let t = timer else { end(); return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let now = Date()
        let secs = t.remainingSeconds
        let state = TimerActivityAttributes.ContentState(
            phase: t.spec.isRest ? "Rest" : t.phase.name, next: t.nextLabel, kind: t.kind,
            start: now, end: now.addingTimeInterval(Double(secs)), isRunning: t.isRunning, pausedText: t.remainingText)
        if let last = lastStateBox as? TimerActivityAttributes.ContentState, current != nil, last.phase == state.phase, last.next == state.next, last.kind == state.kind,
           last.isRunning == state.isRunning, last.pausedText == state.pausedText || state.isRunning,
           abs(last.end.timeIntervalSince(state.end)) < 1.5 {
            return                                   // nothing visible changed: let the system keep counting
        }
        lastStateBox = state
        let content = ActivityContent(state: state, staleDate: nil)
        if let activity = current as? Activity<TimerActivityAttributes> {
            Task { await activity.update(content) }
        } else {
            current = try? Activity.request(attributes: TimerActivityAttributes(title: t.spec.label), content: content, pushType: nil)
        }
        #endif
    }

    private static func end() {
        #if os(iOS) && canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }
        let activity = current as? Activity<TimerActivityAttributes>
        current = nil; lastStateBox = nil
        if let activity = activity { Task { await activity.end(nil, dismissalPolicy: .immediate) } }
        #endif
    }
}
