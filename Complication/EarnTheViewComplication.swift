import SwiftUI
import WidgetKit

/// A static complication: it shows today's weekday (computed from the date, no shared storage) and opens the app on tap.
/// It does not show plan data: that would need an App Group, which this project avoids so it installs with a free Apple ID.
struct DayEntry: TimelineEntry {
    let date: Date
}

struct DayProvider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry { DayEntry(date: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) { completion(DayEntry(date: Date())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let now = Date()
        let midnight = Calendar.current.startOfDay(for: now).addingTimeInterval(86_400)
        completion(Timeline(entries: [DayEntry(date: now)], policy: .after(midnight)))
    }
}

struct ComplicationView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DayEntry

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text("Earn the View").font(.headline)
                Text(entry.date, format: .dateTime.weekday(.wide)).font(.body)
                Text("Open today's plan").font(.footnote).foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .accessoryInline:
            Text("Earn the View")
        case .accessoryCorner:
            Image(systemName: "mountain.2.fill").widgetLabel("Today")
        default:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "mountain.2.fill").font(.title3)
            }
        }
    }
}

@main
struct EarnTheViewComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EarnTheViewToday", provider: DayProvider()) { entry in
            ComplicationView(entry: entry)
        }
        .configurationDisplayName("Earn the View")
        .description("Opens today's plan.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline, .accessoryCorner])
    }
}
