import Foundation
import EarnTheViewCore
#if os(iOS)
import UserNotifications
#endif

/// One local notification per phase end (and one for the end) of the running timer, so the rest still buzzes when the phone
/// is locked. iOS mirrors these to a paired Apple Watch while the phone is locked, so the wrist gets the tap too.
/// No notifications are shown while the app is open (no delegate: iOS then does not present them); the dock already beeps.
/// The Mac needs none of this: every call is a no-op there.
@MainActor
enum TimerNotifications {
    enum Status { case unknown, notAsked, allowed, denied }

    #if os(iOS)
    private static var scheduled: [String] = []
    private static var center: UNUserNotificationCenter { .current() }
    #endif

    /// Asks once (the system remembers the answer). Called when a timer starts and from Setup's "Allow notifications".
    static func requestPermissionIfNeeded(_ done: (@MainActor (Status) -> Void)? = nil) {
        #if os(iOS)
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            Task { @MainActor in done?(granted ? .allowed : .denied) }
        }
        #else
        done?(.unknown)
        #endif
    }

    /// What Setup shows.
    static func status(_ done: @escaping @MainActor (Status) -> Void) {
        #if os(iOS)
        center.getNotificationSettings { s in
            let st: Status
            switch s.authorizationStatus {
            case .notDetermined: st = .notAsked
            case .denied: st = .denied
            default: st = .allowed
            }
            Task { @MainActor in done(st) }
        }
        #else
        done(.unknown)
        #endif
    }

    /// Replace the pending timer notifications with ones for `timer` (none when it is nil, paused or finished).
    static func schedule(for timer: SessionTimer?) {
        #if os(iOS)
        if !scheduled.isEmpty { center.removePendingNotificationRequests(withIdentifiers: scheduled) }
        scheduled = []
        guard let t = timer else { return }
        let stamp = Int(Date().timeIntervalSince1970)
        for end in t.upcomingPhaseEnds where end.secondsFromNow >= 1 {
            let content = UNMutableNotificationContent()
            let text = message(for: end, spec: t.spec)
            content.title = text.title
            if let body = text.body { content.body = body }
            content.sound = .default
            content.threadIdentifier = "etv-timer"
            let id = "etv-timer-\(stamp)-\(end.phaseIndex)"
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: end.secondsFromNow, repeats: false)
            center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger)) { _ in }
            scheduled.append(id)
        }
        #endif
    }

    /// The timer ended in the foreground: drop anything it left in Notification Center.
    static func clearDelivered() {
        #if os(iOS)
        center.getDeliveredNotifications { list in
            let ids = list.map(\.request.identifier).filter { $0.hasPrefix("etv-timer-") }
            if !ids.isEmpty { UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ids) }
        }
        #endif
    }

    /// "Rest done. Go." / "Walk 2 of 6" + "1:00, Intervals" / "Intervals done".
    nonisolated static func message(for end: PhaseEnd, spec: TimerSpec) -> (title: String, body: String?) {
        if end.isLast {
            if spec.isRest { return ("Rest done. Go.", nil) }
            return (spec.phases.count > 1 ? "\(spec.label) done" : "\(spec.label): time", nil)
        }
        guard let next = end.next else { return (spec.label, nil) }
        return (next.name, "\(SessionTimer.format(next.seconds)), \(spec.label)")
    }
}
