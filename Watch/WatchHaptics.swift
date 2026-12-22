import WatchKit
import EarnTheViewCore

/// The wrist's haptic vocabulary (06, section 6). Haptics are the Watch's main channel; it plays no sounds.
/// "Act now" patterns (`.notification`, `.directionUp`) mean nothing else.
@MainActor
enum WatchHaptics {
    /// Ticking on: the lightest tap, so it never blends with timer cues.
    static func tickOn() { buzz(.click) }
    /// Un-ticking feels different from ticking.
    static func tickOff() { buzz(.directionDown) }

    /// Changes were not delivered to the phone after 10 s (queued): once per session, never a sound.
    static func syncRetry() { buzz(.retry) }

    static func play(_ cue: HapticCue) {
        switch cue {
        case .start: buzz(.start)
        case .stop: buzz(.stop)                    // easy / walk phase begins: falling
        case .click: buzz(.click)                  // 3-2-1
        case .notification: buzz(.success)         // a whole timer finished
        case .restDone: buzz(.notification)        // the "go" cue after the rest
        case .dayComplete: buzz(.success)
        case .hardPhase:                           // rising: up, then start 0.3 s later
            buzz(.directionUp)
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 300_000_000)
                buzz(.start)
            }
        }
    }

    /// The cues for a batch of timer events (start, phase changes, countdown, end).
    static func play(_ events: [TimerEvent], spec: TimerSpec) {
        for cue in HapticCue.cues(for: events, spec: spec) { play(cue) }
    }

    private static func buzz(_ type: WKHapticType) { WKInterfaceDevice.current().play(type) }
}
