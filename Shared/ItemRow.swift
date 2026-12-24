import SwiftUI
import EarnTheViewCore

// One checklist line. The common loop is one tap: tick. Ticking a lift confirms "same weight as last time" (the core records it),
// a different weight is the stepper (one tap per 5 lb / 2.5 kg), and typing an exact weight is the rare path.

/// Inline-markup text in a design-system style.
struct RichText: View {
    let html: String
    var style: ETVTextStyle = .body
    var color: Color = Color.etv.textPrimary
    var boldColor: Color? = nil
    init(_ html: String, style: ETVTextStyle = .body, color: Color = Color.etv.textPrimary, boldColor: Color? = nil) {
        self.html = html; self.style = style; self.color = color; self.boldColor = boldColor
    }
    var body: some View {
        Text(attributed(html.withoutDots, boldColor: boldColor))
            .etv(style)
            .foregroundColor(color)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CompactRowsKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// The Mac's denser Today: set while the Now panel is beside the list.
    var compactRows: Bool {
        get { self[CompactRowsKey.self] }
        set { self[CompactRowsKey.self] = newValue }
    }
}

@MainActor
struct ItemRow: View {
    @EnvironmentObject var model: AppModel
    @AppStorage("etv.autoRest") private var autoRest = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    let session: Session
    let item: PlanItem
    let day: Day
    @State private var expanded = false
    @Environment(\.compactRows) private var compactRows

    private var key: String { session.id + ":" + item.id }
    private var spokenName: String {
        let name = InlineMarkup.plainText(item.name), dose = InlineMarkup.plainText(item.dose)
        let parts: [String] = [item.label ?? "", name, dose]
        return parts.filter { !$0.isEmpty }.joined(separator: ", ")
    }

    var body: some View {
        if compactRows { compactRow } else { fullRow }
    }

