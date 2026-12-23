import SwiftUI
import EarnTheViewCore

/// The timer takeover (06, section 4): a ring with the digits (tap = pause / resume), the phase name in sentence case,
/// Pause and Skip at 48 to 56 pt, the Crown for ±15 s, and a quiet variant for the Always-On display.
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
        // The title starts below the sheet's close and stop buttons, Pause and Skip sit at the bottom edge,
        // and the ring takes whatever height is left between them.
        return GeometryReader { screen in
            VStack(spacing: 4) {
                Text(phaseTitle(t)).watchDisplay(15, .semibold).foregroundStyle(dim ? WT.textPrimary : tint)
                    .lineLimit(3).minimumScaleFactor(0.6).multilineTextAlignment(.center)
                    .layoutPriority(1)      // wraps first; the ring keeps its minimum
                    .padding(.horizontal, 6)
                GeometryReader { geo in
                    ringButton(t, size: max(56, min(WatchSize.ring, min(geo.size.width, geo.size.height))), tint: tint)
                        .frame(width: geo.size.width, height: geo.size.height)
                }
                .frame(minHeight: 56)
                if !dim {
                    HStack(spacing: 8) {
                        Button { model.togglePauseTimer() } label: {
                            timerButtonFace(t.isRunning ? "pause.fill" : "play.fill", color: tint)
                        }
                        .accessibilityLabel(t.pauseButtonTitle)
                        Button { model.skipTimer() } label: {
                            timerButtonFace("forward.end.fill", color: WT.textPrimary)
                        }
                        .accessibilityLabel("Skip")
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 6)
                }
            }
            .padding(.top, max(0, WatchSize.toolbarBottom - screen.safeAreaInsets.top))
            .padding(.bottom, 4)
        }
        .ignoresSafeArea(edges: .bottom)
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

    /// Drawn by hand so the height is exactly the design's (a bordered button adds its own padding).
    private func timerButtonFace(_ symbol: String, color: Color) -> some View {
        Image(systemName: symbol).font(.system(size: 18, weight: .bold)).foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .frame(height: WatchSize.timerButton)
            .background(Capsule().fill(color.opacity(0.22)))
            .contentShape(Capsule())
    }

    private func ringButton(_ t: SessionTimer, size: CGFloat, tint: Color) -> some View {
        Button { model.togglePauseTimer() } label: {
            WatchRing(fraction: t.phaseFraction, size: size, line: dim ? 3 : 8, color: dim ? WT.textSecondary : tint) {
                VStack(spacing: 0) {
                    digits(t, size: min(WatchSize.digits, size * 0.4))
                    if !dim && size >= 80 {
                        Text(t.nextLabel).font(Fonts.body(13)).foregroundStyle(WT.textSecondary).lineLimit(1).minimumScaleFactor(0.6)
                    }
                }
                .padding(.horizontal, 8)
                .overlay(alignment: .top) {
                    if let toast = toast { Text(toast).font(Fonts.display(16, .semibold)).foregroundStyle(tint).offset(y: -18) }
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
    }

    /// The digits: fixed size and tabular. In the dim state they update once a second from a timeline (the system limits refresh anyway).
    @ViewBuilder
    private func digits(_ t: SessionTimer, size: CGFloat) -> some View {
        let font = Fonts.digits(size)
        if dim {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                Text(t.remainingText).font(font).foregroundStyle(WT.textPrimary).lineLimit(1).minimumScaleFactor(0.5)
            }
        } else {
            Text(t.remainingText).font(font).foregroundStyle(t.isRunning ? WT.textPrimary : WT.textSecondary)
                .lineLimit(1).minimumScaleFactor(0.5)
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
            Text("Done").watchDisplay(28).foregroundStyle(WT.textPrimary).lineLimit(1).minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Text(t.spec.label).font(Fonts.body(13)).foregroundStyle(WT.textSecondary).lineLimit(3).minimumScaleFactor(0.6)
                .multilineTextAlignment(.center)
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
