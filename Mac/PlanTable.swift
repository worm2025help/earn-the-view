import SwiftUI
import AppKit
import EarnTheViewCore

// The Mac's tables for Week and the 12-week plan (the iPhone keeps the layouts in `Shared/`).

// MARK: - Week

struct MacWeekRow: Identifiable {
    let row: PlanEngine.WeekRow
    let plan: DayPlan
    let morning: EarnTheViewCore.Progress
    let evening: EarnTheViewCore.Progress
    let isPast: Bool
    var id: String { row.day.iso }
    var names: [String] { row.morning.components(separatedBy: " + ") }
}

/// Seven days: Day, Morning, Evening, Done. A click on the day opens it in Today; so does a double click or Return on the row.
@MainActor
struct MacWeekTable: View {
    @EnvironmentObject var model: AppModel
    let rows: [PlanEngine.WeekRow]
    @State private var selection: String?
    @State private var height: CGFloat = 480

    var body: some View {
        let engine = model.engine
        let data = rows.map { r in
            MacWeekRow(row: r, plan: engine.plan(for: r.day), morning: engine.dayProgress(r.day),
                       evening: engine.dayProgress(r.day, evening: true), isPast: r.day < engine.today)
        }

        Table(data, selection: $selection) {
            TableColumn("Day") { (r: MacWeekRow) in
                MacWeekDayCell(item: r) { model.show(day: r.row.day) }
            }
            .width(min: 80, ideal: 96, max: 130)
            TableColumn("Morning") { (r: MacWeekRow) in MacMorningCell(item: r) }
                .width(min: 150, ideal: 240)
            TableColumn("Evening") { (r: MacWeekRow) in MacEveningCell(evening: r.row.evening) }
                .width(min: 110, ideal: 180)
            TableColumn("Done") { (r: MacWeekRow) in
                WeekDoneCount(morning: r.morning, evening: r.evening, isPast: r.isPast, isToday: r.row.isToday)
            }
            .width(min: 90, ideal: 110, max: 150)
        }
        .tableStyle(.inset(alternatesRowBackgrounds: false))
        .contextMenu(forSelectionType: String.self, menu: { ids in
            if let id = ids.first, let r = rows.first(where: { $0.day.iso == id }) {
                Button("Open in Today") { model.show(day: r.day) }
            }
        }, primaryAction: { ids in
            if let id = ids.first, let r = rows.first(where: { $0.day.iso == id }) { model.show(day: r.day) }
        })
        .frame(height: height)
        .background(MacTableFit(rowCount: data.count, height: $height))
    }
}

@MainActor
private struct MacWeekDayCell: View {
    let item: MacWeekRow
    let open: () -> Void

    var body: some View {
        let row = item.row
        Button(action: open) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text("\(row.day.shortText.prefix(3)) \(row.day.day)").etv(.title3)
                    .fontWeight(row.isToday ? .bold : .semibold)
                    .foregroundColor(Color.etv.textPrimary)
                if row.isToday {
                    Text("Today").etv(.caption).foregroundColor(Color.etv.textPrimary)
                        .padding(.horizontal, Space.s).padding(.vertical, Space.xxs)
                        .background(RoundedRectangle(cornerRadius: Radius.tag, style: .continuous).fill(Color.etv.separator))
                }
            }
            .padding(.horizontal, Space.xs)
            .frame(maxWidth: .infinity, minHeight: Tap.minimum, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(MacRowStates())
        .help("Open \(row.day.longText) in Today")
        .accessibilityLabel(WeekDayRow.spoken(row: row, names: item.names, morning: item.morning, evening: item.evening))
        .accessibilityIdentifier("week-day-" + row.day.iso)
    }
}

