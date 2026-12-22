import SwiftUI
import WidgetKit
import ActivityKit

/// Display-only Lock Screen and Dynamic Island views for the running timer. Tapping opens the app.
@main
struct EarnTheViewLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        TimerLiveActivityWidget()
    }
}

private func glyph(for kind: String) -> String {
    switch kind {
    case "walk": return "figure.walk"
    case "work", "run": return "bolt.fill"
    default: return "timer"
    }
}

/// The countdown: system-rendered while running, fixed text while paused. "88:88" reserves the width so it never jitters.
private struct Countdown: View {
    let state: TimerActivityAttributes.ContentState
    let size: CGFloat
    var body: some View {
        ZStack(alignment: .trailing) {
            Text("88:88").hidden()
            if state.isRunning, state.end > state.start {
                Text(timerInterval: state.start...state.end, pauseTime: nil, countsDown: true, showsHours: false)
                    .multilineTextAlignment(.trailing)
            } else {
                Text(state.pausedText)
            }
        }
        .font(.system(size: size, weight: .semibold, design: .rounded).monospacedDigit())
    }
}

private struct LockScreenView: View {
    let attributes: TimerActivityAttributes
    let state: TimerActivityAttributes.ContentState
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: glyph(for: state.kind)).foregroundColor(.accentColor)
                Text(state.phase).font(.headline)
                Spacer()
                Countdown(state: state, size: 40)
            }
            if !state.next.isEmpty {
                Text(state.next).font(.callout).foregroundColor(.secondary).lineLimit(1)
            }
            if state.isRunning, state.end > state.start {
                ProgressView(timerInterval: state.start...state.end, countsDown: true) { EmptyView() } currentValueLabel: { EmptyView() }
                    .tint(.accentColor)
            }
        }
        .padding(16)
        .activityBackgroundTint(Color(white: 0.1, opacity: 0.85))
        .activitySystemActionForegroundColor(.white)
        .foregroundColor(.white)
    }
}

struct TimerLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerActivityAttributes.self) { context in
            LockScreenView(attributes: context.attributes, state: context.state)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.state.phase, systemImage: glyph(for: context.state.kind)).font(.headline)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Countdown(state: context.state, size: 32)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if !context.state.next.isEmpty {
                        Text(context.state.next).font(.callout).foregroundColor(.secondary).lineLimit(1)
                    }
                }
            } compactLeading: {
                Image(systemName: glyph(for: context.state.kind))
            } compactTrailing: {
                Countdown(state: context.state, size: 15).frame(width: 44)
            } minimal: {
                Image(systemName: glyph(for: context.state.kind))
            }
        }
    }
}
