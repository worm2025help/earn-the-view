import SwiftUI
import EarnTheViewCore

/// The Now page (06, section 3): the next unticked item and one big tick. This is the loop.
struct NowView: View {
    @EnvironmentObject private var model: WatchModel
    @Environment(\.isLuminanceReduced) private var dim
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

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
                    .id(s.day.iso + next.item.id)      // per day, so the weight box never carries over to another day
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
        // Centred as before when it fits; at large text sizes it scrolls instead of being squeezed off the screen.
        ViewThatFits(in: .vertical) {
            restStack(s)
            ScrollView { restStack(s) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func restStack(_ s: WatchToday) -> some View {
        // No line limits at accessibility sizes: the text wraps and the screen scrolls.
        let large = typeSize.isAccessibilitySize
        return VStack(spacing: 6) {
            TimerChip()
            if s.isDayComplete {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 34)).foregroundStyle(dim ? WT.textSecondary : WT.green)
                    .accessibilityHidden(true)
                Text("Done. \(s.done) of \(s.total)").watchDisplay(26).foregroundStyle(WT.textPrimary)
                    .multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                if !s.tomorrow.isEmpty {
                    Text("\(s.isToday ? "Tomorrow" : "Next day"): \(s.tomorrow)").font(Fonts.body(WatchSize.cue, .semibold))
                        .foregroundStyle(WT.textPrimary).multilineTextAlignment(.center).lineLimit(large ? nil : 2).minimumScaleFactor(0.8)
                }
                if let free = s.eveningFreeLine {
                    Text(free).font(Fonts.body(WatchSize.cue)).foregroundStyle(WT.textSecondary).multilineTextAlignment(.center).lineLimit(large ? nil : 3)
                }
            } else if s.isPreStart {
                Text(s.weekLine.onLines).watchDisplay(22).foregroundStyle(WT.textPrimary).multilineTextAlignment(.center).lineLimit(large ? nil : 4)
            } else {
                Text("Nothing today").watchDisplay(26).foregroundStyle(WT.textPrimary).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                if let free = s.eveningFreeLine {
                    Text(free).font(Fonts.body(WatchSize.cue)).foregroundStyle(WT.textSecondary).multilineTextAlignment(.center).lineLimit(large ? nil : 4)
                }
            }
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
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
    /// What the data holds, as far as this card knows; a different `weight` needs saving.
    @State private var synced: Double = 0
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
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
            }
            doneButton        // pinned under the scrolling text so the one tap is always on screen
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { adopt(item.startingWeight) }
        .onChange(of: item.startingWeight) { adopt($0) }      // a newer weight from the phone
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
            Text(nameParts.title).watchDisplay(item.lift != nil ? 20 : WatchSize.itemName).foregroundStyle(WT.textPrimary)
                .minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(item.name)
                .accessibilityAddTraits(.isHeader)
            Text(item.dose).watchDisplay(item.lift != nil ? 20 : WatchSize.dose).foregroundStyle(dim ? WT.textPrimary : WT.accent)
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
            .onChange(of: weight) { changed($0) }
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

    /// Show the data's weight, unless an edit here is still waiting to be saved.
    private func adopt(_ w: Double) {
        guard !edited else { return }
        synced = w
        weight = w
    }

    /// Saved after 1.5 s without a change, or when Done is pressed. The value, lift and day are fixed when the
    /// change is made, so a late save cannot land on another item or day.
    private func changed(_ w: Double) {
        saveTask?.cancel()
        edited = w != synced
        guard edited, let lift = item.lift else { return }
        let day = today.day, store = model
        saveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled else { return }
            synced = w
            edited = false
            store.setWeight(w, lift: lift, day: day)
        }
    }

    private func saveWeight() {
        saveTask?.cancel()
        guard edited, let lift = item.lift else { return }
        synced = weight
        edited = false
        model.setWeight(weight, lift: lift, day: today.day)
    }

    // MARK: done

    private var doneButton: some View {
        Button {
            saveWeight()
            model.markDone(item)
        } label: {
            Label("Done", systemImage: "checkmark").watchDisplay(20, .semibold)
                .lineLimit(1).minimumScaleFactor(0.6)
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
        .doubleTapPrimary()
        .accessibilityLabel("Done, \(item.name)")
    }

    private func timerTitle(_ spec: TimerSpec) -> String {
        let total = spec.phases.reduce(0) { $0 + $1.seconds }
        return "Timer \(SessionTimer.format(total))"
    }
}

/// "Last synced 5 min ago", for the Today list (06, section 9: not on Now).
struct LastSyncedLine: View {
    @EnvironmentObject private var model: WatchModel

    var body: some View {
        let sentAt = model.lastSync?.timeIntervalSince1970
        TimelineView(.periodic(from: .now, by: 60)) { context in
            Text(SyncEngine.lastSyncedText(sentAt, now: context.date.timeIntervalSince1970))
                .font(Fonts.body(13)).foregroundStyle(WT.textSecondary)
        }
    }
}

private extension View {
    /// The double-tap gesture presses this button (watchOS 11 and later; nothing changes before).
    @ViewBuilder
    func doubleTapPrimary() -> some View {
        if #available(watchOS 11.0, *) {
            handGestureShortcut(.primaryAction)
        } else {
            self
        }
    }
}
