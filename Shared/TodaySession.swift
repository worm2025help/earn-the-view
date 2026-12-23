import SwiftUI
import EarnTheViewCore

// One session = one card: kind glyph, title, the explanatory paragraph collapsed to two lines, swaps behind a menu, then the rows.
// BackBox, ShinBox, RunControls, PreStartCard and NoteCard (TodayView.swift) are unchanged.

@MainActor
struct SessionSection: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    let session: Session
    let day: Day
    @State private var lineOpen = false

    var body: some View {
        let engine = model.engine
        let doc = model.data.dayDoc(day)
        let swap = engine.activeSwap(for: session, in: doc)
        let replaced = swap != nil && !(swap!.option.keepsSession)
        let counts = engine.progress(of: session, in: doc)
        let kind = SessionKind(sessionID: session.id)

        VStack(alignment: .leading, spacing: Space.m) {
            header(kind: kind, done: counts.done, total: counts.total, swapActive: swap != nil)

            if let line = session.line, !line.isEmpty, !replaced {
                VStack(alignment: .leading, spacing: 0) {
                    RichText(line, style: .callout, color: Color.etv.textSecondary)
                        .lineLimit(lineOpen || typeSize.isAccessibilitySize ? nil : 2)
                        .expandFade(lineOpen)
                    Button {
                        withAnimation(Motion.resolved(Motion.expand, reduceMotion: reduceMotion)) { lineOpen.toggle() }
                    } label: {
                        Text(lineOpen ? "Less" : "Read the rules").etv(.subhead).foregroundColor(Color.etv.textSecondary)
                            .frame(minHeight: Tap.minimum, alignment: .leading).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("rules-" + session.id)
                    .accessibilityValue(lineOpen ? "expanded" : "collapsed")
                }
            }
            if let why = session.why, !why.isEmpty {
                Details(summary: TodayText.whySession, id: "why-session-" + session.id) { RichText(why, style: .callout, color: Color.etv.textSecondary) }
            }
            if session.hasHikePicker { hikePicker(engine) }
            if let opts = session.swapOptions, !opts.isEmpty { swapMenu(opts, active: swap) }

            if replaced, let sw = swap {
                swapBlock(sw, doc: doc, engine: engine)
            } else {
                if let sw = swap {
                    Note { RichText("<b>\(Content.swapLabels[sw.key] ?? sw.option.label):</b> \(sw.option.text)", style: .callout) }
                }
                VStack(spacing: 0) {
                    ForEach(Array(session.items.enumerated()), id: \.element.id) { i, item in
                        if i > 0 { Rectangle().fill(Color.etv.separator).frame(height: 1) }
                        ItemRow(session: session, item: item, day: day)
                    }
                }
            }
            if session.hasRestTimer && !replaced {
                Button {
                    model.startTimer(TimerSpec.rest(day: day))
                } label: {
                    Label("Rest 1:30", systemImage: "timer").etv(.subhead).foregroundColor(Color.etv.accent)
                        .padding(.horizontal, Space.l).frame(minHeight: Tap.minimum)
                        .overlay(Capsule().strokeBorder(Color.etv.accent, lineWidth: 1.5))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("rest-timer")
            }
            if let foot = session.foot, !foot.isEmpty { RichText(foot, style: .footnote, color: Color.etv.textSecondary) }
            if session.hasBackCheck { BackBox(day: day) }
            if session.hasShinCheck { ShinBox(day: day) }
        }
        .padding(Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.etv.surface)
        .overlay(alignment: .leading) { Rectangle().fill(kind.color).frame(width: 3).accessibilityHidden(true) }
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.etv.separator, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(counts.total > 0 && swap == nil ? "\(session.title), \(counts.done) of \(counts.total) done" : session.title)
    }

    private func header(kind: SessionKind, done: Int, total: Int, swapActive: Bool) -> some View {
        // at accessibility sizes the ring and "Tick all" go under the title instead of squeezing it
        (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s)) : AnyLayout(HStackLayout(alignment: .center, spacing: Space.m))) {
            Image(systemName: kind.symbol).font(.system(size: 22, weight: .semibold)).foregroundColor(kind.color)
                .frame(width: 28).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(session.title).etv(.title1).foregroundColor(Color.etv.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                if !session.mins.isEmpty {
                    Text(session.mins).etv(.subhead).foregroundColor(Color.etv.textSecondary)
                }
                if session.hasBackCheck { SafetyChip(kind: .back, day: day) }
                if session.hasShinCheck { SafetyChip(kind: .shin, day: day) }
            }
            Spacer(minLength: Space.s)
            if !session.items.isEmpty && !swapActive {
                VStack(spacing: Space.xxs) {
                    ProgressRing(done: done, total: total, size: 48)
                    if session.tickAll {
                        Button { model.act(.toggleAll(sessionId: session.id, day: day)) } label: {
                            Text(done == total ? "Untick all" : TodayText.tickAll).etv(.subhead).foregroundColor(Color.etv.accent)
                                .frame(minHeight: Tap.minimum).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("tickall-" + session.id)
                    }
                }
            }
        }
    }

    /// Swaps live behind one menu: it reads "Can’t do it today?" and, once a swap is on, "Swapped: Bad weather".
    private func swapMenu(_ opts: [SwapOption], active: ActiveSwap?) -> some View {
        let title = active.map { "Swapped: \(Content.swapLabels[$0.key] ?? $0.option.label)" } ?? "Can’t do it today?"
        return Menu {
            ForEach(opts, id: \.key) { o in
                Button {
                    model.act(.toggleSwap(sessionId: session.id, option: o.key, day: day))
                } label: {
                    if active?.key == o.key { Label(o.label, systemImage: "checkmark") } else { Text(o.label) }
                }
            }
        } label: {
            Label(title, systemImage: "arrow.triangle.swap")
                .etv(.subhead).foregroundColor(Color.etv.textPrimary)
                .padding(.horizontal, Space.l).frame(minHeight: Tap.minimum)
                .overlay(Capsule().strokeBorder(active == nil ? Color.etv.tickRing : Color.etv.accent, lineWidth: 1.5))
                .contentShape(Capsule())
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .accessibilityLabel(title)
        .accessibilityIdentifier("swap-menu-" + session.id)
    }

    private func hikePicker(_ engine: PlanEngine) -> some View {
        let hd = engine.hikeWeekday(for: day)
        return HStack(spacing: Space.s) {
            Text(TodayText.hikeDayLabel).etv(.footnote).foregroundColor(Color.etv.textSecondary)
            Chip(title: TodayText.saturday, on: hd == 6, id: "today-hike-sat") { model.act(.setHikeDay("sat", viewing: day)) }
            Chip(title: TodayText.sunday, on: hd == 0, id: "today-hike-sun") { model.act(.setHikeDay("sun", viewing: day)) }
        }
    }

    private func swapBlock(_ sw: ActiveSwap, doc: DayDoc, engine: PlanEngine) -> some View {
        let sid = session.id + ":swap"
        let on = doc.isTicked(sid)
        let gifs = GIFLibrary.available(sw.option.demos ?? [])
        return VStack(alignment: .leading, spacing: Space.m) {
            RichText("<b>\(Content.swapLabels[sw.key] ?? sw.option.label):</b> \(sw.option.text)", style: .body)
            if let demos = sw.option.demos, !demos.isEmpty {
                ForEach(inPlanOrder(demos), id: \.self) { id in
                    HStack(alignment: .top, spacing: Space.m) {
                        if gifs.contains(id) { GIFThumb(id: id, width: 96) }
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text(PlanEngine.demoName(id)).etv(.itemName).foregroundColor(Color.etv.textPrimary)
                            DemoLinks(ids: [id])
                        }
                    }
                }
            }
            HStack(alignment: .center, spacing: Space.m) {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(TodayText.swapDoneTitle).etv(.itemName).foregroundColor(Color.etv.textPrimary)
                    Text(TodayText.swapDoneCue).etv(.callout).foregroundColor(Color.etv.textSecondary)
                }
                Spacer(minLength: Space.s)
                if let spec = engine.swapTimerSpec(for: session, in: doc, day: day) {
                    ActionButton(title: TodayText.startTimer, primary: true) { model.startTimer(spec) }
                }
                TickControl(isOn: on, label: TodayText.swapDoneTitle, identifier: "tick-" + sid) { model.act(.toggleTick(key: sid, day: day)) }
            }
            if let why = session.swapWhy, !why.isEmpty {
                Details(summary: TodayText.whySwap) { RichText(why, style: .callout, color: Color.etv.textSecondary) }
            }
        }
        .padding(Space.m)
        .background(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).fill(Color.etv.groupedBackground))
    }
}

