import SwiftUI
import Charts
import Accessibility
import EarnTheViewCore

// Check-in and 12-week charts (Iteration 3). The rules (05 §6.4): two layers (raw dots quiet, the trend line carries the weight),
// a fixed 1-5 axis for ratings, gaps stay gaps, three faint rules, direct labels, words plus a glyph for direction (never red/green),
// small multiples rather than one chart with six lines. Swift Charts is iOS 16 / macOS 13; nothing newer is used.

/// Plain number: 4 → "4", 3.7 → "3.7".
func chartNumber(_ d: Double) -> String {
    let r = (d * 10).rounded() / 10
    return r.isFinite && abs(r) < 1e15 && r == r.rounded() ? String(Int(r)) : String(format: "%.1f", r)
}

private func chartHeight(_ size: DynamicTypeSize) -> CGFloat {
    // axis labels grow with the text size; give the plot room at accessibility sizes
    size.isAccessibilitySize ? 200 : (Metrics.isPhone ? 96 : 160)
}

/// The x axis of every plan chart: weeks 1 to 12, labelled at 1, 4, 8 and 12.
private let weekTicks = [1, 4, 8, 12]

/// Empty space at both ends of the week scale, so the centred end labels ("W1", "W12") and the last "retest" tag fit.
/// The scale itself is inset, so the labels stay under their weeks.
private func weekAxisRoom(_ size: DynamicTypeSize) -> CGFloat { size.isAccessibilitySize ? 36 : 18 }

// MARK: - Rating control

