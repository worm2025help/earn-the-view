import SwiftUI

// Barlow Condensed for display and numerals, Barlow for reading text. Every style scales with Dynamic Type (`relativeTo`);
// without the bundled fonts each falls back to the system font.

enum ETVTextStyle {
    case largeTitle, title1, title2, title3
    case itemName, dose, body, callout, subhead, footnote, caption
    case numeralL, numeralM

    fileprivate var spec: (font: Font, tracking: CGFloat, lineSpacing: CGFloat) {
        switch self {
        case .largeTitle: return (Self.cond("BarlowCondensed-Bold", 40, .largeTitle, .bold), 0, -6)
        case .title1:     return (Self.cond("BarlowCondensed-Bold", 30, .title, .bold), 0, -4)
        case .title2:     return (Self.cond("BarlowCondensed-Bold", 26, .title2, .bold), 0, -3)
        case .title3:     return (Self.cond("BarlowCondensed-SemiBold", 22, .title3, .semibold), 0, 0)
        case .itemName:   return (Self.text("Barlow-SemiBold", 20, .headline, .semibold), 0, 2)
        case .dose:       return (Self.cond("BarlowCondensed-SemiBold", 22, .title3, .semibold).monospacedDigit(), 0.2, 0)
        case .body:       return (Self.text("Barlow-Regular", 17, .body, .regular), 0, 4)
        case .callout:    return (Self.text("Barlow-Regular", 16, .callout, .regular), 0, 3)
        case .subhead:    return (Self.text("Barlow-Medium", 15, .subheadline, .medium), 0, 2)
        case .footnote:   return (Self.text("Barlow-Regular", 14, .footnote, .regular), 0, 2)
        case .caption:    return (Self.text("Barlow-Medium", 13, .caption, .medium), 0, 1)
        case .numeralL:   return (Self.cond("BarlowCondensed-Bold", 34, .title, .bold).monospacedDigit(), 0, 0)
        case .numeralM:   return (Self.cond("BarlowCondensed-SemiBold", 24, .title2, .semibold).monospacedDigit(), 0, 0)
        }
    }

    private static func cond(_ name: String, _ size: CGFloat, _ rel: Font.TextStyle, _ w: Font.Weight) -> Font {
        Fonts.has(name) ? Font.custom(name, size: size, relativeTo: rel) : Font.system(size: size, weight: w)
    }
    private static func text(_ name: String, _ size: CGFloat, _ rel: Font.TextStyle, _ w: Font.Weight) -> Font {
        Fonts.has(name) ? Font.custom(name, size: size, relativeTo: rel) : Font.system(size: size, weight: w)
    }
}

extension View {
    /// `Text("Overhead press").etv(.itemName)`.
    func etv(_ s: ETVTextStyle) -> some View {
        let st = s.spec
        return self.font(st.font).tracking(st.tracking).lineSpacing(st.lineSpacing)
    }
}

extension String {
    /// "A · B · C" -> "A, B, C". Core strings come from the web app's wording; the app shows them as plain sentences.
    var withoutDots: String { replacingOccurrences(of: " · ", with: ", ") }
}
