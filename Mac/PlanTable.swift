import SwiftUI
import EarnTheViewCore

/// The Mac's 12-week table (07 §3): one row per week. A plain `Grid` in the page's scroll; cells wrap so it fits
/// the smallest window. This week is bold and says "now".
@MainActor
struct MacPlanTable: View {
    @EnvironmentObject var model: AppModel
    let screen: PlanEngine.PlanScreen

    private var headings: [String] {
        let t = ScreenText.tableColumns
        return [t[0], t[1], t[2], t[3], "Longest run", t[4], "Hike", "Status"]
    }

    var body: some View {
        Grid(alignment: .topLeading, horizontalSpacing: Space.s, verticalSpacing: 0) {
            GridRow {
                ForEach(headings, id: \.self) { Text($0).font(Fonts.body(14, .semibold)).foregroundColor(Color.etv.textSecondary) }
            }
            .padding(.vertical, Space.s)
            ForEach(Array(zip(screen.rows, screen.bars)), id: \.0.week) { r, bar in
                Divider().gridCellUnsizedAxes(.horizontal)
                row(r, longest: bar.label)
            }
        }
        // one band across the whole row: a background on the `GridRow` would be drawn cell by cell, with gaps
        .backgroundPreferenceValue(NowCells.self) { cells in
            GeometryReader { g in
                let row = cells.map { g[$0] }.reduce(CGRect.null) { $0.union($1) }
                if !row.isNull {
                    Theme.todayRow.frame(width: g.size.width, height: row.height).offset(y: row.minY)
                }
            }
        }
    }

    private func row(_ r: PlanEngine.PlanTableRow, longest: String) -> some View {
        let engine = model.engine
        let p = engine.params(week: r.week)
        var status: [String] = []
        if r.week < engine.week(of: model.viewing) && engine.weekDoneFraction(week: r.week) >= 0.8 { status.append("done") }
        if r.isCurrent { status.append("now") }
        if p.isEasy { status.append("easy") }
        return GridRow {
            cell(r.weekText.withoutDots)
            cell(r.lifts)
            cell("\(r.thursday) hard / \(plainNumber(Double(p.thursday.restSeconds) / 60)) min rest")
            cell(r.run)
            cell(longest)
            cell(r.vest)
            cell(InlineMarkup.plainText(p.hikeText).withoutDots)
                .frame(maxWidth: .infinity, alignment: .leading)
            cell(status.joined(separator: ", "))
        }
        .font(Fonts.body(14, r.isCurrent ? .bold : .regular))
        .padding(.vertical, 7)
        .anchorPreference(key: NowCells.self, value: .bounds) { r.isCurrent ? [$0] : [] }
    }

    private func cell(_ text: String) -> some View {
        Text(text).fixedSize(horizontal: false, vertical: true)
    }
}

/// The cells of this week's row.
private struct NowCells: PreferenceKey {
    static let defaultValue: [Anchor<CGRect>] = []
    static func reduce(value: inout [Anchor<CGRect>], nextValue: () -> [Anchor<CGRect>]) { value += nextValue() }
}
