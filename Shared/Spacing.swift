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

/// The motion table (04 section 6.1). Every user is given the Reduce Motion variant through `resolved` or `fade`.
enum Motion {
    static let tick = Animation.spring(response: 0.28, dampingFraction: 0.72)      // tick on / off
    static let press = Animation.spring(response: 0.25, dampingFraction: 0.6)      // press scale 0.92
    static let expand = Animation.easeOut(duration: 0.22)                          // row details, "Read the rules" (opacity 150 ms)
    static let slide = Animation.easeInOut(duration: 0.28)                         // day change, sun glide
    static let timerStart = Animation.easeOut(duration: 0.28)                      // dock slides up
    static let timerEnd = Animation.easeOut(duration: 0.32)                        // dock collapses
    static let phase = Animation.easeInOut(duration: 0.25)                         // ring colour swap
    static let settle = Animation.easeOut(duration: 0.6)                           // sun reaches the right edge
    static let summary = Animation.easeOut(duration: 0.3)                          // day summary fades up
    static let ring = Animation.easeOut(duration: 0.4)                             // progress ring
    static let fade = Animation.easeInOut(duration: 0.15)                          // Reduce Motion cross-fade
    static let slideDistance: CGFloat = 28

    /// nil when Reduce Motion is on (state changes are then instant).
    static func resolved(_ a: Animation, reduceMotion: Bool) -> Animation? { reduceMotion ? nil : a }
    /// The animation, or a 150 ms cross-fade when Reduce Motion is on.
    static func orFade(_ a: Animation, reduceMotion: Bool) -> Animation { reduceMotion ? fade : a }
}

/// Day change: the content slides in 28 pt from the side of the tap (cross-fade with Reduce Motion).
private struct DaySlide: ViewModifier {
    let key: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var last: String
    @State private var dx: CGFloat = 0
    @State private var opacity: Double = 1

    init(key: String) { self.key = key; _last = State(initialValue: key) }

    func body(content: Self.Content) -> some View {
        content
            .offset(x: dx)
            .opacity(opacity)
            .onChange(of: key) { new in
                let forward = new > last
                last = new
                var t = Transaction(); t.disablesAnimations = true
                withTransaction(t) { dx = reduceMotion ? 0 : (forward ? Motion.slideDistance : -Motion.slideDistance); opacity = 0 }
                DispatchQueue.main.async {
                    withAnimation(Motion.orFade(Motion.slide, reduceMotion: reduceMotion)) { dx = 0; opacity = 1 }
                }
            }
    }
}

/// Add / expand with Reduce Motion: the layout changes at once and what was revealed fades in over 150 ms.
/// With motion on this does nothing; `Motion.expand` animates the change.
private struct ExpandFade: ViewModifier {
    let open: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Self.Content) -> some View {
        if reduceMotion {
            content.modifier(FadeIn(active: open)).id(open)       // new identity when `open` flips
        } else {
            content
        }
    }
}

private struct FadeIn: ViewModifier {
    let active: Bool
    @State private var shown = false

    func body(content: Self.Content) -> some View {
        content
            .opacity(active && !shown ? 0 : 1)
            .onAppear { withAnimation(Motion.fade) { shown = true } }
    }
}

extension View {
    /// Apply to content that a disclosure reveals; `open` is the disclosure's state.
    func expandFade(_ open: Bool) -> some View { modifier(ExpandFade(open: open)) }

    /// Apply to the day's content; `key` is the ISO date so the direction follows the order of days.
    func daySlide(_ key: String) -> some View { modifier(DaySlide(key: key)) }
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
