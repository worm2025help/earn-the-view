import SwiftUI
import EarnTheViewCore

@MainActor
struct CheckInView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let engine = model.engine
        let screen = engine.checkInScreen(viewing: model.viewing)

        let week = engine.week(of: screen.monday.adding(days: 6))
        let retest = [0, 8, 12].contains(min(week, 13))

        ScrollViewReader { proxy in
        ScrollView {
            VStack(spacing: 0) {
                Band(header: screen.header) {
                    WeekStepper(previous: { model.moveWeek(by: -1) }, current: { model.goToday() }, next: { model.moveWeek(by: 1) })
                }
                Column {
                    if retest {
                        Note { Text(week == 0 ? "Week 0: take the benchmarks before you start." : "Retest week: fill in the Week \(min(week, 12)) column, done fresh.")
                            .etv(.callout).foregroundColor(Color.etv.textPrimary) }
                        BenchmarksCard(notes: screen.symmetryNotes)
                    }
                    ratingsCard(screen)
                    suggestionsCard(screen)
                    TrendsSection(viewing: screen.monday.adding(days: 6), currentWeek: week).id("trends")
                    if !retest { BenchmarksCard(notes: screen.symmetryNotes) }
                    tripCard(engine)
                }
            }
        }
        .dismissKeyboardOnScroll()
        .background(Theme.bg)
        .screenTitle(NavSection.checkin.title)
        .onAppear {
            if DemoMode.isOn, DemoMode.scrollTo == "trends" {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { proxy.scrollTo("trends", anchor: .top) }
            }
        }
        }
    }

    // MARK: ratings

    private func ratingsCard(_ s: PlanEngine.CheckInScreen) -> some View {
        Card {
            Text(ScreenText.ratingsTitle).etv(.title2).foregroundColor(Color.etv.textPrimary).accessibilityAddTraits(.isHeader)
            ForEach(Array(s.ratings.enumerated()), id: \.offset) { i, r in
                if i > 0 { Divider() }
                RatingRow(question: r.question, value: r.value, monday: s.monday)
            }
        }
    }

    // MARK: what changes next week

    private func suggestionsCard(_ s: PlanEngine.CheckInScreen) -> some View {
        Card {
            Text(ScreenText.changesTitle).etv(.title2).foregroundColor(Color.etv.textPrimary).accessibilityAddTraits(.isHeader)
            if s.suggestions.isEmpty {
                InlineText(ScreenText.changesNothing)
            } else {
                ForEach(Array(s.suggestions.enumerated()), id: \.offset) { _, sug in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                            Image(systemName: "exclamationmark.triangle").foregroundColor(Color.etv.warning).accessibilityHidden(true)
                            InlineText("<b>\(sug.title)</b> \(sug.detail)")
                        }
                        ButtonRow {
                            ForEach(Array(sug.buttons.enumerated()), id: \.offset) { _, b in
                                ActionButton(title: b.label, primary: b.primary, small: true, id: "suggest-" + b.action) { perform(b) }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            Hint(ScreenText.tripwires)
        }
    }

    /// The web app's `data-a` actions.
    private func perform(_ b: CheckInButton) {
        switch b.action {
        case "easyw":
            if let v = b.value, let d = Day(iso: v) { model.act(.toggleEasyWeek(monday: d)) }
        case "thuswap":
            if let v = b.value, let ds = b.day, let d = Day(iso: ds) { model.act(.toggleThursdaySwap(option: v, day: d)) }
        case "hs":
            if let v = b.value, let n = Int(v) { model.act(.changeHingeStage(n)) }
        case "link":
            if let h = b.href, let sec = NavSection(href: h) { model.section = sec }
        default: break
        }
    }

    // MARK: Trip

    private func tripCard(_ engine: PlanEngine) -> some View {
        Card {
            Text(ScreenText.tripTitle).etv(.title2).foregroundColor(Color.etv.textPrimary).accessibilityAddTraits(.isHeader)
            Text("Week 12, \(engine.tripDoneCount) of \(Content.tripMarkers.count)").font(Fonts.body(15)).foregroundColor(Theme.mute)
            ForEach(Array(Content.tripMarkers.enumerated()), id: \.offset) { i, m in
                HStack(spacing: 12) {
                    TickButton(on: model.data.tripDone(i), label: "Done: \(InlineMarkup.plainText(m))", id: "trip-\(i)") { model.act(.toggleTrip(i)) }
                    InlineText(m, size: 17, weight: .semibold)
                }
                .padding(.vertical, 4)
            }
            Hint(ScreenText.tripHint)
        }
    }
}

// MARK: - Trends

/// Small multiples: one card per rating (fixed 1-5 axis), then the working weight of this block's lifts as step lines.
@MainActor
struct TrendsSection: View {
    @EnvironmentObject var model: AppModel
    let viewing: Day
    let currentWeek: Int

    var body: some View {
        let engine = model.engine
        let trends = engine.ratingTrends(through: viewing)
        let block = currentWeek >= 1 ? engine.params(week: currentWeek).block : 1
        let lifts = engine.liftTrends(through: viewing).filter { $0.key.hasPrefix("b\(block)") || $0.key == "h\(min(max(engine.config.hingeStage, 1), 3))" }
        let last = max(12, min(currentWeek, 13))
        let columns = [GridItem(.adaptive(minimum: Metrics.isPhone ? 280 : 300), spacing: Space.m, alignment: .top)]
        VStack(alignment: .leading, spacing: Space.m) {
            Text("Trends").etv(.title2).foregroundColor(Color.etv.textPrimary).accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("trends-title")
            if currentWeek < 1 {
                Text("Trends start after 3 check-ins, from Week 1.").etv(.callout).foregroundColor(Color.etv.textSecondary)
            } else {
                LazyVGrid(columns: columns, alignment: .leading, spacing: Space.m) {
                    ForEach(trends, id: \.key) { TrendCard(trend: $0, lastWeek: last) }
                }
                Hint(ScreenText.trendHint)
                if !lifts.isEmpty {
                    Text("Working weight").etv(.title3).foregroundColor(Color.etv.textPrimary).accessibilityAddTraits(.isHeader)
                        .padding(.top, Space.s)
                    LazyVGrid(columns: columns, alignment: .leading, spacing: Space.m) {
                        ForEach(lifts, id: \.key) { LiftTrendCard(trend: $0, lastWeek: last) }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Benchmarks

@MainActor
struct BenchmarksCard: View {
    @EnvironmentObject var model: AppModel
    let notes: [String]
    private let columns = ["w0", "w8", "w12"]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let engine = model.engine
        Card {
            Text(ScreenText.benchmarksTitle).etv(.title2).foregroundColor(Color.etv.textPrimary).accessibilityAddTraits(.isHeader)
            InlineText(ScreenText.benchmarksLead)
            if Metrics.isPhone { phoneList(engine) } else { table(engine) }
            if !notes.isEmpty {
                Note { ForEach(notes, id: \.self) { Text($0) } }
            }
        }
    }

    /// Phone: each test is a block with its three entry boxes in a row under it.
    private func phoneList(_ engine: PlanEngine) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Content.benchmarks, id: \.key) { def in
                Divider()
                VStack(alignment: .leading, spacing: 6) {
                    Text(def.name + def.unitSuffix).font(Fonts.body(16, .semibold))
                    Text(def.tip).font(Fonts.body(13)).foregroundColor(Theme.mute).fixedSize(horizontal: false, vertical: true)
                    // three entry boxes side by side; stacked at accessibility sizes, where each would be a sliver
                    (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: .top, spacing: 6))) {
                        ForEach(Array(columns.enumerated()), id: \.offset) { i, col in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ScreenText.benchmarkColumns[i + 1]).font(Fonts.body(13)).foregroundColor(Theme.mute)
                                BenchCell(def: def, column: col)
                                if col != "w0", let d = engine.benchmarkDelta(def.key, column: col) {
                                    Text(d.text).font(Fonts.body(13)).foregroundColor(d.improved ? Theme.ink : Theme.mute)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
        }
    }

    /// Mac: one table.
    private func table(_ engine: PlanEngine) -> some View {
            Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 0) {
                GridRow {
                    ForEach(ScreenText.benchmarkColumns, id: \.self) { Text($0).font(Fonts.body(14, .semibold)).foregroundColor(Theme.mute) }
                }.padding(.vertical, 8)
                ForEach(Content.benchmarks, id: \.key) { def in
                    Divider().gridCellUnsizedAxes(.horizontal)
                    GridRow {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(def.name + def.unitSuffix).font(Fonts.body(16, .semibold))
                            Text(def.tip).font(Fonts.body(13)).foregroundColor(Theme.mute).fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: 260, alignment: .leading)
                        ForEach(columns, id: \.self) { col in
                            VStack(alignment: .leading, spacing: 2) {
                                BenchCell(def: def, column: col)
                                if col != "w0", let d = engine.benchmarkDelta(def.key, column: col) {
                                    Text(d.text).font(Fonts.body(14)).foregroundColor(d.improved ? Theme.ink : Theme.mute)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
    }
}

/// One benchmark entry: a number box or a pick list.
@MainActor
struct BenchCell: View {
    @EnvironmentObject var model: AppModel
    let def: BenchmarkDef
    let column: String
    @State private var text = ""
    @State private var pending: Task<Void, Never>?

    var body: some View {
        let current = model.engine.benchmarkText(column: column, key: def.key)
        Group {
            if def.options.isEmpty {
                TextField("", text: $text)
                    .textFieldStyle(.roundedBorder)
                    .fieldOutline()
                    .decimalKeyboard()
                    .frame(width: Metrics.isPhone ? nil : 80)
                    .frame(maxWidth: Metrics.isPhone ? CGFloat.infinity : nil)
                    .onSubmit { commit() }
                    .onChange(of: text) { _ in schedule() }
                    .onAppear { text = current }
                    .onDisappear { commit() }
                    .accessibilityLabel("\(def.name), \(column)")
                    .accessibilityIdentifier("bench-\(def.key)-\(column)")
            } else {
                Picker("", selection: Binding<String>(get: { current }, set: { model.act(.setBenchmark(column: column, key: def.key, value: .text($0))) })) {
                    ForEach(def.options, id: \.self) { Text($0.isEmpty ? "–" : $0).tag($0) }
                }
                .labelsHidden()
                .frame(width: Metrics.isPhone ? nil : 110)
                .frame(maxWidth: Metrics.isPhone ? CGFloat.infinity : nil, alignment: .leading)
                .accessibilityLabel("\(def.name), \(column)")
                .accessibilityIdentifier("bench-\(def.key)-\(column)")
            }
        }
    }

    private func schedule() {
        pending?.cancel()
        pending = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 800_000_000)
            if !Task.isCancelled { commit() }
        }
    }

    private func commit() {
        pending?.cancel()
        let t = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        let value: Double? = t.isEmpty ? nil : Double(t)
        if !t.isEmpty && !(value.map { $0.isFinite && abs($0) <= 100_000 } ?? false) { return }
        let current = model.engine.benchmarkText(column: column, key: def.key)
        if (value.map(plainNumber) ?? "") == current { return }
        model.act(.setBenchmark(column: column, key: def.key, value: .number(value)))
    }
}
