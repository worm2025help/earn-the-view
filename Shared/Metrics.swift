import SwiftUI

/// Layout numbers that differ between the Mac window and the iPhone screen.
/// `isPhone` is a compile-time constant, but both layouts are always compiled (no `#if` in the views),
/// so a layout mistake shows up in either target's build.
enum Metrics {
    #if os(iOS)
    static let isPhone = true
    #else
    static let isPhone = false
    #endif

    /// Padding around a screen's content column.
    static var pagePadding: CGFloat { isPhone ? 10 : 20 }
    /// Padding inside a card.
    static var cardPadding: CGFloat { isPhone ? 12 : 16 }
    /// Padding inside the coloured band at the top of a screen.
    static var bandPadding: CGFloat { isPhone ? 14 : 20 }
    /// Width of a GIF beside an exercise row.
    static var rowGIFWidth: CGFloat { isPhone ? 100 : 120 }
    /// Width of a GIF beside a step.
    static var stepGIFWidth: CGFloat { isPhone ? 64 : 78 }
    /// The text size of the big timer digits.
    static var timerDigits: CGFloat { isPhone ? 36 : 44 }
}

/// Buttons that sit side by side when they fit and stack when they don't (a phone is narrow).
struct ButtonRow<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { content() }
            VStack(alignment: .leading, spacing: 8) { content() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    /// A decimal keypad on iPhone; nothing on the Mac.
    func decimalKeyboard() -> some View {
        #if os(iOS)
        return self.keyboardType(.decimalPad)
        #else
        return self
        #endif
    }

    /// A half-height, pull-up sheet on iPhone; unchanged on the Mac.
    func halfHeightSheet() -> some View {
        #if os(iOS)
        return self.presentationDetents([.medium, .large])
        #else
        return self
        #endif
    }

    /// Scrolling a screen drags the keyboard away (iPhone only).
    func dismissKeyboardOnScroll() -> some View {
        #if os(iOS)
        return self.scrollDismissesKeyboard(.interactively)
        #else
        return self
        #endif
    }
}