/// One check-in question: five 48 pt discs, the selected one filled with the text colour (no hue), "poor" and "great" under the ends.
/// Tap the selected disc again to clear it.
@MainActor
struct RatingRow: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let question: CheckInQuestion
    let value: Int?
    let monday: Day

    @ScaledMetric(relativeTo: .title2) private var disc: CGFloat = 48
    private let gap: CGFloat = Space.s
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .firstTextBaseline) {
                Text(question.name).etv(.itemName).foregroundColor(Color.etv.textPrimary)
                Spacer(minLength: Space.s)
                if value == nil { Text("Not rated").etv(.caption).foregroundColor(Color.etv.textSecondary) }
            }
            VStack(alignment: .leading, spacing: Space.xs) {
                // five discs of 48 pt in a row; at accessibility sizes they grow, so they wrap to a second row instead of leaving the screen
                (typeSize.isAccessibilitySize ? AnyLayout(FlowLayout(spacing: gap)) : AnyLayout(HStackLayout(spacing: gap))) {
                    ForEach(1...5, id: \.self) { v in discButton(v) }
                }
                HStack {
                    Text("poor")
                    Spacer()
                    Text("great")
                }
                .etv(.caption).foregroundColor(Color.etv.textSecondary)
                .frame(maxWidth: disc * 5 + gap * 4)
                .accessibilityHidden(true)
            }
        }
        .padding(.vertical, Space.xs)
    }

    private func discButton(_ v: Int) -> some View {
        let on = value == v
        return Button {
            model.act(.rate(question: question.key, value: v, viewing: monday))
        } label: {
            Text("\(v)").etv(.numeralM)
                .foregroundColor(on ? Color.etv.background : Color.etv.textPrimary)
                .frame(width: disc, height: disc)
                .background(Circle().fill(on ? Color.etv.textPrimary : Color.clear))
                .overlay(Circle().strokeBorder(on ? Color.clear : Color.etv.tickRing, lineWidth: 2))
                .scaleEffect(on ? 1.08 : 1)
                .animation(Motion.resolved(.easeOut(duration: 0.12), reduceMotion: reduceMotion), value: on)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help("\(question.name): \(v) of 5")
        .accessibilityLabel("\(question.name), \(v) of 5")
        .accessibilityIdentifier("rate-\(question.key)-\(v)")
        .accessibilityValue(on ? "on" : "off")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: - Rating trend card

/// One rating over the plan: dots for each check-in, the 3-week trailing mean as the line, the latest value and the change in words.
@MainActor
struct TrendCard: View {
    @EnvironmentObject var model: AppModel
    let trend: RatingTrend
    var lastWeek: Int = 12
    @State private var selected: Int?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text(trend.name).etv(.itemName).foregroundColor(Color.etv.textPrimary)
                Spacer(minLength: Space.s)
                if let w = selected, let p = trend.points.first(where: { $0.week == w }) {
                    Text("Week \(w): \(chartNumber(p.value))").etv(.subhead).foregroundColor(Color.etv.textSecondary)
                } else if let l = trend.latest {
                    Text(chartNumber(l.value)).etv(.numeralM).foregroundColor(Color.etv.textPrimary)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(trend.summary)
            if !trend.changeText.isEmpty {
                Label { Text(trend.changeText) } icon: { Image(systemName: arrow) }
                    .etv(.subhead).foregroundColor(Color.etv.textSecondary)
                    .accessibilityHidden(true)
            }
            chart
                .frame(height: chartHeight(typeSize))
                // the "retest" tags sit above the plot; with no change line there, they would run into the score
                .padding(.top, trend.changeText.isEmpty && !typeSize.isAccessibilitySize ? Space.l : 0)
                .accessibilityChartDescriptor(RatingChartDescriptor(trend: trend, lastWeek: lastWeek))
            if trend.points.isEmpty {
                Text("Nothing rated yet. Rate it in the check-in and the dot lands here.").etv(.caption).foregroundColor(Color.etv.textSecondary)
            } else if !trend.hasTrend {
                Text("Trends start after 3 check-ins").etv(.caption).foregroundColor(Color.etv.textSecondary)
            }
            if trend.backWarning {
                HStack(alignment: .top, spacing: Space.s) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Color.etv.warning).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text("Back comfort is down 1 or more. Read Back care before the next hinge day.")
                            .etv(.callout).foregroundColor(Color.etv.textPrimary).fixedSize(horizontal: false, vertical: true)
                        Button { model.section = .back } label: {
                            Text(NavSection.back.title).etv(.subhead).foregroundColor(Color.etv.accent)
                                .frame(minHeight: Tap.minimum).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("trend-back-care")
                    }
                }
            }
        }
        .padding(Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(Color.etv.surface))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.etv.separator, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("trend-" + trend.key)
    }

    private var arrow: String {
        guard let c = trend.change, abs(c) >= 0.05 else { return "arrow.right" }
        return c > 0 ? "arrow.up.right" : "arrow.down.right"
    }

    private var chart: some View {
        Chart {
            ForEach([1.0, 3.0, 5.0], id: \.self) { y in
                RuleMark(y: .value("Rating", y)).foregroundStyle(Color.etv.separator).lineStyle(StrokeStyle(lineWidth: 1))
            }
            ForEach([8, 12].filter { $0 <= lastWeek }, id: \.self) { w in
                // the "retest" tags would overlap the change line above at accessibility sizes; the dashed line stays
                if typeSize.isAccessibilitySize {
                    RuleMark(x: .value("Week", w))
                        .foregroundStyle(Color.etv.textTertiary)
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                } else {
                    RuleMark(x: .value("Week", w))
                        .foregroundStyle(Color.etv.textTertiary)
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        .annotation(position: .top, alignment: .center) {
                            Text("retest").etv(.caption).foregroundColor(Color.etv.textSecondary)
                        }
                }
            }
            ForEach(trend.points, id: \.week) { p in
                PointMark(x: .value("Week", p.week), y: .value("Rating", p.value))
                    .foregroundStyle(Color.etv.textTertiary)
                    .symbolSize(28)
            }
            ForEach(Array(trend.segments.enumerated()), id: \.offset) { i, seg in
                ForEach(seg, id: \.week) { p in
                    LineMark(x: .value("Week", p.week), y: .value("Trend", p.value), series: .value("Run", i))
                        .foregroundStyle(Color.etv.chartTrend)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        .interpolationMethod(.linear)
                }
            }
            if let last = trend.segments.last?.last {
                PointMark(x: .value("Week", last.week), y: .value("Trend", last.value))
                    .foregroundStyle(Color.etv.chartTrend)
                    .symbolSize(44)
            }
            if let w = selected {
                RuleMark(x: .value("Week", w)).foregroundStyle(Color.etv.tickRing).lineStyle(StrokeStyle(lineWidth: 1))
            }
        }
        .chartXScale(domain: 1...lastWeek, range: .plotDimension(padding: weekAxisRoom(typeSize)))
        .chartYScale(domain: 1...5)
        .chartXAxis {
            AxisMarks(values: weekTicks.filter { $0 <= lastWeek }) { v in
                // collision handling off: it drops labels, and the four fit at accessibility sizes
                AxisValueLabel(anchor: .top, collisionResolution: .disabled) {
                    if let w = v.as(Int.self) { Text("W\(w)").etv(.caption).foregroundColor(Color.etv.textSecondary) }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: [1, 3, 5]) { v in
                AxisValueLabel {
                    if let n = v.as(Int.self) { Text("\(n)").etv(.caption).foregroundColor(Color.etv.textSecondary) }
                }
            }
        }
        .chartOverlay { proxy in
            GeometryReader { g in
                Rectangle().fill(Color.clear).contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let p): selected = week(at: p, proxy, g)
                        case .ended: selected = nil
                        }
                    }
                    .gesture(SpatialTapGesture().onEnded { e in
                        let w = week(at: e.location, proxy, g)
                        selected = (w == selected) ? nil : w
                    })
            }
        }
    }

    /// The rated week nearest the pointer, if any.
    private func week(at p: CGPoint, _ proxy: ChartProxy, _ g: GeometryProxy) -> Int? {
        let origin = g[proxy.plotAreaFrame].origin
        guard let x = proxy.value(atX: p.x - origin.x, as: Double.self) else { return nil }
        return trend.points.min(by: { abs(Double($0.week) - x) < abs(Double($1.week) - x) }).flatMap { abs(Double($0.week) - x) <= 1 ? $0.week : nil }
    }
}

