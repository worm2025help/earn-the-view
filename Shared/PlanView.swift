import SwiftUI
import EarnTheViewCore

/// "12 weeks": the map, longest-run bars, the week table, the three blocks, the hinge rebuild and what comes after.
@MainActor
struct PlanView: View {
    @EnvironmentObject var model: AppModel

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

    private func mapCard(_ s: PlanEngine.PlanScreen) -> some View {
        Card {
            Text(ScreenText.mapTitle).font(displayFont(26))
            HStack(spacing: Metrics.isPhone ? 3 : 4) {
                ForEach(s.map, id: \.week) { c in
                    ZStack {
                        RoundedRectangle(cornerRadius: 8).fill(Theme.block[c.block - 1])
                        if c.isEasy { Stripes().clipShape(RoundedRectangle(cornerRadius: 8)) }
                        Text("\(c.week)").font(Fonts.body(Metrics.isPhone ? 13 : 16, .bold)).minimumScaleFactor(0.7).lineLimit(1).foregroundColor(.white)
                    }
                    .frame(height: Metrics.isPhone ? 40 : 46)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(c.isCurrent ? Theme.accent : Color.clear, lineWidth: 3))
                    .accessibilityLabel("Week \(c.week)\(c.isEasy ? ", easy week" : "")\(c.isCurrent ? ", this week" : "")")
                }
            }
            .padding(.top, 8)
            Hint(ScreenText.mapHint)
            Text(ScreenText.longestTitle).font(displayFont(21)).padding(.top, 8)
            ForEach(s.bars, id: \.week) { b in
                HStack(spacing: 8) {
                    Text("W\(b.week)").font(Fonts.body(15)).foregroundColor(Theme.mute).frame(width: Metrics.isPhone ? 34 : 40, alignment: .leading)
                    GeometryReader { g in
                        RoundedRectangle(cornerRadius: 5).fill(b.isCurrent ? Theme.accent : Theme.sage)
                            .frame(width: g.size.width * CGFloat(b.fraction), height: 16)
                    }.frame(height: 16)
                    Text(b.label).font(Fonts.body(15, .semibold)).frame(width: Metrics.isPhone ? 76 : 90, alignment: .trailing)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            Hint(ScreenText.longestHint)
        }
    }

    private func tableCard(_ s: PlanEngine.PlanScreen) -> some View {
        Card {
            Text(ScreenText.tableTitle).font(displayFont(26))
            ScrollView(.horizontal) {
                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 0) {
                    GridRow {
                        ForEach(ScreenText.tableColumns, id: \.self) { Text($0).font(Fonts.body(14, .semibold)).foregroundColor(Theme.mute) }
                    }.padding(.vertical, 8)
                    ForEach(s.rows, id: \.week) { r in
                        Divider().gridCellUnsizedAxes(.horizontal)
                        GridRow {
                            Text(r.weekText).font(Fonts.body(15, .semibold))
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
        }
    }

    // MARK: blocks

    private func blockCard(_ b: PlanEngine.BlockCard) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(b.title.withoutDots).font(displayFont(21))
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
            Text(c.title).font(displayFont(26))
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
            }
        }
    }
}

/// Diagonal stripes marking easy weeks.
@MainActor
struct Stripes: View {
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
            .stroke(Color.white.opacity(0.22), lineWidth: 3)
        }
    }
}