    /// Mac with the Now panel open: tick, name, dose and controls. Picking the row shows its demo, cue, steps and why in the panel.
    private var compactRow: some View {
        let on = model.data.dayDoc(day).isTicked(key)
        let selected = model.selectedKey == key
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: Space.s) {
                TickControl(isOn: on, label: spokenName, identifier: "tick-" + key, compact: true) { toggle(on: on) }
                Button { model.selectedKey = selected ? nil : key } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        nameText
                        RichText(item.dose, style: .subhead, color: Color.etv.accent)
                    }
                    .padding(.vertical, Space.xs).padding(.horizontal, Space.s)
                    .background(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).fill(selected ? Color.etv.accentTint : Color.clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                #if os(macOS)
                .modifier(MacRowStates(hoverFill: !selected))
                #endif
                .help(InlineMarkup.plainText(item.cue ?? ""))
                .accessibilityIdentifier("more-" + key)
                .accessibilityLabel(spokenName)
                .accessibilityHint("Shows the demo, cue and steps beside the list")
                .accessibilityAddTraits(selected ? .isSelected : [])
                timerButton(model.engine)
            }
            if let lift = item.lift {
                LiftControls(liftKey: lift, day: day, compact: true).padding(.leading, 52).padding(.bottom, Space.xs)
            }
        }
        .padding(.vertical, Space.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var fullRow: some View {
        let engine = model.engine
        let on = model.data.dayDoc(day).isTicked(key)
        let gifs = GIFLibrary.available(item.demos ?? [])
        let hasMore = !(item.steps ?? []).isEmpty || !(item.why ?? "").isEmpty || gifs.count > 1 || !(item.demos ?? []).isEmpty
        // the cue is clamped to 3 lines only when "Steps, demos, why" can open it; otherwise (and at accessibility sizes) show it all
        let cueLines: Int? = (expanded || !hasMore || typeSize.isAccessibilitySize) ? nil : 3

        VStack(alignment: .leading, spacing: Space.s) {
            // name and dose on the left, the tick on the right (same x on every row)
            HStack(alignment: .top, spacing: Space.m) {
                VStack(alignment: .leading, spacing: Space.xs) {
                    nameLine
                    RichText(item.dose, style: .dose, color: Color.etv.accent)
                }
                .accessibilityHidden(item.link == nil)      // the tick's label already says "A1, name, dose, not done"
                TickControl(isOn: on, label: spokenName, identifier: "tick-" + key) { toggle(on: on) }
                    .padding(.trailing, -(Tap.tick - Tap.tickDrawn) / 2)
            }

            if let first = gifs.first {
                HStack(alignment: .top, spacing: Space.m) {
                    GIFThumb(id: first, width: 96)
                    if let cue = item.cue, !cue.isEmpty {
                        RichText(cue, style: .callout, color: Color.etv.textSecondary).lineLimit(cueLines).expandFade(expanded)
                    }
                }
            } else if let cue = item.cue, !cue.isEmpty {
                RichText(cue, style: .callout, color: Color.etv.textSecondary).lineLimit(cueLines).expandFade(expanded)
            }

            if let lift = item.lift { LiftControls(liftKey: lift, day: day) }

            timerButton(engine)

            if expanded { ItemDetails(item: item, gifs: gifs).expandFade(true) }
            if hasMore {
                Button {
                    withAnimation(Motion.resolved(Motion.expand, reduceMotion: reduceMotion)) { expanded.toggle() }
                } label: {
                    Label(expanded ? "Less" : "Steps, demos, why", systemImage: expanded ? "chevron.up" : "chevron.down")
                        .etv(.subhead)
                        .foregroundColor(Color.etv.textSecondary)
                        .frame(minHeight: Tap.minimum, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("more-" + key)
                .accessibilityValue(expanded ? "expanded" : "collapsed")
            }
        }
        .padding(.vertical, Space.rowInset)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: pieces

    @ViewBuilder private var nameLine: some View {
        if let link = item.link, let url = URL(string: link) {
            nameLayout { Link(destination: url) { Text(item.name).etv(.itemName).foregroundColor(Color.etv.accent) } }
        } else {
            nameText
        }
    }

    private var nameText: some View {
        nameLayout {
            Text(item.name).etv(.itemName).foregroundColor(Color.etv.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func nameLayout<Name: View>(@ViewBuilder _ name: () -> Name) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            if let lab = item.label, !lab.isEmpty {
                Text(lab).etv(.title3)
                    .foregroundColor(Color.etv.textPrimary)
                    .padding(.horizontal, Space.s).padding(.vertical, Space.xxs)
                    .background(RoundedRectangle(cornerRadius: Radius.tag, style: .continuous).fill(Color.etv.separator))
            }
            name()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func timerButton(_ engine: PlanEngine) -> some View {
        if let title = engine.timerButtonTitle(for: item) {
            let phases = item.phases != nil
            Button {
                model.startTimer(engine.timerSpec(for: item, in: session, day: day))
            } label: {
                Label(title, systemImage: "timer")
                    .etv(.subhead)
                    .foregroundColor(phases ? Color.etv.onAccent : Color.etv.accent)
                    .padding(.horizontal, compactRows ? Space.m : Space.l)
                    .frame(minHeight: compactRows ? 28 : Tap.minimum)
                    .background(Capsule().fill(phases ? Color.etv.accent : Color.clear))
                    .overlay(Capsule().strokeBorder(Color.etv.accent, lineWidth: phases ? 0 : 1.5))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("timer-" + key)
            .accessibilityLabel(phases ? "Start the timer for \(item.name)" : "Start a \(item.timerSeconds ?? 0) second timer")
        }
    }

    // MARK: the tick

    private func toggle(on: Bool) {
        // Asked before the tick changes the data: the rest starts only when the second lift of a pair (A2, B2) goes ON.
        let startsRest = autoRest && model.engine.startsRest(afterTicking: key, on: day)
        if !on && model.selectedKey == key { model.selectedKey = nil }      // done with it: the Now panel goes back to what is next
        model.act(.toggleTick(key: key, day: day))      // the core also records last time's weight if the box was empty
        if startsRest { model.startTimer(TimerSpec.rest(day: day)) }
    }
}

/// Everything about an item beyond its cue: more demos, steps, demo links and why. Under the row on the iPhone, in the Now panel on the Mac.
@MainActor
struct ItemDetails: View {
    let item: PlanItem
    let gifs: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            if gifs.count > 1 {
                FlowLayout(spacing: Space.s) {
                    ForEach(Array(gifs.dropFirst()), id: \.self) { GIFThumb(id: $0, width: 96) }
                }
            }
            if let steps = item.steps, !steps.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                        stepRow(i, step)
                    }
                }
            }
            if let demos = item.demos, !demos.isEmpty { DemoLinks(ids: unique(demos)) }
            if let why = item.why, !why.isEmpty { RichText(why, style: .callout, color: Color.etv.textSecondary) }
        }
    }

    private func stepRow(_ i: Int, _ step: Step) -> some View {
        let g = GIFLibrary.available(step.demos)
        return VStack(alignment: .leading, spacing: Space.xs) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text("\(i + 1).").etv(.subhead).foregroundColor(Color.etv.textSecondary).frame(minWidth: 22, alignment: .trailing)
                RichText(step.text, style: .callout)
            }
            if !g.isEmpty {
                FlowLayout(spacing: Space.s) { ForEach(g, id: \.self) { GIFThumb(id: $0, width: Metrics.stepGIFWidth) } }
            }
            if !step.demos.isEmpty { DemoLinks(ids: unique(step.demos)) }
        }
    }

    private func unique(_ ids: [String]) -> [String] {
        var seen = Set<String>()
        return ids.filter { seen.insert($0).inserted }
    }
}

// MARK: - Lift controls: stepper, tap-to-type, "Felt easy", "Use N lb"

@MainActor
struct LiftControls: View {
    @EnvironmentObject var model: AppModel
    let liftKey: String
    let day: Day
    /// Mac rows: a 28 pt stepper with the unit beside the number.
    var compact = false
    @State private var entering = false
    private var stepSize: CGFloat { compact ? 28 : Tap.stepper }
    private var minHeight: CGFloat { compact ? 28 : Tap.minimum }