private struct MacSessionTag: View {
    let kind: SessionKind
    let name: String
    var body: some View {
        HStack(spacing: Space.xs) {
            Image(systemName: kind.symbol).font(.system(size: 13, weight: .semibold)).foregroundColor(kind.color).accessibilityHidden(true)
            Text(name).etv(.subhead).foregroundColor(Color.etv.textPrimary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct MacMorningCell: View {
    let item: MacWeekRow
    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            ForEach(Array(item.plan.morning.enumerated()), id: \.offset) { i, s in
                MacSessionTag(kind: SessionKind(sessionID: s.id), name: i < item.names.count ? item.names[i] : s.title)
            }
        }
        .padding(.vertical, Space.xs)
    }
}

private struct MacEveningCell: View {
    let evening: String?
    var body: some View {
        if let e = evening {
            MacSessionTag(kind: .evening, name: e)
        } else {
            Text("Free evening").etv(.subhead).foregroundColor(Color.etv.textSecondary)
        }
    }
}

// MARK: - 12 weeks

struct MacPlanRow: Identifiable {
    let week: Int
    let weekText: String
    let block: Int
    let lifts: String
    let thursdaySeconds: Int
    let thursday: String
    let run: String
    let longestMinutes: Double
    let longest: String
    let vestLb: Int
    let vest: String
    let hike: String
    let status: String
    let isCurrent: Bool
    var id: Int { week }
}

/// One row per week, sortable by any column header; this week is bold and starts selected.
@MainActor
struct MacPlanTable: View {
    @EnvironmentObject var model: AppModel
    let screen: PlanEngine.PlanScreen
    @State private var order = [KeyPathComparator(\MacPlanRow.week)]
    @State private var selection: Int?
    @State private var height: CGFloat = 720

    private var rows: [MacPlanRow] {
        let engine = model.engine
        let cw = engine.week(of: model.viewing)
        return zip(screen.rows, screen.bars).map { r, bar in
            let p = engine.params(week: r.week)
            var status: [String] = []
            if r.week < cw && engine.weekDoneFraction(week: r.week) >= 0.8 { status.append("done") }
            if r.isCurrent { status.append("now") }
            if p.isEasy { status.append("easy") }
            return MacPlanRow(week: r.week, weekText: r.weekText, block: p.block, lifts: r.lifts,
                              thursdaySeconds: p.thursday.reps * p.thursday.hardSeconds,
                              thursday: "\(r.thursday) hard / \(plainNumber(Double(p.thursday.restSeconds) / 60)) min rest",
                              run: r.run, longestMinutes: bar.minutes, longest: bar.label,
                              vestLb: p.vestLb, vest: r.vest, hike: InlineMarkup.plainText(p.hikeText).withoutDots,
                              status: status.joined(separator: ", "), isCurrent: r.isCurrent)
        }
    }

    var body: some View {
        let data = rows.sorted(using: order)

        Table(data, selection: $selection, sortOrder: $order) {
            TableColumn(ScreenText.tableColumns[0], value: \.week) { (r: MacPlanRow) in MacPlanCell(text: r.weekText, bold: r.isCurrent) }
                .width(min: 56, ideal: 80)
            TableColumn(ScreenText.tableColumns[1], value: \.block) { (r: MacPlanRow) in MacPlanCell(text: r.lifts, bold: r.isCurrent) }
                .width(min: 44, ideal: 60)
            TableColumn(ScreenText.tableColumns[2], value: \.thursdaySeconds) { (r: MacPlanRow) in MacPlanCell(text: r.thursday, bold: r.isCurrent) }
                .width(min: 90, ideal: 120)
            TableColumn(ScreenText.tableColumns[3], value: \.run) { (r: MacPlanRow) in MacPlanCell(text: r.run, bold: r.isCurrent) }
                .width(min: 60, ideal: 80)
            TableColumn("Longest run", value: \.longestMinutes) { (r: MacPlanRow) in MacPlanCell(text: r.longest, bold: r.isCurrent) }
                .width(min: 60, ideal: 80)
            TableColumn(ScreenText.tableColumns[4], value: \.vestLb) { (r: MacPlanRow) in MacPlanCell(text: r.vest, bold: r.isCurrent) }
                .width(min: 40, ideal: 50)
            TableColumn("Hike", value: \.hike) { (r: MacPlanRow) in MacPlanCell(text: r.hike, bold: r.isCurrent) }
                .width(min: 110, ideal: 170)
            TableColumn("Status", value: \.status) { (r: MacPlanRow) in MacPlanCell(text: r.status, bold: r.isCurrent) }
                .width(min: 50, ideal: 70)
        }
        .tableStyle(.inset(alternatesRowBackgrounds: false))
        .frame(height: height)
        .background(MacTableFit(rowCount: data.count, height: $height))
        .onAppear { selection = data.first { $0.isCurrent }?.week }
    }
}

private struct MacPlanCell: View {
    let text: String
    let bold: Bool
    var body: some View {
        Text(text).etv(.subhead)
            .fontWeight(bold ? .bold : .regular)
            .foregroundColor(Color.etv.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, Space.xxs)
            .help(text)
    }
}

// MARK: - A table inside the page's scroll view

/// A `Table` is a scroll view of its own. Inside the page's `ScrollView` it needs a height, and it must not swallow the
/// scroll wheel. This view sits behind the table: it sets the height to fit every row, and hands vertical scrolling over
/// the table to the page.
private struct MacTableFit: NSViewRepresentable {
    let rowCount: Int
    @Binding var height: CGFloat

    func makeNSView(context: Context) -> Probe { Probe() }

    func updateNSView(_ v: Probe, context: Context) {
        v.rowCount = rowCount
        v.report = { h in
            if abs(h - height) > 0.5 { height = h }
        }
        v.measureSoon()
    }

    static func dismantleNSView(_ v: Probe, coordinator: ()) { v.stop() }

    final class Probe: NSView {
        var rowCount = 0
        var report: ((CGFloat) -> Void)?
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            stop()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] (event: NSEvent) -> NSEvent? in
                guard let self = self, event.window === self.window,
                      abs(event.scrollingDeltaY) >= abs(event.scrollingDeltaX),
                      self.bounds.contains(self.convert(event.locationInWindow, from: nil)),
                      let page = self.enclosingScrollView else { return event }
                page.scrollWheel(with: event)
                return nil
            }
            measureSoon()
        }

        override func layout() {
            super.layout()
            measureSoon()
        }

        func stop() {
            if let m = monitor { NSEvent.removeMonitor(m) }
            monitor = nil
        }

        /// Twice: rows that size to their content settle a moment after the first layout.
        func measureSoon() {
            for delay in [0.0, 0.3] {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in self?.measure() }
            }
        }

        private func measure() {
            guard rowCount > 0, let root = window?.contentView, let table = find(in: root) else { return }
            let header = table.headerView?.frame.height ?? 0
            report?(ceil(table.rect(ofRow: rowCount - 1).maxY + header + 12))
        }

        /// The table this view is behind: same place in the window, same number of rows (the sidebar is elsewhere).
        private func find(in view: NSView) -> NSTableView? {
            if let t = view as? NSTableView, t.numberOfRows == rowCount {
                let s: NSView = t.enclosingScrollView ?? t
                let overlap = s.convert(s.bounds, to: nil).intersection(convert(bounds, to: nil))
                if overlap.width > bounds.width / 2 && overlap.height > 0 { return t }
            }
            for sub in view.subviews {
                if let t = find(in: sub) { return t }
            }
            return nil
        }
    }
}
