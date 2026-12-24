import SwiftUI
import EarnTheViewCore

/// The third column of the Today screen on a wide window: the picked row, or the next unticked item,
/// with its big demo, cue, steps, why and the running timer.
@MainActor
struct NowPanel: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.m) {
                if let n = model.selectedItem ?? model.nextItem {
                    content(n)
                } else {
                    Text(model.nowItems.isEmpty ? "Nothing planned for this day." : "Everything on this day is ticked. Nice work.")
                        .etv(.callout).foregroundColor(Color.etv.textSecondary)
                }
                NowTimer(bar: model.timerBar)
            }
            .padding(Space.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.etv.background)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("now-panel")
    }

    @ViewBuilder
    private func content(_ n: NowItem) -> some View {
        let item = n.item
        let gifs = GIFLibrary.available(item.demos ?? [])
        HStack {
            Text(model.selectedItem == nil ? "Up next" : "Selected").etv(.subhead).foregroundColor(Color.etv.textSecondary)
            Spacer(minLength: Space.s)
            if model.selectedItem != nil {
                Button("Show up next") { model.selectedKey = nil }.accessibilityIdentifier("now-clear")
            }
        }
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            if let lab = item.label, !lab.isEmpty { Text(lab).etv(.title2).foregroundColor(Color.etv.accent) }
            Text(item.name).etv(.title2).foregroundColor(Color.etv.textPrimary).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        RichText(item.dose, style: .dose, color: Color.etv.accent)
        if let g = gifs.first {
            GIFView(id: g)
                .accessibilityLabel("Demonstration: \(PlanEngine.demoName(g)), \(GIFLibrary.caption(g).components(separatedBy: ", ").last ?? "photo")")
                .frame(maxWidth: 360)
                .aspectRatio(GIFLibrary.aspect(g), contentMode: .fit)
                .background(Color.etv.gifMat)
                .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        if let cue = item.cue, !cue.isEmpty { RichText(cue, style: .callout, color: Color.etv.textSecondary) }
        if let link = item.link, let url = URL(string: link) { Link(item.name, destination: url).foregroundColor(Color.etv.accent) }
        ItemDetails(item: item, gifs: gifs)
    }
}

/// The running timer, as digits and a phase line (the dock below the window has the buttons).
private struct NowTimer: View {
    @ObservedObject var bar: TimerBarModel
    var body: some View {
        if let d = bar.display {
            VStack(alignment: .leading, spacing: 0) {
                Divider().padding(.vertical, Space.s)
                Text(d.phase).etv(.subhead).foregroundColor(Color.etv.textSecondary)
                Text(d.time).font(Fonts.digits(44)).foregroundColor(Color.etv.textPrimary)
                    .accessibilityLabel("\(d.phase), \(d.time) left")
                    .accessibilityAddTraits(.updatesFrequently)
                Text(d.next).etv(.caption).foregroundColor(Color.etv.textSecondary)
            }
            .accessibilityIdentifier("now-timer")
        }
    }
}
