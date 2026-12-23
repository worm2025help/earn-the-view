import SwiftUI
import EarnTheViewCore

/// The Now page (06, section 3): the next unticked item and one big tick. This is the loop.
struct NowView: View {
    @EnvironmentObject private var model: WatchModel
    @Environment(\.isLuminanceReduced) private var dim
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if let s = model.screen {
                content(s)
            } else {
                NotSyncedView()
            }
        }
        .tint(WT.accent)
    }

    @ViewBuilder
    private func content(_ s: WatchToday) -> some View {
        if let next = s.nextUp {
            VStack(spacing: 4) {
                TimerChip()
                ItemCard(today: s, session: next.session, item: next.item)
                    .id(next.item.id)
                    .transition(dim ? AnyTransition.identity : reduceMotion ? AnyTransition.opacity : AnyTransition.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 18)                  // room for the page dots only, not the whole bottom safe area
            .ignoresSafeArea(edges: .bottom)
            .animation(dim ? nil : (reduceMotion ? WatchMotion.fade : WatchMotion.slide), value: next.item.id)
        } else {
            restState(s)
        }
    }

    /// Nothing left to tick: all done, a rest day, or a plan that has not started.
    private func restState(_ s: WatchToday) -> some View {
        VStack(spacing: 6) {
            TimerChip()
            if s.isDayComplete {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 34)).foregroundStyle(dim ? WT.textSecondary : WT.green)
                    .accessibilityHidden(true)
                Text("Done. \(s.done) of \(s.total)").font(Fonts.display(26)).foregroundStyle(WT.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let free = s.eveningFreeLine {
                    Text(free).font(Fonts.body(WatchSize.cue)).foregroundStyle(WT.textSecondary).multilineTextAlignment(.center).lineLimit(3)
                }
            } else if s.isPreStart {
                Text(s.weekLine.onLines).font(Fonts.display(22)).foregroundStyle(WT.textPrimary).multilineTextAlignment(.center).lineLimit(4)
            } else {
                Text("Nothing today").font(Fonts.display(26)).foregroundStyle(WT.textPrimary).accessibilityAddTraits(.isHeader)
                if let free = s.eveningFreeLine {
                    Text(free).font(Fonts.body(WatchSize.cue)).foregroundStyle(WT.textSecondary).multilineTextAlignment(.center).lineLimit(4)
                }
            }
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// One item: count, name, dose, a Crown weight for lifts, the cue when there is room, and the Done button.
private struct ItemCard: View {
    @EnvironmentObject private var model: WatchModel
    @Environment(\.isLuminanceReduced) private var dim
    let today: WatchToday
    let session: WatchSession
    let item: WatchItem

    @State private var weight: Double = 0
    @State private var edited = false
    @State private var saveTask: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ScrollView {
                info
            }
            if let spec = item.timer, !dim {
                Button { model.startTimer(spec) } label: {
                    Label(timerTitle(spec), systemImage: "timer").font(Fonts.body(15, .semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
            }
            doneButton        // pinned under the scrolling text so the one tap is always on screen
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { weight = item.startingWeight }
    }

    /// The name up to its "(...)" note; the note goes under the weight so the dose and weight fit on the first screen.
    private var nameParts: (title: String, note: String?) {
        guard item.lift != nil, item.name.hasSuffix(")"), let r = item.name.range(of: " (") else { return (item.name, nil) }
        return (String(item.name[..<r.lowerBound]), String(item.name[r.upperBound...].dropLast()))
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("\(today.done)/\(today.total)").font(Fonts.body(WatchSize.caption, .semibold))
                if let l = item.label { Text(l).font(Fonts.body(WatchSize.caption, .semibold)) }
            }
            .foregroundStyle(WT.textSecondary)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(today.done) of \(today.total) done" + (item.label.map { ", \($0)" } ?? ""))
            Text(nameParts.title).font(Fonts.display(item.lift != nil ? 20 : WatchSize.itemName)).foregroundStyle(WT.textPrimary)
                .minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(item.name)
                .accessibilityAddTraits(.isHeader)
            Text(item.dose).font(Fonts.display(item.lift != nil ? 20 : WatchSize.dose)).foregroundStyle(dim ? WT.textPrimary : WT.accent)
                .minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
            if item.lift != nil {
                weightRow
                if let note = nameParts.note {
                    Text(note).font(Fonts.body(WatchSize.cue)).foregroundStyle(WT.textSecondary).fixedSize(horizontal: false, vertical: true)
                        .accessibilityHidden(true)      // already read with the name
                }
            } else if let cue = item.cue {
                Text(cue).font(Fonts.body(WatchSize.cue)).foregroundStyle(WT.textSecondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: weight

    private var weightRow: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Button { nudge(-item.weightStep) } label: { Image(systemName: "minus").frame(width: 44, height: 44) }
                    .buttonStyle(.plain).foregroundStyle(WT.sage).accessibilityLabel("Lighter")
                Spacer(minLength: 0)
                (Text(WatchItem.format(weight: weight)).font(Fonts.digits(WatchSize.weight)) + Text(" \(item.unit)").font(Fonts.body(WatchSize.caption)))
                    .foregroundStyle(WT.textPrimary).lineLimit(1).minimumScaleFactor(0.7)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Weight")
                    .accessibilityValue("\(WatchItem.format(weight: weight)) \(item.unit == "kg" ? "kilograms" : "pounds")")
                    .accessibilityAdjustableAction { direction in
                        switch direction {
                        case .increment: nudge(item.weightStep)
                        case .decrement: nudge(-item.weightStep)
                        @unknown default: break
                        }
                    }
                Spacer(minLength: 0)
                Button { nudge(item.weightStep) } label: { Image(systemName: "plus").frame(width: 44, height: 44) }
                    .buttonStyle(.plain).foregroundStyle(WT.sage).accessibilityLabel("Heavier")
            }
            .focusable()
            .digitalCrownRotation($weight, from: 0, through: 1000, by: item.weightStep, sensitivity: .low,
                                  isContinuous: false, isHapticFeedbackEnabled: true)
            .onChange(of: weight) { _ in changed() }
            if let hint = hintLine {
                Text(hint).font(Fonts.body(13)).foregroundStyle(WT.textSecondary).lineLimit(2)
            }
        }
    }

    /// "Add 5 lb → 100 lb", only when the core's progression rule says to add weight.
    private var hintLine: String? {
        guard let w = item.suggestedWeight else { return nil }
        return "Add \(WatchItem.format(weight: item.weightStep)) \(item.unit) → \(WatchItem.format(weight: w)) \(item.unit)"
    }

    private func nudge(_ d: Double) { weight = min(1000, max(0, weight + d)) }

    /// Saved after 1.5 s without a change, or when Done is pressed.
    private func changed() {
        guard weight != item.startingWeight else { return }
        edited = true
        saveTask?.cancel()
        saveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if !Task.isCancelled { saveWeight() }
        }
    }

    private func saveWeight() {
        guard edited, let lift = item.lift else { return }
        edited = false
        model.setWeight(weight, lift: lift)
    }

    // MARK: done

    private var doneButton: some View {
        Button {
            saveTask?.cancel()
            saveWeight()
            model.markDone(item)
        } label: {
            Label("Done", systemImage: "checkmark").font(Fonts.display(20, .semibold))
                .frame(maxWidth: .infinity, minHeight: item.lift != nil || item.timer != nil ? 48 : WatchSize.primaryButton)
                .foregroundStyle(dim ? WT.textSecondary : WT.onAccent)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(dim ? Color.clear : WT.accent)
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(WT.textSecondary, lineWidth: dim ? 2 : 0))
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Done, \(item.name)")
    }

    private func timerTitle(_ spec: TimerSpec) -> String {
        let total = spec.phases.reduce(0) { $0 + $1.seconds }
        return "Timer \(SessionTimer.format(total))"
    }
}
