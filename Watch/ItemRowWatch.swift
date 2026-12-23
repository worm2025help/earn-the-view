import SwiftUI
import EarnTheViewCore

/// One checklist item: a big tick with name and dose (the cue lives on the Now page), and, if it has one, a timer button below.
/// (Separate list rows: two buttons inside one watchOS list row don't tap reliably.)
struct ItemRowWatch: View {
    @EnvironmentObject private var model: WatchModel
    let item: WatchItem
    @Environment(\.isLuminanceReduced) private var dim
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // At accessibility text sizes the words go under the tick, where they have the full width.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        Button { model.toggle(item) } label: {
            layout {
                ZStack {
                    Circle().stroke(item.isDone ? WT.green : WT.sage.opacity(0.7), lineWidth: 3)
                    if item.isDone { Circle().fill(dim ? Color.clear : WT.green); Image(systemName: "checkmark").font(.system(size: 18, weight: .heavy)).foregroundStyle(dim ? WT.green : Color.black) }
                }
                .frame(width: 44, height: 44)
                .animation(dim || reduceMotion ? nil : WatchMotion.tick, value: item.isDone)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).watchDisplay(19).fixedSize(horizontal: false, vertical: true).foregroundStyle(item.isDone ? Color.secondary : Color.white)
                    Text(item.dose).font(Fonts.body(14, .semibold)).foregroundStyle(WT.accent).fixedSize(horizontal: false, vertical: true)
                    // Hook for a still frame later: item.demoId is the exercise id (PlanEngine.exerciseMedia).
                }
            }
        }
        .listRowBackground(WatchRowBackground(highlighted: item.isDone).opacity(dim ? 0 : 1))
        .accessibilityLabel(title + ", " + item.dose)
        .accessibilityValue(item.isDone ? "done" : "not done")
        .accessibilityHint(item.isDone ? "Double tap to mark not done" : "Double tap to mark done")
        if let spec = item.timer {
            Button { model.startTimer(spec) } label: {
                Label(timerTitle(spec), systemImage: "timer").font(Fonts.body(15, .semibold))
            }
            .tint(WT.accent)
        }
    }

    private var title: String { item.label.map { "\($0) \(item.name)" } ?? item.name }

    private func timerTitle(_ spec: TimerSpec) -> String {
        let total = spec.phases.reduce(0) { $0 + $1.seconds }
        return spec.phases.count > 1 ? "Start \(SessionTimer.format(total))" : "Timer \(SessionTimer.format(total))"
    }
}
