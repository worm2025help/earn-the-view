import SwiftUI
import EarnTheViewCore

/// The Mac root still names it `TimerBar`.
typealias TimerBar = TimerDock

/// The timer dock (72 pt) that sits above the tab bar / below the content while a timer runs:
/// a 48 pt ring and 40 pt digits, the phase and what comes next, then Pause (56), +15 s and Skip (44).
/// On the iPhone, tapping the ring or the digits opens `TimerSheet` (big ring, −15 s, Stop); Stop is also in the dock's
/// long-press menu, never beside Pause, because a stray Stop while sweaty is the costly mistake.
/// The Mac keeps a Stop button in the dock (a pointer does not slip). After the last phase the dock says so for 3 s, then leaves.
@MainActor
struct TimerDock: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var bar: TimerBarModel
    @State private var expanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            if let d = bar.display {
                dock(d)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .foregroundColor(Color.etv.textPrimary)
                    .background(
                        UnevenTopRectangle(radius: Metrics.isPhone ? 24 : 0)
                            .fill(Color.etv.elevatedSurface)
                            .shadow(color: .black.opacity(0.18), radius: 10, y: -2)
                    )
                    .overlay(alignment: .top) { Rectangle().fill(Color.etv.separator).frame(height: 1) }
                    .clipShape(UnevenTopRectangle(radius: Metrics.isPhone ? 24 : 0))
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    .accessibilityElement(children: .contain)
                    // The long-press menu has no VoiceOver gesture: the same action is in the rotor's Actions.
                    .accessibilityAction(named: "Stop timer") { if Metrics.isPhone && !d.finished { model.stopTimer() } }
                    .contextMenu {
                        if Metrics.isPhone && !d.finished {
                            Button(role: .destructive) { model.stopTimer() } label: { Label("Stop timer", systemImage: "xmark") }
                        }
                    }
            }
        }
        .animation(Motion.orFade(bar.display == nil ? Motion.timerEnd : Motion.timerStart, reduceMotion: reduceMotion), value: bar.display == nil)
        .sheet(isPresented: $expanded) {
            TimerSheet(bar: bar).environmentObject(model).appliesAppearance()
        }
        .onChange(of: bar.display == nil || bar.display?.finished == true) { gone in
            if gone { expanded = false }
        }
    }

    private func dock(_ d: TimerDisplay) -> some View {
        // at accessibility sizes the buttons go on their own row under the digits, and the phase and next step wrap
        let big = typeSize.isAccessibilitySize
        return (big ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s)) : AnyLayout(HStackLayout(spacing: Space.m))) {
            Button {
                if Metrics.isPhone && !d.finished { expanded = true }
            } label: {
                HStack(spacing: Space.m) {
                    TimerRing(display: d, size: 48, line: 6)
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                            if d.finished {
                                Text(d.title).etv(.title3).foregroundColor(Color.etv.success).lineLimit(big ? nil : 1)
                            } else {
                                Text(d.time).font(Fonts.digits(40)).lineLimit(1).fixedSize()
                                    .foregroundColor(d.running ? Color.etv.textPrimary : Color.etv.textSecondary)
                                Label(d.phase, systemImage: d.glyph).etv(.caption).labelStyle(.titleAndIcon)
                                    .foregroundColor(Color.etv.textSecondary).lineLimit(big ? nil : 1)
                            }
                        }
                        if !d.finished {
                            Text(d.next).etv(.caption).foregroundColor(Color.etv.textSecondary).lineLimit(big ? nil : 1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(d.accessibilityLabel)
            .accessibilityHint(Metrics.isPhone && !d.finished ? "Opens the timer" : "")
            .accessibilityAddTraits(d.finished ? [] : .updatesFrequently)      // digits change every second: read on demand, no chatter
            .accessibilityIdentifier("timer-expand")

            if !d.finished {
                HStack(spacing: Space.s) {
                    TimerButton(symbol: d.running ? "pause.fill" : "play.fill", label: "\(d.pauseTitle) \(d.noun)", size: 56, prominent: true, id: "timer-pause") { model.togglePause() }
                    TimerButton(text: "+15", label: "Add 15 seconds", size: Tap.minimum, id: "timer-plus15") { model.addTimerSeconds(15) }
                    TimerButton(symbol: "forward.end.fill", label: "Skip \(d.noun)", size: Tap.minimum, id: "timer-skip") { model.skipTimer() }
                    if !Metrics.isPhone {
                        TimerButton(symbol: "xmark", label: "Stop", size: Tap.minimum, id: "timer-stop") { model.stopTimer() }
                    }
                }
            }
        }
        .padding(.horizontal, Space.l).padding(.vertical, Space.s)
    }
}

/// The expanded timer (iPhone): big ring and digits, the phase strip for interval timers, −15 / Pause / +15 / Skip, and Stop.
@MainActor
struct TimerSheet: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var bar: TimerBarModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
        VStack(spacing: Space.l) {
            if let d = bar.display {
                Text(d.title).etv(.title2).foregroundColor(Color.etv.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                ZStack {
                    TimerRing(display: d, size: 220, line: 10)
                    VStack(spacing: Space.xs) {
                        Text(d.time).font(Fonts.digits(96)).lineLimit(1).minimumScaleFactor(0.6)
                            .foregroundColor(d.running ? Color.etv.textPrimary : Color.etv.textSecondary)
                            .accessibilityLabel(d.accessibilityLabel)
                            .accessibilityAddTraits(.updatesFrequently)
                        if !typeSize.isAccessibilitySize { phaseLabel(d) }
                    }
                    .frame(width: 180)
                }
                .frame(maxWidth: .infinity)
                // at accessibility sizes the phase name does not fit inside the ring
                if typeSize.isAccessibilitySize { phaseLabel(d) }
                if d.phases.count > 1 { PhaseStrip(display: d).frame(height: 8) }
                Text(d.next).etv(.callout).foregroundColor(Color.etv.textSecondary).lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityHidden(true)      // the digits' label already ends with "next: ..."
                HStack(spacing: Space.m) {
                    TimerButton(text: "−15", label: "Remove 15 seconds", size: 56, id: "timer-sheet-minus15") { model.addTimerSeconds(-15) }
                    TimerButton(symbol: d.running ? "pause.fill" : "play.fill", label: "\(d.pauseTitle) \(d.noun)", size: 56, prominent: true, id: "timer-sheet-pause") { model.togglePause() }
                    TimerButton(text: "+15", label: "Add 15 seconds", size: 56, id: "timer-sheet-plus15") { model.addTimerSeconds(15) }
                    TimerButton(symbol: "forward.end.fill", label: "Skip \(d.noun)", size: 56, id: "timer-sheet-skip") { model.skipTimer() }
                }
                Button(role: .destructive) {
                    model.stopTimer()
                    dismiss()
                } label: {
                    Text("Stop timer").etv(.body).foregroundColor(Color.etv.destructive)
                        .frame(maxWidth: .infinity, minHeight: Tap.minimum)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("timer-stop")
            }
            Spacer(minLength: 0)
        }
        .padding(Space.xl)
        }
        .background(Color.etv.elevatedSurface.ignoresSafeArea())
        #if os(iOS)
        .presentationDetents([.height(540), .large])
        .presentationDragIndicator(.visible)
        #endif
    }

    private func phaseLabel(_ d: TimerDisplay) -> some View {
        Label(d.phase, systemImage: d.glyph).etv(.subhead).foregroundColor(Color.etv.textSecondary)
            .multilineTextAlignment(.center)
    }
}

