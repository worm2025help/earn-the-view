import SwiftUI
import EarnTheViewCore

/// The timer takeover (06, section 4): a ring with the digits (tap = pause / resume), the phase name in sentence case,
/// Pause and Skip at 52 pt, the Crown for ±15 s, and a quiet variant for the Always-On display.
/// Haptics and the extended runtime session are handled by `WatchModel`.
struct TimerView: View {
    @EnvironmentObject private var model: WatchModel
    @Environment(\.isLuminanceReduced) private var dim
    @State private var crown: Double = 0
    @State private var lastDetent: Int = 0
    @State private var toast: String?
    @State private var toastTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            Group {
                if let t = model.timer {
                    if t.isFinished { finished(t) } else { running(t) }
                } else {
                    Text("No timer").font(Fonts.body(14))
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    if let t = model.timer, !t.isFinished, !dim {
                        Button { model.stopTimer() } label: { Image(systemName: "stop.fill") }
                            .accessibilityLabel("Stop timer")
                    }
                }
            }
        }
    }

    // MARK: running

    private func running(_ t: SessionTimer) -> some View {
        let tint = color(t)
        // The sheet's close and stop buttons hang below the top safe area: start under them, and size the ring
        // to what is left so the Pause and Skip buttons stay on screen.
        return GeometryReader { geo in
            let ring = max(76, min(WatchSize.ring, geo.size.height - (16 + 36 + 12 + WatchSize.timerButton)))
            VStack(spacing: 6) {
                Text(phaseTitle(t)).font(Fonts.display(15, .semibold)).foregroundStyle(dim ? WT.textPrimary : tint)
                    .lineLimit(2).minimumScaleFactor(0.8).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 6)
                Button { model.togglePauseTimer() } label: {
                    WatchRing(fraction: t.phaseFraction, size: ring, line: dim ? 3 : 9, color: dim ? WT.textSecondary : tint) {
                        VStack(spacing: 0) {
                            digits(t)
                            if !dim {
                                Text(t.nextLabel).font(Fonts.body(13)).foregroundStyle(WT.textSecondary).lineLimit(1).minimumScaleFactor(0.7)
                            }
                        }
                        .padding(.horizontal, 10)
                        .overlay(alignment: .top) {
                            if let toast = toast { Text(toast).font(Fonts.display(16, .semibold)).foregroundStyle(tint).offset(y: -22) }
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.isRunning ? "Pause timer" : "Resume timer")
                .accessibilityValue("\(t.remainingText) left")
                .accessibilityAddTraits(.updatesFrequently)
                // The Crown's ±15 s has no touch equivalent but the rotor.
                .accessibilityAction(named: "Add 15 seconds") { model.nudgeTimer(by: 15) }
                .accessibilityAction(named: "Remove 15 seconds") { model.nudgeTimer(by: -15) }
                if !dim {
                    HStack(spacing: 8) {
                        Button { model.togglePauseTimer() } label: {
                            Image(systemName: t.isRunning ? "pause.fill" : "play.fill").font(.system(size: 18, weight: .bold))
                                .frame(maxWidth: .infinity, minHeight: WatchSize.timerButton)
                        }
                        .tint(tint)
                        .accessibilityLabel(t.pauseButtonTitle)
                        Button { model.skipTimer() } label: {
                            Image(systemName: "forward.end.fill").font(.system(size: 18, weight: .bold))
                                .frame(maxWidth: .infinity, minHeight: WatchSize.timerButton)
                        }
                        .accessibilityLabel("Skip")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.top, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .focusable()
        .digitalCrownRotation($crown, from: -10_000, through: 10_000, by: 1, sensitivity: .low,
                              isContinuous: true, isHapticFeedbackEnabled: true)
        .onChange(of: crown) { v in
            let detent = Int(v.rounded())
            let d = detent - lastDetent
            lastDetent = detent
            guard d != 0, t.isRunning else { return }
            model.nudgeTimer(by: 15 * d)
            showToast(d > 0 ? "+\(15 * d)" : "−\(15 * -d)")
        }
    }

    /// The digits: fixed size and tabular. In the dim state they update once a second from a timeline (the system limits refresh anyway).
    @ViewBuilder
    private func digits(_ t: SessionTimer) -> some View {
        let font = Fonts.digits(WatchSize.digits)
        if dim {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                Text(t.remainingText).font(font).foregroundStyle(WT.textPrimary).lineLimit(1).minimumScaleFactor(0.7)
            }
        } else {
            Text(t.remainingText).font(font).foregroundStyle(t.isRunning ? WT.textPrimary : WT.textSecondary)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    private func showToast(_ s: String) {
        toast = s
        toastTask?.cancel()
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 600_000_000)
            if !Task.isCancelled { toast = nil }
        }
    }

    // MARK: finished

    private func finished(_ t: SessionTimer) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 40)).foregroundStyle(dim ? WT.textSecondary : WT.green)
                .accessibilityHidden(true)
            Text("Done").font(Fonts.display(28)).foregroundStyle(WT.textPrimary).accessibilityAddTraits(.isHeader)
            Text(t.spec.label).font(Fonts.body(13)).foregroundStyle(WT.textSecondary).lineLimit(2)
            if !dim { Button("Close") { model.stopTimer() }.frame(minHeight: 44) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { model.holdFinishedTimer() }       // touched: stay (otherwise back to Now after 2 s)
    }

    // MARK: helpers

    /// Sentence case: "Rest between pairs", "Run 2 of 4" (core names are already words; make sure no capitals are shouted).
    private func phaseTitle(_ t: SessionTimer) -> String {
        let n = t.phase.name
        if n == n.uppercased(), n.count > 1 { return n.prefix(1).uppercased() + n.dropFirst().lowercased() }
        return n
    }

    private func color(_ t: SessionTimer) -> Color {
        if !t.isRunning { return WT.textSecondary }
        if t.spec.isRest { return WT.accent }
        switch t.kind {
        case "run", "hard": return WT.accent
        case "walk", "easy": return WT.green
        default: return WT.sage
        }
    }
}
