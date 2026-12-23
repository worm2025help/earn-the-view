import SwiftUI

/// Pointer hover and keyboard focus for a row that is a button (07 §6): a quiet fill under the pointer and a 2 pt ring
/// when the keyboard is on it. No `.focusable()`: the button is already the focus stop, and a second one would not press it.
struct MacRowStates: ViewModifier {
    var radius: CGFloat
    /// Off where the row already draws its own hover fill (the sidebar).
    var hoverFill: Bool
    @FocusState private var focused: Bool
    @State private var hovering = false

    init(radius: CGFloat = Radius.field, hoverFill: Bool = true) {
        self.radius = radius
        self.hoverFill = hoverFill
    }

    func body(content: Self.Content) -> some View {
        content
            .focused($focused)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(hoverFill && hovering ? Color.etv.elevatedSurface.opacity(0.6) : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(focused ? Color.etv.focusRing : Color.clear, lineWidth: 2)
                .allowsHitTesting(false))
            .onHover { hovering = $0 }
    }
}