/// Phase progress as a ring: accent while running (rest and hard phases), success for easy phases and when done, grey when paused.
struct TimerRing: View {
    let display: TimerDisplay
    let size: CGFloat
    let line: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let color = display.ringColor
        ZStack {
            Circle().stroke(color.opacity(0.22), lineWidth: line)
            Circle().trim(from: 0, to: max(0.001, min(1, display.finished ? 1 : display.fraction)))
                .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if size < 100 {
                Image(systemName: display.finished ? "checkmark" : display.glyph)
                    .font(.system(size: size * 0.32, weight: .bold)).foregroundColor(color)
            }
        }
        .frame(width: size, height: size)
        .animation(Motion.resolved(Motion.phase, reduceMotion: reduceMotion), value: display.phaseIndex)
        .accessibilityHidden(true)
    }
}

/// One segment per phase of an interval timer (width follows the phase's length); done segments are filled.
struct PhaseStrip: View {
    let display: TimerDisplay
    var body: some View {
        GeometryReader { g in
            let total = max(1, display.phases.reduce(0) { $0 + $1.seconds })
            let gap: CGFloat = 3
            let usable = max(0, g.size.width - gap * CGFloat(display.phases.count - 1))
            HStack(spacing: gap) {
                ForEach(Array(display.phases.enumerated()), id: \.offset) { i, p in
                    Capsule()
                        .fill(i < display.phaseIndex ? TimerDisplay.color(kind: p.kind, rest: false)
                              : i == display.phaseIndex ? TimerDisplay.color(kind: p.kind, rest: false).opacity(0.55)
                              : Color.etv.separator)
                        .frame(width: usable * CGFloat(p.seconds) / CGFloat(total))
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Phase \(display.phaseIndex + 1) of \(display.phases.count)")
    }
}

/// A round timer control. 44 pt minimum; the prominent one (Pause) is accent-filled.
struct TimerButton: View {
    var symbol: String? = nil
    var text: String? = nil
    let label: String
    let size: CGFloat
    var prominent = false
    let id: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if let symbol = symbol {
                    Image(systemName: symbol).font(.system(size: prominent ? 20 : 16, weight: .bold))
                } else {
                    Text(text ?? "").font(Fonts.display(size >= 56 ? 22 : 18, .semibold)).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, Space.xxs)
                }
            }
            .foregroundColor(prominent ? Color.etv.onAccent : Color.etv.textPrimary)
            .frame(width: size, height: size)
            .background(Circle().fill(prominent ? Color.etv.accent : Color.etv.groupedBackground))
            .overlay(Circle().stroke(prominent ? Color.clear : Color.etv.tickRing, lineWidth: 1))
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
        .help(label)
    }
}

