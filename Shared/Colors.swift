import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// Semantic colour tokens (Iteration 1). Spruce and trail red are the identity; glacier blue ("achievement") is only for
// weight hints and progression moments. Every foreground/background pair below was checked for WCAG contrast in light and dark:
// text >= 4.5:1, controls and outlines that carry meaning (tickRing) >= 3:1.

struct ETVColors {
    // Surfaces
    let background        = Color(light: 0xF4F6F4, dark: 0x0B1210)
    let groupedBackground = Color(light: 0xEAEFEC, dark: 0x101916)
    let surface           = Color(light: 0xFFFFFF, dark: 0x16211D)
    let elevatedSurface   = Color(light: 0xFFFFFF, dark: 0x1E2B26)
    let separator         = Color(light: 0xCBD6D0, dark: 0x2E3E37, lightHC: 0x8A9C93, darkHC: 0x6A8077)     // hairlines only; never the sole carrier of meaning

    // Text
    let textPrimary       = Color(light: 0x13201B, dark: 0xEAF1ED, lightHC: 0x000000, darkHC: 0xFFFFFF)
    let textSecondary     = Color(light: 0x48594F, dark: 0xA9BBB3, lightHC: 0x2B3A33, darkHC: 0xCFDCD6)     // 6.9:1 on the page, 7.5:1 on a card (light)
    let textTertiary      = Color(light: 0x5A6D63, dark: 0x8A9E95, lightHC: 0x3A4A42, darkHC: 0xBFCEC7)

    // Brand and action
    let accent            = Color(light: 0xC2381B, dark: 0xFF6D4A, lightHC: 0xA32A10, darkHC: 0xFF8A6B)      // trail red: the primary action, links, the running timer
    let onAccent          = Color(light: 0xFFFFFF, dark: 0x1A0B06)      // label on an accent fill (5.4:1 / 6.9:1)
    let accentTint        = Color(light: 0xFBEBE5, dark: 0x2B1C17)      // the soft pill behind accent text (4.7:1 in light)
    let spruce            = Color(hex: 0x1C392F)
    let sage              = Color(hex: 0xA6C1B6)
    let bandText          = Color(hex: 0xEEF4F1)
    let bandSecondary     = Color(hex: 0xC5D8CF)
    let accentOnBand      = Color(hex: 0xFF7A57)

    // Status
    let success           = Color(light: 0x1B7443, dark: 0x45C47F)
    let onSuccess         = Color(light: 0xFFFFFF, dark: 0x0B1210)
    let achievement       = Color(light: 0x0B6A93, dark: 0x7CD1F0)      // glacier blue, used sparingly
    let warning           = Color(light: 0x8A5200, dark: 0xF29E38)
    let onWarning         = Color(light: 0xFFFFFF, dark: 0x0B1210)
    let destructive       = Color(light: 0xB0003A, dark: 0xFF7A86)
    let onDestructive     = Color(light: 0xFFFFFF, dark: 0x0B1210)
    let tickRing          = Color(light: 0x66796F, dark: 0x7A8F86, lightHC: 0x3F5248, darkHC: 0xA8BCB3)      // empty tick and control outlines: 4.6:1 on cards (the old ring was 2.5:1)

    // Charts and focus (Iteration 3). The trend line is the interpretation; raw points use textTertiary.
    let chartTrend        = Color(light: 0x1C392F, dark: 0xA6C1B6)      // 12.5:1 light, 8.6:1 dark on surface
    let focusRing         = Color(light: 0x0A5FD0, dark: 0x9CC9FF)

    // Matting behind the exercise pictures (they are baked on cream)
    let gifMat            = Color(light: 0xF6F2EB, dark: 0xD9D5CC)
}

extension Color {
    /// `Color.etv.surface`, `Color.etv.accent`, ...
    static let etv = ETVColors()
}

/// The kinds of session. Colour is a secondary cue: it always comes with the glyph and the session title.
enum SessionKind {
    case mobility, gym, run, intervals, hike, evening

    init(sessionID: String) {
        switch sessionID {
        case "gym": self = .gym
        case "run", "runw": self = .run
        case "thu": self = .intervals
        case "hike": self = .hike
        case "vest", "yoga", "yogaf": self = .evening
        default: self = .mobility
        }
    }

    var color: Color {
        switch self {
        case .mobility:  return Color(light: 0x0E7C74, dark: 0x4DB6AC)
        case .gym:       return Color(light: 0x8A4FD0, dark: 0xB9A3F5)
        case .run:       return Color(light: 0xB5481A, dark: 0xFF9B6B)
        case .intervals: return Color(light: 0xC2185B, dark: 0xFF6B8E)
        case .hike:      return Color(light: 0x4E7A12, dark: 0xA3D65C)
        case .evening:   return Color(light: 0x1F3FA0, dark: 0x6C8CF0)
        }
    }

    /// SF Symbols that exist on iOS 16 / macOS 13.
    var symbol: String {
        switch self {
        case .mobility: return "figure.cooldown"
        case .gym: return "dumbbell.fill"
        case .run: return "figure.run"
        case .intervals: return "bolt.fill"
        case .hike: return "mountain.2.fill"
        case .evening: return "moon.stars.fill"
        }
    }
}

// MARK: Increase Contrast (Settings > Accessibility > Display & Text Size / Display > Increase Contrast)

extension Color {
    /// Like `init(light:dark:)`, with stronger values used when the system's Increase Contrast is on.
    init(light: UInt32, dark: UInt32, lightHC: UInt32, darkHC: UInt32) {
        #if os(macOS)
        self.init(nsColor: NSColor(name: nil) { appearance in
            let match = appearance.bestMatch(from: [.aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua])
            let isDark = match == .darkAqua || match == .accessibilityHighContrastDarkAqua
            let hc = match == .accessibilityHighContrastAqua || match == .accessibilityHighContrastDarkAqua
            let h = hc ? (isDark ? darkHC : lightHC) : (isDark ? dark : light)
            return NSColor(srgbRed: CGFloat((h >> 16) & 0xFF) / 255, green: CGFloat((h >> 8) & 0xFF) / 255, blue: CGFloat(h & 0xFF) / 255, alpha: 1)
        })
        #else
        self.init(uiColor: UIColor { trait in
            let isDark = trait.userInterfaceStyle == .dark
            let hc = trait.accessibilityContrast == .high
            let h = hc ? (isDark ? darkHC : lightHC) : (isDark ? dark : light)
            return UIColor(red: CGFloat((h >> 16) & 0xFF) / 255, green: CGFloat((h >> 8) & 0xFF) / 255, blue: CGFloat(h & 0xFF) / 255, alpha: 1)
        })
        #endif
    }
}