/// Demo ids without repeats, in the order the plan lists them.
private func inPlanOrder(_ ids: [String]) -> [String] {
    var seen = Set<String>()
    return ids.filter { seen.insert($0).inserted }
}

// MARK: - Header: the ridge is the progress bar

/// The spruce band at the top of Today: when and where in the plan (one sentence), the day, one line about it, ONE count,
/// and a ridge whose sun climbs from left to right as items are ticked. Other screens keep `Band` until Iteration 3.
struct TodayHeader: View {
    @Environment(\.screenID) private var screenID        // the UI tests find the title as `screen-today` and the kicker as `band-kicker`
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    let screen: TodayScreen
    let previous: () -> Void
    let today: () -> Void
    let next: () -> Void
    @State private var lineOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xs)) : AnyLayout(HStackLayout(alignment: .top, spacing: Space.s))) {
                Text(screen.header.kicker.withoutDots).etv(.subhead).foregroundColor(Color.etv.bandSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: Tap.minimum, alignment: .leading)
                    .accessibilityIdentifier("band-kicker")
                DayStepper(isToday: screen.isToday, previous: previous, today: today, next: next)
            }
            Text(screen.header.title).etv(.largeTitle).foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("screen-" + screenID)
            RichText(screen.header.lineHTML, style: .body, color: Color.etv.bandText, boldColor: Color(hex: 0xFFD9CC))
                .lineLimit(lineOpen || typeSize.isAccessibilitySize ? nil : 2)
                .expandFade(lineOpen)
                .frame(maxWidth: 560, alignment: .leading)
                .onTapGesture { withAnimation(Motion.resolved(Motion.expand, reduceMotion: reduceMotion)) { lineOpen.toggle() } }
                .accessibilityAddTraits(.isButton)
                .accessibilityValue(lineOpen ? "expanded" : "collapsed")
                .accessibilityHint("Shows the whole sentence")
            if screen.total > 0 {
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    Text("\(screen.done)").etv(.numeralL).foregroundColor(.white)
                    Text("of \(screen.total) done").etv(.subhead).foregroundColor(Color.etv.bandSecondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(screen.done) of \(screen.total) items done")
                .accessibilityIdentifier("today-count")
            }
        }
        .padding(.horizontal, Space.margin).padding(.top, Space.s).padding(.bottom, 64)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .bottom) {
            RidgeProgress(fraction: screen.fraction).frame(height: 56).accessibilityHidden(true)
        }
        .background(Color.etv.spruce.ignoresSafeArea(edges: .top))
        .accessibilityElement(children: .contain)
    }
}