/// A rectangle with only its top corners rounded (iOS 16 has no `UnevenRoundedRectangle`).
struct UnevenTopRectangle: Shape {
    var radius: CGFloat
    func path(in rect: CGRect) -> Path {
        let r = min(radius, rect.height / 2, rect.width / 2)
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r), radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r), radius: r, startAngle: .degrees(270), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

extension TimerDisplay {
    /// Accent for rest and hard/run phases, success for easy/walk phases and the done state, grey when paused.
    var ringColor: Color {
        if finished { return Color.etv.success }
        if !running { return Color.etv.textTertiary }
        return TimerDisplay.color(kind: kind, rest: isRest)
    }

    static func color(kind: String, rest: Bool) -> Color {
        if rest { return Color.etv.accent }
        switch kind {
        case "easy", "walk": return Color.etv.success
        default: return Color.etv.accent
        }
    }

    /// `timer` for the rest and holds, `bolt.fill` for hard and run phases, `figure.walk` for easy and walk phases.
    var glyph: String {
        if isRest { return "timer" }
        switch kind {
        case "hard", "run": return "bolt.fill"
        case "easy", "walk": return "figure.walk"
        default: return "timer"
        }
    }

    /// "rest" or "timer", for the button labels ("Pause rest", "Skip timer").
    var noun: String { isRest ? "rest" : "timer" }

    /// "Rest timer, 1 minute 12 seconds left, next: Last one".
    var accessibilityLabel: String {
        if finished { return title }
        let m = seconds / 60, s = seconds % 60
        var parts: [String] = []
        if m > 0 { parts.append("\(m) minute\(m == 1 ? "" : "s")") }
        if s > 0 || m == 0 { parts.append("\(s) second\(s == 1 ? "" : "s")") }
        let name = isRest ? "Rest timer" : "\(phase) timer"
        return "\(name), \(parts.joined(separator: " ")) left\(running ? "" : ", paused"), \(next)"
    }
}
