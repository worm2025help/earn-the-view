import Foundation
#if canImport(ActivityKit)
import ActivityKit

/// What the Lock Screen / Dynamic Island shows for a running timer. Compiled into the iPhone app (which starts, updates and
/// ends the activity) and into the Live Activity extension (which draws it). Nothing is shared through an App Group:
/// the whole state travels inside ActivityKit.
@available(iOS 16.1, *)
struct TimerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// "Rest", "Hold", "Walk" ...
        var phase: String
        /// "Next: A2 Chest-supported row" (may be empty)
        var next: String
        /// Phase kind from the core: "rest", "work", "walk" ...
        var kind: String
        /// Wall-clock start and end of what is left of the phase; the system counts between them, so no per-second updates.
        var start: Date
        var end: Date
        var isRunning: Bool
        /// Shown instead of the counting digits while paused.
        var pausedText: String
    }

    /// The timer's label, e.g. "Rest" or "Plank".
    var title: String
}
#endif
