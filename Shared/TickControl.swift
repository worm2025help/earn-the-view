import SwiftUI

/// A rounded SQUARE on purpose: squares are things you tick, circles in this app are progress rings.
/// Drawn 44 pt, hit area 56 x 56. Done = filled green with a check mark (shape and fill, not colour alone).
/// The empty outline is `tickRing` (4.6:1 on a card in light, 4.8:1 in dark; the old ring was 2.5:1).
struct TickControl: View {
    let isOn: Bool
    let label: String
    var identifier: String? = nil
    /// Mac rows: drawn 28 pt with a 36 pt hit area (a pointer, not a thumb).
    var compact = false
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false

    private var drawn: CGFloat { compact ? 28 : Tap.tickDrawn }
    private var hit: CGFloat { compact ? 36 : Tap.tick }
    private var radius: CGFloat { compact ? 8 : Radius.tick }

    var body: some View {
        Button {
            Haptics.tick(on: !isOn)
            action()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(isOn ? Color.etv.success : Color.clear)
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(isOn ? Color.etv.success : (hovering ? Color.etv.accent : Color.etv.tickRing), lineWidth: compact ? 2 : 2.5)
                Image(systemName: "checkmark")
                    .font(.system(size: compact ? 14 : 22, weight: .heavy))
                    .foregroundColor(Color.etv.onSuccess)
                    .scaleEffect(isOn ? 1 : 0.4)
                    .opacity(isOn ? 1 : 0)
            }
            .frame(width: drawn, height: drawn)
            .frame(width: hit, height: hit)
            .contentShape(Rectangle())
            .animation(Motion.resolved(Motion.tick, reduceMotion: reduceMotion), value: isOn)
        }
        .buttonStyle(TickPressStyle(reduceMotion: reduceMotion))
        #if os(macOS)
        .onHover { hovering = $0 }
        .modifier(MacRowStates(radius: radius, hoverFill: false))
        #endif
        .accessibilityIdentifier(identifier ?? "tick-" + label)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "done" : "not done")
        .accessibilityHint(isOn ? "Double tap to mark not done" : "Double tap to mark done")
    }
}
