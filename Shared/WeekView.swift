import SwiftUI
import EarnTheViewCore

@MainActor
struct WeekView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let engine = model.engine
        let screen = engine.weekScreen(containing: model.viewing)

        ScrollView {
            VStack(spacing: 0) {
                Band(header: screen.header) {
                    DayNav(previousLabel: TodayText.previousWeek, middleTitle: TodayText.thisWeekButton, nextLabel: TodayText.nextWeek,
                           previous: { model.moveWeek(by: -1) }, middle: { model.goToday() }, next: { model.moveWeek(by: 1) })
                }
                Column {
                    Card {
                        if Metrics.isPhone { phoneRows(screen) } else { tableRows(screen) }
                    }
                    if screen.hasWeekCards {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 12, alignment: .top)], alignment: .leading, spacing: 12) {
                            ForEach(screen.cards, id: \.title) { c in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(c.title).font(displayFont(21))
                                    Text(c.body.withoutDots).font(Fonts.body(16))
                                    if let b = c.bodyHTML { InlineText(b) }
                                    Hint(c.hintHTML)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .topLeading)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                            }
                        }
                        HStack {
                            ActionButton(title: screen.easyButtonTitle, id: "week-easy") { model.act(.toggleEasyWeek(monday: screen.monday)) }
                            Spacer()
                        }
                        Hint(screen.easyHint)
                    }
                }
            }
        }
        .dismissKeyboardOnScroll()
        .background(Theme.bg)
        .screenTitle(NavSection.week.title)
    }

    /// Mac: one table.
    private func tableRows(_ screen: PlanEngine.WeekScreen) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 0) {
            GridRow {
                ForEach(ScreenText.weekColumns, id: \.self) { Text($0).font(Fonts.body(14, .semibold)).foregroundColor(Theme.mute) }
            }
            .padding(.vertical, 8)
            ForEach(screen.rows, id: \.day) { row in
                Divider().gridCellUnsizedAxes(.horizontal)
                GridRow {
                    dayButton(row)
                    Text(row.morning).font(Fonts.body(16))
                    eveningText(row)
                    Text(row.doneText.withoutDots).font(Fonts.body(16))
                }
                .padding(.vertical, 8)
                .background(row.isToday ? Theme.todayRow : Color.clear)
            }
        }
    }

    /// Phone: each day is a small block (the four columns would not fit).
    private func phoneRows(_ screen: PlanEngine.WeekScreen) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(screen.rows.enumerated()), id: \.element.day) { i, row in
                if i > 0 { Divider() }
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        dayButton(row)
                        Spacer()
                        Text(row.doneText.withoutDots).font(Fonts.body(14)).foregroundColor(Theme.mute)
                    }
                    Text(row.morning).font(Fonts.body(16))
                    eveningText(row)
                }
                .padding(.vertical, 8).padding(.horizontal, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(row.isToday ? Theme.todayRow : Color.clear)
            }
        }
    }

    private func dayButton(_ row: PlanEngine.WeekRow) -> some View {
        Button { model.show(day: row.day) } label: {
            Text(row.label).font(Fonts.body(16, .semibold)).underline().contentShape(Rectangle())
        }.buttonStyle(.plain)
        .accessibilityIdentifier("week-day-" + row.day.iso)
    }

    @ViewBuilder
    private func eveningText(_ row: PlanEngine.WeekRow) -> some View {
        if let e = row.evening { Text(e).font(Fonts.body(16)) }
        else { Text(ScreenText.freeEvening).font(Fonts.body(16)).foregroundColor(Theme.mute) }
    }
}
