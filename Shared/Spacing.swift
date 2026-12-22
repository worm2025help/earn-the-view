import SwiftUI
import EarnTheViewCore
#if os(iOS)
import UIKit
#endif

/// 4-pt grid.
enum Space {
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 24
    /// Gap above and below a row of the same session.
    static let rowInset: CGFloat = 14
    /// Screen margin: 16 on iPhone, 20 on the Mac.
    static var margin: CGFloat { Metrics.isPhone ? 16 : 20 }
}

enum Radius {
    static let tag: CGFloat = 6
    static let field: CGFloat = 10
    static let tick: CGFloat = 12
    static let card: CGFloat = 16
    static let media: CGFloat = 12
}

/// Hit areas in points. Apple's floor is 44.
enum Tap {
    static let minimum: CGFloat = 44
    static let tick: CGFloat = 56            // the tick is drawn at 44 and hit at 56 x 56
    static let tickDrawn: CGFloat = 44
    static let stepper: CGFloat = 48
}

enum Motion {
    static let tick = Animation.spring(response: 0.28, dampingFraction: 0.72)
    static let expand = Animation.easeOut(duration: 0.22)
    static let slide = Animation.easeInOut(duration: 0.28)

    /// nil when Reduce Motion is on (state changes are then instant).
    static func resolved(_ a: Animation, reduceMotion: Bool) -> Animation? { reduceMotion ? nil : a }
}

/// Haptics on iPhone; no-ops on the Mac.
@MainActor
enum Haptics {
    /// The Setup switch (`etv.haptics`, on unless turned off).
    nonisolated static var enabled: Bool { UserDefaults.standard.object(forKey: "etv.haptics") as? Bool ?? true }

    /// Ticking on is a firm tap, ticking off a soft one.
    static func tick(on: Bool) {
        #if os(iOS)
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: on ? .medium : .soft).impactOccurred()
        #endif
    }
    static func step() {
        #if os(iOS)
        guard enabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }
    static func timerStart() {
        #if os(iOS)
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        #endif
    }

    /// Pain light = red selected, and any other "careful" moment.
    static func warning() {
        #if os(iOS)
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #endif
    }
    /// An error or a refused action.
    static func error() {
        #if os(iOS)
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        #endif
    }

    /// A timer cue (04, section 6.2): one pattern per meaning.
    static func play(_ cue: HapticCue) {
        #if os(iOS)
        guard enabled else { return }
        switch cue {
        case .start: UIImpactFeedbackGenerator(style: .rigid).impactOccurred()         // timer start
        case .click: UISelectionFeedbackGenerator().selectionChanged()                 // 3-2-1
        case .hardPhase: UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .stop:                                                                    // easy / walk / rest begins: soft x2
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            after(0.08) { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
        case .restDone: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .notification, .dayComplete: finished()                                   // whole timer / day done
        }
        #endif
    }

    /// The cues for a batch of timer events.
    static func play(_ events: [TimerEvent], spec: TimerSpec?) {
        #if os(iOS)
        let cues = spec.map { HapticCue.cues(for: events, spec: $0) } ?? events.compactMap(HapticCue.init(event:))
        for cue in cues { play(cue) }
        #endif
    }

    /// The last item of the day was ticked.
    static func dayComplete() { play(.dayComplete) }

    #if os(iOS)
    /// Success, then a light tap 180 ms later.
    private static func finished() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        after(0.18) { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    }
    private static func after(_ seconds: Double, _ work: @escaping @MainActor () -> Void) {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            if enabled { work() }
        }
    }
    #endif
}