/// Audio graph for a rating chart.
struct RatingChartDescriptor: AXChartDescriptorRepresentable {
    let trend: RatingTrend
    let lastWeek: Int
    func makeChartDescriptor() -> AXChartDescriptor {
        let x = AXNumericDataAxisDescriptor(title: "Week", range: 1...Double(lastWeek), gridlinePositions: weekTicks.map(Double.init)) { "Week \(Int($0))" }
        let y = AXNumericDataAxisDescriptor(title: trend.name, range: 1...5, gridlinePositions: [1, 3, 5]) { "\(chartNumber($0)) of 5" }
        let raw = AXDataSeriesDescriptor(name: "Check-ins", isContinuous: false,
                                         dataPoints: trend.points.map { AXDataPoint(x: Double($0.week), y: $0.value) })
        let line = AXDataSeriesDescriptor(name: "3-week average", isContinuous: true,
                                          dataPoints: trend.segments.flatMap { $0 }.map { AXDataPoint(x: Double($0.week), y: $0.value) })
        return AXChartDescriptor(title: trend.name, summary: trend.summary, xAxis: x, yAxis: y, additionalAxes: [], series: [raw, line])
    }
}

// MARK: - Working weight

/// A lift's working weight over the plan: a step line (a weight is a decision, not a measurement, so no smoothing) and a dot per session.
@MainActor
struct LiftTrendCard: View {
    let trend: LiftTrend
    var lastWeek: Int = 12
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text(trend.name).etv(.itemName).foregroundColor(Color.etv.textPrimary)
                Spacer(minLength: Space.s)
                if let l = trend.points.last {
                    HStack(alignment: .firstTextBaseline, spacing: Space.xxs) {
                        Text(chartNumber(l.weight)).etv(.numeralM).foregroundColor(Color.etv.textPrimary)
                        Text(trend.unit).etv(.caption).foregroundColor(Color.etv.textSecondary)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(trend.summary)
            Chart {
                ForEach(Array(trend.points.enumerated()), id: \.offset) { _, p in
                    LineMark(x: .value("Week", p.weekPosition), y: .value("Weight", p.weight))
                        .foregroundStyle(Color.etv.chartTrend)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        .interpolationMethod(.stepEnd)
                    PointMark(x: .value("Week", p.weekPosition), y: .value("Weight", p.weight))
                        .foregroundStyle(Color.etv.textTertiary)
                        .symbolSize(28)
                }
            }
            .chartXScale(domain: 1...Double(lastWeek + 1), range: .plotDimension(padding: weekAxisRoom(typeSize)))
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXAxis {
                AxisMarks(values: weekTicks.filter { $0 <= lastWeek }.map(Double.init)) { v in
                    AxisValueLabel(anchor: .top, collisionResolution: .disabled) {
                        if let w = v.as(Double.self) { Text("W\(Int(w))").etv(.caption).foregroundColor(Color.etv.textSecondary) }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                    AxisGridLine().foregroundStyle(Color.etv.separator)
                    AxisValueLabel().foregroundStyle(Color.etv.textSecondary)
                }
            }
            .frame(height: chartHeight(typeSize))
            .accessibilityChartDescriptor(LiftChartDescriptor(trend: trend, lastWeek: lastWeek))
        }
        .padding(Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(Color.etv.surface))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.etv.separator, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("lift-trend-" + trend.key)
    }
}

/// Audio graph for a working-weight chart.
struct LiftChartDescriptor: AXChartDescriptorRepresentable {
    let trend: LiftTrend
    let lastWeek: Int
    func makeChartDescriptor() -> AXChartDescriptor {
        let ws = trend.points.map(\.weight)
        let lo = ws.min() ?? 0, hi = max(ws.max() ?? 1, lo + 1)
        let x = AXNumericDataAxisDescriptor(title: "Week", range: 1...Double(lastWeek + 1), gridlinePositions: []) { "Week \(Int($0))" }
        let y = AXNumericDataAxisDescriptor(title: "Weight", range: lo...hi, gridlinePositions: []) { "\(chartNumber($0)) \(trend.unit)" }
        let s = AXDataSeriesDescriptor(name: trend.name, isContinuous: false,
                                       dataPoints: trend.points.map { AXDataPoint(x: $0.weekPosition, y: $0.weight) })
        return AXChartDescriptor(title: trend.name, summary: trend.summary, xAxis: x, yAxis: y, additionalAxes: [], series: [s])
    }
}

// MARK: - Longest run (12 weeks)

/// One horizontal bar per week, labelled at its end; this week in the accent colour, the rest in the trend ink. No axis, no grid.
@MainActor
struct RunChart: View {
    let bars: [PlanEngine.LongestRunBar]
    let easyWeeks: Set<Int>
    @ScaledMetric(relativeTo: .caption) private var rowHeight: CGFloat = 26

