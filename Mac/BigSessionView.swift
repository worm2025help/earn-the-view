import SwiftUI
import EarnTheViewCore

/// The Session window for a big screen: the next item in huge type, keyboard first.
/// Space ticks the next item, ↑ / ↓ change the weight, E is Felt easy, R starts the rest (no text fields here, so plain keys are safe).
@MainActor
struct BigSessionView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            if let n = model.nextItem {
                if let lab = n.item.label, !lab.isEmpty { Text(lab).font(Fonts.display(48, .bold)).foregroundColor(Color.etv.accent) }
                Text(InlineMarkup.plainText(n.item.name)).font(Fonts.display(72, .bold)).foregroundColor(Color.etv.textPrimary).minimumScaleFactor(0.5)
                    .accessibilityAddTraits(.isHeader)
                Text(InlineMarkup.plainText(n.item.dose)).font(Fonts.display(84, .semibold)).foregroundColor(Color.etv.accent).minimumScaleFactor(0.5)
                if let lift = n.item.lift {
                    let hint = model.engine.liftHint(lift, on: model.viewing)
                    let w = Double(hint.currentWeightText.replacingOccurrences(of: ",", with: ".")) ?? hint.lastWeight
                    Text(w.map { "\(plainNumber($0)) \(hint.unit)" } ?? "No weight yet").font(Fonts.display(56, .semibold)).foregroundColor(Color.etv.textPrimary)
                }
                if let cue = n.item.cue, !cue.isEmpty {
                    Text(InlineMarkup.plainText(cue)).etv(.body).foregroundColor(Color.etv.textSecondary)
                }
            } else {
                Text(model.nowItems.isEmpty ? "Nothing planned today." : "Done for the day.").font(Fonts.display(72, .bold)).foregroundColor(Color.etv.textPrimary)
            }
            BigTimer(bar: model.timerBar)
            Spacer(minLength: 0)
            HStack(spacing: Space.l) {
                key("Done", "Space") { model.tickNext() }.keyboardShortcut(.space, modifiers: [])
                key("Heavier", "↑") { model.bumpWeight(up: true) }.keyboardShortcut(.upArrow, modifiers: [])
                key("Lighter", "↓") { model.bumpWeight(up: false) }.keyboardShortcut(.downArrow, modifiers: [])
                key("Felt easy", "E") { model.toggleFeltEasy() }.keyboardShortcut("e", modifiers: [])
                key("Rest", "R") { model.startRest() }.keyboardShortcut("r", modifiers: [])
            }
        }
        .padding(40)
        .frame(minWidth: 720, maxWidth: .infinity, minHeight: 480, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.etv.background)
        .accessibilityIdentifier("session-window")
    }

    private func key(_ title: String, _ hint: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("\(title) (\(hint))").etv(.itemName).foregroundColor(Color.etv.onAccent)
                .padding(.horizontal, Space.l).frame(minHeight: Tap.minimum)
                .background(Capsule().fill(Color.etv.accent))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct BigTimer: View {
    @ObservedObject var bar: TimerBarModel
    var body: some View {
        if let d = bar.display {
            VStack(alignment: .leading, spacing: 0) {
                Text(d.phase).etv(.title3).foregroundColor(Color.etv.textSecondary)
                Text(d.time).font(Fonts.digits(120)).foregroundColor(Color.etv.textPrimary)
                    .accessibilityLabel("\(d.phase), \(d.time) left")
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
    }
}
