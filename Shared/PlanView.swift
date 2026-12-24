import SwiftUI
import EarnTheViewCore

/// "12 weeks": the map, longest-run bars, the week table, the three blocks, the hinge rebuild and what comes after.
@MainActor
struct PlanView: View {
    @EnvironmentObject var model: AppModel
    @ScaledMetric(relativeTo: .title2) private var squareSize: CGFloat = 56

    var body: some View {
        let engine = model.engine
        let screen = engine.planScreen(viewing: model.viewing)

        ScrollView {
            VStack(spacing: 0) {
                Band(header: screen.header)
                Column {
                    mapCard(screen)
                    tableCard(screen)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 12, alignment: .top)], alignment: .leading, spacing: 12) {
                        ForEach(screen.blocks, id: \.number) { blockCard($0) }
                    }
                    ForEach(Array(Content.extraCards.dropFirst().enumerated()), id: \.offset) { _, c in
                        if c.title == "Hinge rebuild" { hingeCard(c, screen: screen) } else { PageCardView(card: c) }
                    }
                }
            }
        }
        .dismissKeyboardOnScroll()
        .background(Theme.bg)
        .screenTitle(NavSection.plan.title)
    }

    // MARK: map + bars

    /// Three block rows of four squares (56 pt, whole square is a button to that week), then the run chart.
    private func mapCard(_ s: PlanEngine.PlanScreen) -> some View {
        let engine = model.engine
        let cw = engine.week(of: model.viewing)
        return Card {
            Text(ScreenText.mapTitle).etv(.title2).foregroundColor(Color.etv.textPrimary).accessibilityAddTraits(.isHeader)
            ForEach(1...3, id: \.self) { b in
                let cells = s.map.filter { $0.block == b }
                VStack(alignment: .leading, spacing: Space.s) {
                    Text("Block \(b), \(Content.blocks[b - 1].name)").etv(.title3).foregroundColor(Color.etv.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: squareSize, maximum: max(72, squareSize)), spacing: Space.s, alignment: .top)], alignment: .leading, spacing: Space.s) {
                        ForEach(cells, id: \.week) { c in
                            weekSquare(c, engine: engine, currentWeek: cw, block: Content.blocks[b - 1].name)
                        }
                    }
                }
                .padding(.top, b == 1 ? Space.xs : Space.s)
            }
            Hint("Striped squares are easy weeks. The red outline is this week. A tick means 80% or more done. Tap a week to open it.")
            Text(ScreenText.longestTitle).etv(.title2).foregroundColor(Color.etv.textPrimary).padding(.top, Space.s)
                .accessibilityAddTraits(.isHeader)
            RunChart(bars: s.bars, easyWeeks: Set(s.map.filter(\.isEasy).map(\.week)))
            Hint(ScreenText.longestHint)
        }
    }

    private func weekSquare(_ c: PlanEngine.MapCell, engine: PlanEngine, currentWeek cw: Int, block: String) -> some View {
        let done = c.week < cw && engine.weekDoneFraction(week: c.week) >= 0.8
        let caption = c.isCurrent ? "now" : (c.isEasy ? "easy" : "")
        return Button { model.show(day: engine.mondayOfWeek(c.week)) } label: {
            VStack(spacing: Space.xxs) {
                ZStack {
                    RoundedRectangle(cornerRadius: Radius.field, style: .continuous).fill(Color.etv.groupedBackground)
                    if c.isEasy { Stripes(color: Color.etv.tickRing.opacity(0.35)).clipShape(RoundedRectangle(cornerRadius: Radius.field, style: .continuous)) }
                    RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
                        .strokeBorder(c.isCurrent ? Color.etv.accent : Color.etv.separator, lineWidth: c.isCurrent ? 3 : 1)
                    HStack(spacing: Space.xxs) {
                        Text("\(c.week)").etv(.numeralM).foregroundColor(Color.etv.textPrimary)
                        if done { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundColor(Color.etv.success) }
                    }
                }
                .frame(height: squareSize)
                Text(caption.isEmpty ? " " : caption).etv(.caption)
                    .foregroundColor(c.isCurrent ? Color.etv.textPrimary : Color.etv.textSecondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Open week \(c.week)")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Week \(c.week)" + (c.isCurrent ? ", current" : (c.week > cw ? ", not started" : (done ? ", done" : ""))) + (c.isEasy ? ", easy week" : "") + ", block \(c.block), \(block)")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("plan-week-\(c.week)")
    }

    private func tableCard(_ s: PlanEngine.PlanScreen) -> some View {
        Card {
            Text(ScreenText.tableTitle).font(displayFont(26)).accessibilityAddTraits(.isHeader)
            #if os(macOS)
            MacPlanTable(screen: s)
            #else
            ScrollView(.horizontal) {
                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 0) {
                    GridRow {
                        ForEach(ScreenText.tableColumns, id: \.self) { Text($0).font(Fonts.body(14, .semibold)).foregroundColor(Theme.mute) }
                    }.padding(.vertical, 8)
                    ForEach(s.rows, id: \.week) { r in
                        Divider().gridCellUnsizedAxes(.horizontal)
                        GridRow {
                            Text(r.weekText.withoutDots).font(Fonts.body(15, .semibold))
                            Text(r.lifts)
                            Text(r.thursday)
                            Text(r.run)
                            Text(r.vest)
                        }
                        .font(Fonts.body(15))
                        .padding(.vertical, 7)
                        .background(r.isCurrent ? Theme.todayRow : Color.clear)
                    }
                }
            }
            #endif
        }
    }

    // MARK: blocks

    private func blockCard(_ b: PlanEngine.BlockCard) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(b.title.withoutDots).font(displayFont(21)).accessibilityAddTraits(.isHeader)
            Text(b.subtitle.withoutDots).font(Fonts.body(14)).foregroundColor(Theme.mute)
            ForEach(Array(b.lifts.enumerated()), id: \.offset) { _, l in
                VStack(alignment: .leading, spacing: 4) {
                    Text("• " + InlineMarkup.plainText(l.text)).font(Fonts.body(14))
                    DemoLinks(ids: l.demos)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("• " + b.thursday.text).font(Fonts.body(14))
                DemoLinks(ids: b.thursday.demos)
            }
            Hint(b.fun)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(b.isCurrent ? Theme.accent : Theme.line, lineWidth: b.isCurrent ? 2 : 1))
    }

    // MARK: hinge

    private func hingeCard(_ c: PageCard, screen: PlanEngine.PlanScreen) -> some View {
        let lead = c.blocks.filter { $0.kind == "lead" }
        let rest = c.blocks.filter { $0.kind != "lead" && $0.kind != "hint" }       // the stored hint is replaced by the live status
        return Card {
            Text(c.title).font(displayFont(26)).accessibilityAddTraits(.isHeader)
            ForEach(Array(lead.enumerated()), id: \.offset) { _, b in PageBlockView(block: b) }
            if Metrics.isPhone { hingeStages(screen) } else { hingeTable(screen) }
            Hint(screen.hinge.text)
            ButtonRow {
                ActionButton(title: ScreenText.hingeBack, small: true, disabled: !screen.hinge.canGoBack, id: "hinge-back") { model.act(.changeHingeStage(-1)) }
                ActionButton(title: ScreenText.hingeUp, primary: screen.hinge.moveUpRecommended, small: true, disabled: !screen.hinge.canMoveUp, id: "hinge-up") {
                    model.act(.changeHingeStage(1))
                }
            }
            ForEach(Array(rest.enumerated()), id: \.offset) { _, b in PageBlockView(block: b) }
        }
    }

    /// Mac: the roadmap as a table.
    private func hingeTable(_ screen: PlanEngine.PlanScreen) -> some View {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 0) {
                GridRow {
                    ForEach(ScreenText.hingeColumns, id: \.self) { Text($0).font(Fonts.body(14, .semibold)).foregroundColor(Theme.mute) }
                }.padding(.vertical, 8)
                ForEach(Array(Content.hingeRoadmap.enumerated()), id: \.offset) { i, r in
                    Divider().gridCellUnsizedAxes(.horizontal)
                    GridRow(alignment: .top) {
                        Text(r.stage).font(Fonts.body(14, .semibold))
                        Text(r.when)
                        Text(r.what)
                        Text(r.moveOn)
                    }
                    .font(Fonts.body(14))
                    .padding(.vertical, 7)
                    .background(i == screen.currentHingeRow ? Theme.todayRow : Color.clear)
                }
            }
    }

    /// Phone: each stage as a small block, since four text columns would not fit.
    private func hingeStages(_ screen: PlanEngine.PlanScreen) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(Content.hingeRoadmap.enumerated()), id: \.offset) { i, r in
                Divider()
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(r.stage), \(r.when)").font(Fonts.body(15, .semibold))
                    Text(r.what).font(Fonts.body(14))
                    Text("\(ScreenText.hingeColumns[3]): \(r.moveOn)").font(Fonts.body(14)).foregroundColor(Theme.mute)
                }
                .padding(.vertical, 7).padding(.horizontal, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(i == screen.currentHingeRow ? Theme.todayRow : Color.clear)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Diagonal stripes marking easy weeks.
@MainActor
struct Stripes: View {
    var color: Color = Color.white.opacity(0.22)
    var body: some View {
        GeometryReader { g in
            Path { p in
                var x: CGFloat = -g.size.height
                while x < g.size.width {
                    p.move(to: CGPoint(x: x, y: g.size.height))
                    p.addLine(to: CGPoint(x: x + g.size.height, y: 0))
                    x += 9
                }
            }
            .stroke(color, lineWidth: 3)
        }
    }
}
