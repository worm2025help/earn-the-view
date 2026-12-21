import SwiftUI
import EarnTheViewCore

/// One checklist item: a big tick with name, dose and a short cue, and, if it has one, a timer button below.
/// (Separate list rows: two buttons inside one watchOS list row don't tap reliably.)
struct ItemRowWatch: View {
    @EnvironmentObject private var model: WatchModel
    let item: WatchItem

    var body: some View {
        Button { model.toggle(item) } label: {
            HStack(alignment: .top, spacing: 8) {
                ZStack {
                    Circle().stroke(item.isDone ? WT.green : WT.sage.opacity(0.7), lineWidth: 3)
                    if item.isDone { Circle().fill(WT.green); Image(systemName: "checkmark").font(.system(size: 17, weight: .heavy)).foregroundStyle(.black) }
                }
                .frame(width: 38, height: 38)
                .animation(.spring(response: 0.3, dampingFraction: 0.55), value: item.isDone)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(Fonts.display(19)).lineLimit(3).foregroundStyle(item.isDone ? Color.secondary : Color.white)
                    Text(item.dose).font(Fonts.body(14, .semibold)).foregroundStyle(WT.accent)
                    if let cue = item.cue {
                        Text(cue).font(Fonts.body(12)).foregroundStyle(.secondary).lineLimit(3)
                    }
                    // Hook for a still frame later: item.demoId is the exercise id (PlanEngine.exerciseMedia).
                }
            }
        }
        .listRowBackground(WatchRowBackground(highlighted: item.isDone))
        .accessibilityLabel(item.name)
        .accessibilityValue(item.isDone ? "done" : "not done")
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
        return spec.phases.count > 1 ? "Start · \(SessionTimer.format(total))" : "Timer \(SessionTimer.format(total))"
    }
}