    var body: some View {
        let engine = model.engine
        let hint = engine.liftHint(liftKey, on: day)
        let step: Double = hint.unit == "kg" ? 2.5 : 5
        let typedNow = Double(hint.currentWeightText.replacingOccurrences(of: ",", with: "."))
        let current: Double? = typedNow ?? hint.lastWeight
        let suggestion = engine.suggestedWeight(forLift: liftKey, on: day)

        VStack(alignment: .leading, spacing: Space.s) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.m) { stepper(current, step, hint.unit); easy(hint) }
                VStack(alignment: .leading, spacing: Space.s) { stepper(current, step, hint.unit); easy(hint) }
            }
            if let h = hint.text { RichText(h, style: .footnote, color: Color.etv.textSecondary, boldColor: Color.etv.achievement) }
            if let s = suggestion, s != current {
                Button {
                    Haptics.step()
                    set(s)
                } label: {
                    Label("Use \(plainNumber(s)) \(hint.unit)", systemImage: "arrow.up")
                        .etv(.subhead)
                        .foregroundColor(Color.etv.achievement)
                        .padding(.horizontal, Space.l)
                        .frame(minHeight: minHeight)
                        .overlay(Capsule().strokeBorder(Color.etv.achievement, lineWidth: 1.5))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("use-" + liftKey)
            }
        }
        .sheet(isPresented: $entering) { WeightEntrySheet(liftKey: liftKey, day: day, unit: hint.unit, start: current).appliesAppearance() }
    }

    private func set(_ w: Double?) { model.act(.setLiftWeight(lift: liftKey, weight: w, day: day)) }

    private func stepper(_ current: Double?, _ step: Double, _ unit: String) -> some View {
        let spoken = unit == "kg" ? "kilograms" : "pounds"
        return HStack(spacing: 0) {
            stepButton("minus", "Lighter by \(plainNumber(step)) \(unit)", id: "weight-minus-" + liftKey) {
                set(max(0, (current ?? step) - step))
            }
            Button { entering = true } label: {
                (compact ? AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.xs)) : AnyLayout(VStackLayout(spacing: 0))) {
                    Text(current.map(plainNumber) ?? "–").etv(compact ? .title3 : .numeralM).foregroundColor(Color.etv.textPrimary)
                    Text(unit).etv(.caption).foregroundColor(Color.etv.textSecondary)
                }
                .frame(minWidth: 72, minHeight: stepSize)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("weight-" + liftKey)
            .accessibilityLabel("Weight")
            .accessibilityValue(current.map { "\(plainNumber($0)) \(spoken)" } ?? "not set")
            .accessibilityHint("Swipe up or down to change by \(plainNumber(step)) \(unit). Double tap to type an exact weight")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: Haptics.step(); set((current ?? 0) + step)
                case .decrement: Haptics.step(); set(max(0, (current ?? step) - step))
                @unknown default: break
                }
            }
            stepButton("plus", "Heavier by \(plainNumber(step)) \(unit)", id: "weight-plus-" + liftKey) {
                set((current ?? 0) + step)
            }
        }
        .background(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).fill(Color.etv.elevatedSurface))
        .overlay(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).strokeBorder(Color.etv.tickRing, lineWidth: 1.5))
        .fixedSize()
    }

    private func stepButton(_ symbol: String, _ label: String, id: String, _ action: @escaping () -> Void) -> some View {
        Button {
            Haptics.step()
            action()
        } label: {
            Image(systemName: symbol).font(.system(size: compact ? 13 : 18, weight: .bold))
                .foregroundColor(Color.etv.textPrimary)
                .frame(width: stepSize, height: stepSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }

    private func easy(_ hint: LiftHint) -> some View {
        Button {
            Haptics.tick(on: !hint.feltEasyOn)
            model.act(.toggleLiftEasy(lift: liftKey, day: day))
        } label: {
            HStack(spacing: Space.s) {
                Image(systemName: hint.feltEasyOn ? "checkmark.square.fill" : "square").font(.system(size: compact ? 17 : 22))
                    .foregroundColor(hint.feltEasyOn ? Color.etv.achievement : Color.etv.tickRing)
                    .accessibilityHidden(true)
                Text(hint.chipLabel).etv(.subhead).foregroundColor(Color.etv.textPrimary)
            }
            .frame(minHeight: minHeight, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("easy-" + liftKey)
        .accessibilityLabel(hint.chipLabel)
        .accessibilityValue(hint.feltEasyOn ? "on" : "off")
        .accessibilityAddTraits(hint.feltEasyOn ? .isSelected : [])
    }
}

/// Typing an exact weight (the rare path). Saves on Done; the stepper and the "Use" button save at once.
struct WeightEntrySheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let liftKey: String
    let day: Day
    let unit: String
    let start: Double?
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            // Done sits in the top row so the keyboard never covers it
            HStack(spacing: Space.m) {
                Text("Weight").etv(.title2).foregroundColor(Color.etv.textPrimary)
                Spacer(minLength: Space.s)
                Button(role: .destructive) {
                    model.act(.setLiftWeight(lift: liftKey, weight: nil, day: day)); dismiss()
                } label: { Text("Clear").etv(.subhead).frame(minHeight: Tap.minimum).contentShape(Rectangle()) }
                    .accessibilityIdentifier("weight-clear")
                Button(action: save) {
                    Text("Done").etv(.itemName)
                        .foregroundColor(Color.etv.onAccent)
                        .padding(.horizontal, Space.xl)
                        .frame(minHeight: Tap.minimum)
                        .background(Capsule().fill(Color.etv.accent))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("weight-done")
            }
            HStack(spacing: Space.m) {
                TextField("0", text: $text)
                    .etv(.numeralL)
                    .decimalKeyboard()
                    .focused($focused)
                    .padding(.horizontal, Space.m)
                    .frame(minHeight: 56)
                    .background(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).fill(Color.etv.groupedBackground))
                    .onSubmit(save)
                    .accessibilityIdentifier("weight-field-" + liftKey)
                Text(unit).etv(.title3).foregroundColor(Color.etv.textSecondary)
            }
            #if os(iOS)
            Spacer(minLength: 0)
            #endif
        }
        .padding(Space.xl)
        .background(Color.etv.elevatedSurface.ignoresSafeArea())
        .onAppear { text = start.map(plainNumber) ?? ""; focused = true }
        .weightSheetSize()
    }

    private func save() {
        let t = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        if t.isEmpty { dismiss(); return }      // nothing typed: close and leave the weight as it was ("Clear" removes it)
        guard let v = Double(t), v >= 0, v <= 10_000 else { return }       // not a sensible number: stay open
        model.act(.setLiftWeight(lift: liftKey, weight: v, day: day))
        dismiss()
    }
}

private extension View {
    /// A short sheet on the iPhone; a fixed-width one on the Mac.
    func weightSheetSize() -> some View {
        #if os(iOS)
        return self.presentationDetents([.medium, .large])
        #else
        return self.frame(width: 360)
        #endif
    }
}
