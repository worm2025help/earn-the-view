import SwiftUI
import WatchKit
import EarnTheViewCore

/// Spruce and trail-red for the wrist (the watch is always dark, so these are the dark-mode tones of the web app).
/// Motion table (04 section 6.1) for the Watch, which does not compile Shared/Spacing.swift.
enum WatchMotion {
    static let tick = Animation.spring(response: 0.28, dampingFraction: 0.72)
    static let slide = Animation.easeInOut(duration: 0.28)
    static let fade = Animation.easeInOut(duration: 0.15)
}

enum WT {
    static let spruce = Color(red: 0x1c / 255, green: 0x39 / 255, blue: 0x2f / 255)
    static let spruceDeep = Color(red: 0x12 / 255, green: 0x26 / 255, blue: 0x1f / 255)
    static let sage = Color(red: 0xa6 / 255, green: 0xc1 / 255, blue: 0xb6 / 255)
    static let accent = Color(red: 1, green: 0x6d / 255, blue: 0x4a / 255)
    static let green = Color(red: 0x3f / 255, green: 0xc0 / 255, blue: 0x7a / 255)
    /// Label on an accent fill (the Done button): the dark-mode `onAccent` token.
    static let onAccent = Color(red: 0x1a / 255, green: 0x0b / 255, blue: 0x06 / 255)
    static let textPrimary = Color(red: 0xea / 255, green: 0xf1 / 255, blue: 0xed / 255)
    static let textSecondary = Color(red: 0xa9 / 255, green: 0xbb / 255, blue: 0xb3 / 255)
}

/// Glanceable sizes by case size (06, section 7): 40/41 mm, 44/45 mm, 49 mm.
enum WatchSize {
    static let bounds = WKInterfaceDevice.current().screenBounds
    /// 0 = 40/41 mm, 1 = 44/45/46 mm, 2 = 49 mm Ultra.
    static let tier: Int = bounds.width >= 205 ? 2 : (bounds.width >= 184 ? 1 : 0)
    static func pick(_ small: CGFloat, _ medium: CGFloat, _ large: CGFloat) -> CGFloat { [small, medium, large][tier] }

    static var itemName: CGFloat { pick(20, 22, 24) }
    static var dose: CGFloat { pick(24, 26, 28) }
    static var weight: CGFloat { pick(26, 28, 30) }
    static var digits: CGFloat { pick(40, 44, 50) }
    static var cue: CGFloat { pick(14, 15, 15) }
    static var caption: CGFloat { pick(13, 13, 14) }
    static var primaryButton: CGFloat { pick(56, 60, 64) }
    static var timerButton: CGFloat { pick(48, 52, 56) }
    static var ring: CGFloat { pick(92, 100, 112) }
}

extension String {
    /// "A · B · C" -> "A, B, C" (core strings keep the web app's wording; the screens show plain sentences).
    var withoutDots: String { replacingOccurrences(of: " · ", with: ", ") }
    /// "A · B" -> one part per line.
    var onLines: String { replacingOccurrences(of: " · ", with: "\n") }
}

/// An Activity-style ring with content in the middle.
struct WatchRing<Content: View>: View {
    var fraction: Double
    var size: CGFloat
    var line: CGFloat = 8
    var color: Color = WT.accent
    @ViewBuilder var content: () -> Content
    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.25), lineWidth: line)
            Circle().trim(from: 0, to: max(0.001, min(1, fraction)))
                .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
            content()
        }
        .frame(width: size, height: size)
    }
}

/// A rounded spruce card behind a list row.
struct WatchRowBackground: View {
    var highlighted = false
    var body: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous).fill(highlighted ? WT.spruce : WT.spruceDeep)
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(WT.sage.opacity(highlighted ? 0.5 : 0.18), lineWidth: 1))
    }
}
