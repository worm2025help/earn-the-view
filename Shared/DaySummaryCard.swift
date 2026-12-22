import SwiftUI
#if os(iOS)
import UIKit
#endif
import EarnTheViewCore

/// "Done." at the top of Today once every morning item is ticked: what was lifted, what changes next time, what is tomorrow (05 §3).
/// Everything comes from `PlanEngine.dayCompleteSummary`; nothing here is stored. Un-tick an item and the card goes away.
@MainActor
struct DaySummaryCard: View {
    @EnvironmentObject var model: AppModel
    let day: Day
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        if let s = model.engine.dayCompleteSummary(for: day) {
            content(s)
                .opacity(shown ? 1 : 0)
                .offset(y: shown || reduceMotion ? 0 : 8)
                .onAppear {
                    if reduceMotion { shown = true } else { withAnimation(Motion.summary) { shown = true } }
                    #if os(iOS)
                    UIAccessibility.post(notification: .announcement, argument: "Day complete")
                    #endif
                }
        }
    }

    private func content(_ s: DayCompleteSummary) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            header(s)
            sessionLines(s)
            if !s.lifts.isEmpty { liftRows(s.lifts) }
            footer(s)
        }
        .padding(Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(Color.etv.surface))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.etv.success, lineWidth: 1.5))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("day-summary")
    }

    private func header(_ s: DayCompleteSummary) -> some View {
        let isToday = day == model.engine.today
        let title: String = isToday ? "Done. \(s.done) of \(s.total)." : "\(day.longText): \(s.done) of \(s.total)"
        return HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 24)).foregroundColor(Color.etv.success).accessibilityHidden(true)
            Text(title).etv(.title1).foregroundColor(Color.etv.textPrimary).accessibilityAddTraits(.isHeader)
        }
    }

    private func sessionLines(_ s: DayCompleteSummary) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            ForEach(s.sessions, id: \.self) { t in
                Text(t.withoutDots).etv(.itemName).foregroundColor(Color.etv.textPrimary)
            }
            if s.isEasyWeek { Text("Easy week, completed.").etv(.subhead).foregroundColor(Color.etv.textSecondary) }
        }
    }

    private func liftRows(_ lifts: [DayCompleteSummary.Lift]) -> some View {
        VStack(spacing: 0) {
            ForEach(lifts, id: \.key) { l in liftRow(l) }
        }
    }

    private func liftRow(_ l: DayCompleteSummary.Lift) -> some View {
        var spoken = l.name
        if !l.weightText.isEmpty { spoken += ", " + l.weightText }
        if let p = l.progression { spoken += ", " + p }
        return HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(l.name).etv(.body).foregroundColor(Color.etv.textPrimary)
            Spacer(minLength: Space.s)
            if !l.weightText.isEmpty { Text(l.weightText).etv(.numeralM).foregroundColor(Color.etv.textPrimary) }
            if let p = l.progression {
                HStack(spacing: Space.xxs) {
                    Image(systemName: "arrow.up").accessibilityHidden(true)
                    Text(p)
                }
                .etv(.caption).foregroundColor(Color.etv.achievement)
            }
        }
        .padding(.vertical, Space.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private func footer(_ s: DayCompleteSummary) -> some View {
        let isToday = day == model.engine.today
        return VStack(alignment: .leading, spacing: Space.s) {
            if let n = s.progressionNote { line(n, .body) }
            if !s.tomorrow.isEmpty { line("Tomorrow: " + s.tomorrow + ".", .callout) }
            if let e = s.eveningOpen { line("Tonight: " + e + ".", .callout) }
            if isToday { Text("Stop here. Eat. Sleep.").etv(.subhead).foregroundColor(Color.etv.textSecondary) }
        }
    }

    private func line(_ t: String, _ style: ETVTextStyle) -> some View {
        Text(t).etv(style).foregroundColor(Color.etv.textPrimary).fixedSize(horizontal: false, vertical: true)
    }
}