/// Previous day, Today, next day: each at least 44 pt.
struct DayStepper: View {
    let isToday: Bool
    let previous: () -> Void
    let today: () -> Void
    let next: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            arrow("chevron.left", "Previous day", id: "day-prev", previous)
            Button(action: today) {
                Text(TodayText.todayButton).etv(.subhead).foregroundColor(isToday ? Color.etv.bandSecondary : .white)
                    .padding(.horizontal, Space.s).frame(minHeight: Tap.minimum).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isToday)
            .accessibilityIdentifier("day-today")
            arrow("chevron.right", "Next day", id: "day-next", next)
        }
        .accessibilitySortPriority(-1)      // after the title and the count: the day buttons are not what you came to hear first
    }

    private func arrow(_ symbol: String, _ label: String, id: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                .frame(width: Tap.minimum, height: Tap.minimum).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

/// The far ridge in the band with the sun sitting on it at x = progress. Decorative: the count beside the title is the readout.
struct RidgeProgress: View {
    let fraction: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { g in
            let f = max(0, min(1, fraction))
            let x = 0.06 + 0.88 * f
            ZStack(alignment: .bottom) {
                RidgeShape.far.fill(Color(hex: 0x2B5547))
                RidgeShape.near.fill(Color.etv.background).frame(height: 28)
                Circle().fill(Color.etv.accentOnBand).frame(width: 24, height: 24)
                    .position(x: g.size.width * x, y: g.size.height * ridgeY(at: x) - 10)
                    .animation(Motion.resolved(f >= 1 ? Motion.settle : Motion.slide, reduceMotion: reduceMotion), value: f)
            }
        }
    }

    /// Height of the far ridge (0 = top, 1 = bottom of the frame) at x, by linear interpolation between its points.
    private func ridgeY(at x: Double) -> Double {
        let pts = RidgeShape.far.points
        guard var prev = pts.first else { return 0.5 }
        for p in pts.dropFirst() {
            if Double(p.x) >= x {
                let t = (x - Double(prev.x)) / max(0.0001, Double(p.x - prev.x))
                return Double(prev.y) + t * Double(p.y - prev.y)
            }
            prev = p
        }
        return Double(prev.y)
    }
}
