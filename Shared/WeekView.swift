import SwiftUI
import EarnTheViewCore

/// Week: seven whole-row buttons (date, the sessions as glyph + short name, a done count), then the week's cards and the easy-week switch.
@MainActor
struct WeekView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let engine = model.engine
        let screen = engine.weekScreen(containing: model.viewing)

        ScrollView {
            VStack(spacing: 0) {
                Band(header: screen.header) {
                    WeekStepper(previous: { model.moveWeek(by: -1) }, current: { model.goToday() }, next: { model.moveWeek(by: 1) })
                }
                Column {
                    VStack(spacing: 0) {
                        #if os(macOS)
                        WeekColumnHeader()
                        #endif
                        ForEach(Array(screen.rows.enumerated()), id: \.element.day) { i, row in
                            if i > 0 { Rectangle().fill(Color.etv.separator).frame(height: 1) }
                            WeekDayRow(row: row, plan: engine.plan(for: row.day), morning: engine.dayProgress(row.day),
                                       evening: engine.dayProgress(row.day, evening: true), isPast: row.day < engine.today) {
                                model.show(day: row.day)
                            }
                        }
                    }
                    .background(Color.etv.surface)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.etv.separator, lineWidth: 1))

                    if screen.hasWeekCards {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: Space.m, alignment: .top)], alignment: .leading, spacing: Space.m) {
                            ForEach(screen.cards, id: \.title) { c in
                                VStack(alignment: .leading, spacing: Space.xs) {
                                    Text(c.title).etv(.title3).foregroundColor(Color.etv.textPrimary)
                                    Text(c.body.withoutDots).etv(.body).foregroundColor(Color.etv.textPrimary)
                                    if let b = c.bodyHTML { RichText(b, style: .callout) }
                                    Hint(c.hintHTML)
                                }
                                .padding(Space.m)
                                .frame(maxWidth: .infinity, alignment: .topLeading)
                                .overlay(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).strokeBorder(Color.etv.separator, lineWidth: 1))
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
}

/// One day of the week as a single button: "Mon 21", the morning sessions as kind glyph + short name, the evening on its own line,
/// and the done count on the right ("12 of 17", or a check when everything was done). Today has an accent bar and a "Today" tag.
@MainActor
struct WeekDayRow: View {
    let row: PlanEngine.WeekRow
    let plan: DayPlan
    let morning: EarnTheViewCore.Progress
    let evening: EarnTheViewCore.Progress
    let isPast: Bool
    let action: () -> Void
    @State private var hovering = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var names: [String] { row.morning.components(separatedBy: " + ") }

    var body: some View {
        Button(action: action) {
            // at accessibility sizes the date, the sessions and the count stack instead of sharing one line
            (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s)) : AnyLayout(HStackLayout(alignment: .top, spacing: Space.m))) {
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
                .frame(width: typeSize.isAccessibilitySize ? nil : 64, alignment: .leading)

                // columns on the Mac (under `WeekColumnHeader`), one stack on the iPhone
                (Metrics.isPhone ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xs)) : AnyLayout(HStackLayout(alignment: .top, spacing: Space.m))) {
                    FlowLayout(spacing: Space.m) {
                        ForEach(Array(plan.morning.enumerated()), id: \.offset) { i, s in
                            sessionTag(SessionKind(sessionID: s.id), i < names.count ? names[i] : s.title)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Group {
                        if let e = row.evening {
                            sessionTag(.evening, e)
                        } else {
                            Text("Free evening").etv(.subhead).foregroundColor(Color.etv.textSecondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                count.frame(width: Metrics.isPhone ? nil : 110, alignment: .trailing)
            }
            .padding(.vertical, Space.m).padding(.leading, Space.l).padding(.trailing, Space.m)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(hovering ? Color.etv.elevatedSurface.opacity(0.6) : Color.clear)
            .overlay(alignment: .leading) {
                if row.isToday { Rectangle().fill(Color.etv.accent).frame(width: 3) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        #if os(macOS)
        .modifier(MacRowStates(hoverFill: false))
        #endif
        .help("Open \(row.day.longText) in Today")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("week-day-" + row.day.iso)
    }

    private func sessionTag(_ kind: SessionKind, _ name: String) -> some View {
        HStack(spacing: Space.xs) {
            Image(systemName: kind.symbol).font(.system(size: 13, weight: .semibold)).foregroundColor(kind.color).accessibilityHidden(true)
            Text(name).etv(.subhead).foregroundColor(Color.etv.textPrimary)
        }
    }

    @ViewBuilder private var count: some View {
        let allDone = morning.total > 0 && morning.done >= morning.total && evening.done >= evening.total
        VStack(alignment: .trailing, spacing: Space.xxs) {
            if allDone && (isPast || row.isToday) {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 24)).foregroundColor(Color.etv.success)
                Text("done").etv(.caption).foregroundColor(Color.etv.textSecondary)
            } else if morning.total > 0 {
                HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                    Text("\(morning.done)").etv(.numeralM)
                        .foregroundColor(isPast && morning.done == 0 ? Color.etv.textSecondary : Color.etv.textPrimary)
                    Text("of \(morning.total)").etv(.caption).foregroundColor(Color.etv.textSecondary)
                }
                if evening.total > 0 {
                    Text("Evening \(evening.done) of \(evening.total)").etv(.caption).foregroundColor(Color.etv.textSecondary)
                }
            }
        }
        .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
    }

    private var spoken: String {
        var parts = [row.day.longText + (row.isToday ? ", today" : "")]
        parts.append(names.joined(separator: " and "))
        parts.append(row.evening.map { "Evening, \($0)" } ?? "Free evening")
        if morning.total > 0 { parts.append("\(morning.done) of \(morning.total) done" + (evening.total > 0 ? ", evening \(evening.done) of \(evening.total)" : "")) }
        return parts.joined(separator: ". ") + "."
    }
}

#if os(macOS)
/// The headings of the Mac's Week columns; widths and padding match `WeekDayRow`.
private struct WeekColumnHeader: View {
    var body: some View {
        HStack(spacing: Space.m) {
            Text("Day").frame(width: 64, alignment: .leading)
            Text("Morning").frame(maxWidth: .infinity, alignment: .leading)
            Text("Evening").frame(maxWidth: .infinity, alignment: .leading)
            Text("Done").frame(width: 110, alignment: .trailing)
        }
        .etv(.caption).foregroundColor(Color.etv.textSecondary)
        .padding(.vertical, Space.s).padding(.leading, Space.l).padding(.trailing, Space.m)
        Rectangle().fill(Color.etv.separator).frame(height: 1)
    }
}
#endif
