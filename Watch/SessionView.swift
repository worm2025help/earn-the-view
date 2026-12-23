import SwiftUI
import EarnTheViewCore

/// One session's items with big tick buttons.
struct SessionView: View {
    @EnvironmentObject private var model: WatchModel
    let sessionId: String

    private var session: WatchSession? {
        guard let s = model.screen else { return nil }
        return (s.morning + s.evening).first { $0.id == sessionId }
    }

    var body: some View {
        Group {
            if let session = session {
                List {
                    Section {
                        Text(session.title).font(Fonts.display(21)).fixedSize(horizontal: false, vertical: true)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 4))
                        HStack(spacing: 8) {
                            WatchRing(fraction: session.total > 0 ? Double(session.done) / Double(session.total) : 0, size: 44, line: 6,
                                      color: session.isComplete ? WT.green : WT.accent) {
                                Text("\(session.done)/\(session.total)").font(Fonts.display(14, .semibold))
                            }
                            Text(session.mins).font(Fonts.body(13, .medium)).foregroundStyle(WT.sage)
                        }
                        .listRowBackground(Color.clear)
                        if let note = session.swapNote { Text(note).font(Fonts.body(12)) }
                    }
                    ForEach(session.items) { ItemRowWatch(item: $0) }
                    if let rest = session.restTimer {
                        Button { model.startTimer(rest) } label: {
                            Label("Rest 1:30", systemImage: "timer").font(Fonts.body(15, .semibold))
                        }
                    }
                }
                .navigationTitle("")
            } else {
                Text("Nothing here for this day.").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}
