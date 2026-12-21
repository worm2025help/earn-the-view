import SwiftUI
import EarnTheViewCore

/// Full-screen countdown (shown in a sheet): a big ring with the digits, the phase and what is next.
/// Haptics and the extended runtime session are handled by `WatchModel`.
struct TimerView: View {
    @EnvironmentObject private var model: WatchModel

    var body: some View {
        if let t = model.timer {
            if t.isFinished { finished(t) } else { running(t) }
        } else {
            Text("No timer").font(Fonts.body(14))
        }
    }

    private func running(_ t: SessionTimer) -> some View {
        // The close button sits top-left, so the exercise name starts below it (two lines allowed); ring and controls stay centred.
        VStack(spacing: 4) {
            Text(t.phase.name.uppercased()).font(Fonts.display(12, .semibold)).tracking(0.6).foregroundStyle(color(t.kind))
                .lineLimit(2).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 6)
            WatchRing(fraction: fraction(t), size: 100, line: 9, color: color(t.kind)) {
                VStack(spacing: 0) {
                    Text(t.remainingText).font(Fonts.digits(36)).minimumScaleFactor(0.7).lineLimit(1)
                    Text(t.nextLabel).font(Fonts.body(10)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 10)
            }
            HStack(spacing: 8) {
                Button { model.togglePauseTimer() } label: {
                    Image(systemName: t.isRunning ? "pause.fill" : "play.fill").font(.system(size: 16, weight: .bold))
                }
                .tint(color(t.kind))
                .accessibilityLabel(t.pauseButtonTitle)
                Button { model.skipTimer() } label: { Image(systemName: "forward.end.fill").font(.system(size: 16, weight: .bold)) }
                    .accessibilityLabel("Skip")
            }
            .frame(height: 34)
        }
        .padding(.top, 44)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func finished(_ t: SessionTimer) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 40)).foregroundStyle(WT.green)
            Text("Done").font(Fonts.display(28))
            Text(t.spec.label).font(Fonts.body(13)).foregroundStyle(.secondary).lineLimit(2)
            Button("Close") { model.stopTimer() }
        }
    }

    /// Share of the current phase that has run.
    private func fraction(_ t: SessionTimer) -> Double {
        let total = max(1, t.phase.seconds)
        return min(1, max(0, 1 - Double(t.remainingSeconds) / Double(total)))
    }

    private func color(_ kind: String) -> Color {
        switch kind {
        case "run", "hard": return WT.accent
        case "walk", "easy": return WT.green
        default: return WT.sage
        }
    }
}
