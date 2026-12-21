import SwiftUI
import EarnTheViewCore

@MainActor
struct CheckInView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let engine = model.engine
        let screen = engine.checkInScreen(viewing: model.viewing)

        ScrollView {
            VStack(spacing: 0) {
                Band(header: screen.header) {
                    DayNav(previousLabel: TodayText.previousWeek, middleTitle: TodayText.thisWeekButton, nextLabel: TodayText.nextWeek,
                           previous: { model.moveWeek(by: -1) }, middle: { model.goToday() }, next: { model.moveWeek(by: 1) })
                }
                Column {
                    ratingsCard(screen)
                    suggestionsCard(screen)
                    trendCard(screen)
                    BenchmarksCard(notes: screen.symmetryNotes)
                    tripCard(engine)
                }
            }
        }
        .dismissKeyboardOnScroll()
        .background(Theme.bg)
        .screenTitle(NavSection.checkin.title)
    }

    // MARK: ratings

    private func ratingsCard(_ s: PlanEngine.CheckInScreen) -> some View {
        Card {
            Text(ScreenText.ratingsTitle).font(displayFont(26))
            ForEach(Array(s.ratings.enumerated()), id: \.offset) { i, r in
                if i > 0 { Divider() }
                VStack(alignment: .leading, spacing: 6) {
                    Text(r.question.name).font(Fonts.body(17, .semibold))
                    HStack(spacing: 6) {
                        ForEach(1...5, id: \.self) { v in
                            Chip(title: "\(v)", on: r.value == v, id: "rate-\(r.question.key)-\(v)") {
                                model.act(.rate(question: r.question.key, value: v, viewing: s.monday))
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: what changes next week

    private func suggestionsCard(_ s: PlanEngine.CheckInScreen) -> some View {
        Card {
            Text(ScreenText.changesTitle).font(displayFont(26))
            if s.suggestions.isEmpty {
                InlineText(ScreenText.changesNothing)
            } else {
                ForEach(Array(s.suggestions.enumerated()), id: \.offset) { _, sug in
                    VStack(alignment: .leading, spacing: 6) {
                        InlineText("<b>\(sug.title)</b> \(sug.detail)")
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

    // MARK: trend

    private func trendCard(_ s: PlanEngine.CheckInScreen) -> some View {
        Card {
            Text(ScreenText.trendTitle).font(displayFont(26))
            ScrollView(.horizontal) {
                Grid(alignment: .center, horizontalSpacing: 3, verticalSpacing: 3) {
                    GridRow {
                        Text("").frame(width: 150)
                        ForEach(Array(s.trendWeeks.enumerated()), id: \.offset) { _, w in
                            Text(w).font(Fonts.body(13)).foregroundColor(Theme.mute).frame(width: 44)
                        }
                    }
                    ForEach(s.trend, id: \.key) { row in
                        GridRow {
                            Text(row.name).font(Fonts.body(14)).frame(width: 150, alignment: .leading)
                            ForEach(Array(row.values.enumerated()), id: \.offset) { _, v in trendCell(v) }
                        }
                    }
                }
            }
            Hint(ScreenText.trendHint)
        }
    }

    private func trendCell(_ v: Int?) -> some View {
        let fill: Color = {
            switch v {
            case 1?, 2?: return Theme.accent
            case 3?: return Color(light: 0xd9d2a4, dark: 0x5a5430)
            case 4?: return Theme.sage
            case 5?: return Color(hex: 0x2f5247)
            default: return Theme.line
            }
        }()
        let text: Color = (v == 4) ? Color(hex: 0x0c1311) : (v == nil ? Theme.ink : (v == 3 ? Theme.ink : .white))
        return Text(v.map { "\($0)" } ?? "")
            .font(Fonts.body(14, .semibold)).foregroundColor(text)
            .frame(width: 44, height: 28)
            .background(RoundedRectangle(cornerRadius: 5).fill(fill))
    }

    // MARK: Trip

    private func tripCard(_ engine: PlanEngine) -> some View {
        Card {
            Text(ScreenText.tripTitle).font(displayFont(26))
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

// MARK: - Benchmarks

@MainActor
struct BenchmarksCard: View {
    @EnvironmentObject var model: AppModel
    let notes: [String]
    private let columns = ["w0", "w8", "w12"]

    var body: some View {
        let engine = model.engine
        Card {
            Text(ScreenText.benchmarksTitle).font(displayFont(26))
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
                    HStack(alignment: .top, spacing: 6) {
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
        if !t.isEmpty && value == nil { return }
        let current = model.engine.benchmarkText(column: column, key: def.key)
        if (value.map(plainNumber) ?? "") == current { return }
        model.act(.setBenchmark(column: column, key: def.key, value: .number(value)))
    }
}