    var body: some View {
        Chart {
            ForEach(bars, id: \.week) { b in
                BarMark(x: .value("Minutes", b.minutes), y: .value("Week", "W\(b.week)"), height: .fixed(14))
                    .foregroundStyle(b.isCurrent ? Color.etv.accent : Color.etv.chartTrend)
                    .opacity(easyWeeks.contains(b.week) && !b.isCurrent ? 0.55 : 1)
                    .cornerRadius(3)
                    .annotation(position: .trailing, alignment: .leading, spacing: Space.xs) {
                        Text(b.label + (easyWeeks.contains(b.week) ? ", easy" : "") + (b.isCurrent ? ", now" : ""))
                            .etv(.caption).foregroundColor(b.isCurrent ? Color.etv.textPrimary : Color.etv.textSecondary)
                            .fixedSize()
                    }
            }
        }
        .chartXScale(domain: 0...44)       // room for the label after the longest bar (30 min)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(preset: .extended, position: .leading) { v in       // beside the bars; the default draws the labels over them
                AxisValueLabel {
                    if let s = v.as(String.self) { Text(s).etv(.caption).foregroundColor(Color.etv.textSecondary) }
                }
            }
        }
        .frame(height: CGFloat(bars.count) * rowHeight)
        .accessibilityChartDescriptor(RunChartDescriptor(bars: bars))
    }
}

struct RunChartDescriptor: AXChartDescriptorRepresentable {
    let bars: [PlanEngine.LongestRunBar]
    func makeChartDescriptor() -> AXChartDescriptor {
        let x = AXCategoricalDataAxisDescriptor(title: "Week", categoryOrder: bars.map { "Week \($0.week)" })
        let y = AXNumericDataAxisDescriptor(title: "Longest run", range: 0...30, gridlinePositions: []) { "\(chartNumber($0)) minutes" }
        let s = AXDataSeriesDescriptor(name: "Longest run", isContinuous: false,
                                       dataPoints: bars.map { AXDataPoint(x: "Week \($0.week)", y: $0.minutes, additionalValues: [], label: $0.label) })
        return AXChartDescriptor(title: "Longest run, week by week", summary: "From \(bars.first?.label ?? "") in week 1 to \(bars.last?.label ?? "") in week \(bars.last?.week ?? 12).",
                                 xAxis: x, yAxis: y, additionalAxes: [], series: [s])
    }
}
