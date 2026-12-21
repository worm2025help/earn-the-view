import SwiftUI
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
}
