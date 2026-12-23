import SwiftUI
import EarnTheViewCore

/// The Today page: the day's sessions, a way to change day. (The timer sheet lives in `WatchRoot`.)
struct TodayList: View {
    @EnvironmentObject private var model: WatchModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var path: [String] = WatchDemo.isOn && WatchDemo.tab == "session" ? ["gym"] : []

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if let screen = model.screen {
                    list(screen)
                } else {
                    NotSyncedView()
                }
            }
            .abovePageDots()
            .navigationTitle(model.screen?.title ?? "Earn the View")
            .tint(WT.accent)
            .navigationDestination(for: String.self) { sessionId in
                SessionView(sessionId: sessionId)
            }
        }
    }

    private func list(_ s: WatchToday) -> some View {
        // At accessibility text sizes the week line goes under the ring, where it has the full width.
        let header = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 10))
        return List {
            Section { TimerChip().listRowBackground(Color.clear) }
            Section {
                header {
                    WatchRing(fraction: s.total > 0 ? Double(s.done) / Double(s.total) : 0, size: 58, line: 8) {
                        Text("\(s.done)/\(s.total)").watchDisplay(17, .semibold)
                            .lineLimit(1).minimumScaleFactor(0.5).padding(8)
                    }
                    Text(s.weekLine.onLines).font(Fonts.body(13, .medium)).foregroundStyle(WT.sage).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(s.done) of \(s.total) done. \(s.weekLine.withoutDots)")
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 0))
            }
            Section {
                ForEach(s.morning) { SessionRow(session: $0) }
            } header: { sectionHeader("Morning") }
            if !s.evening.isEmpty {
                Section {
                    ForEach(s.evening) { SessionRow(session: $0) }
                } header: { sectionHeader("Evening") }
            } else if let free = s.eveningFreeLine {
                Section { Text(free).font(Fonts.body(13)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.clear) }
            }
            Section {
                DayNav()
                LastSyncedLine().listRowBackground(Color.clear)
                if model.pendingCount > 0 {
                    Label("\(model.pendingCount) waiting for iPhone", systemImage: "iphone.slash").font(Fonts.body(13)).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func sectionHeader(_ t: String) -> some View {
        Text(t).watchDisplay(16, .semibold).foregroundStyle(WT.accent).accessibilityAddTraits(.isHeader)
    }
}

private struct SessionRow: View {
    let session: WatchSession
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        // At accessibility text sizes the ring goes under the words, so long names are not broken mid-word.
        let large = typeSize.isAccessibilitySize
        let layout = large
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        return NavigationLink(value: session.id) {
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.title).watchDisplay(20).fixedSize(horizontal: false, vertical: true)
                    Text(session.mins).font(Fonts.body(12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                if !large { Spacer(minLength: 0) }
                WatchRing(fraction: session.total > 0 ? Double(session.done) / Double(session.total) : 0, size: 36, line: 5,
                          color: session.isComplete ? WT.green : WT.accent) {
                    if session.isComplete { Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(WT.green) }
                    else {
                        Text("\(session.done)/\(session.total)").watchDisplay(12, .semibold)
                            .lineLimit(1).minimumScaleFactor(0.5).padding(5)
                    }
                }
            }
        }
        .listRowBackground(WatchRowBackground(highlighted: session.isComplete))
        .accessibilityLabel("\(session.title), \(session.done) of \(session.total) done")
    }
}

/// − day / Today / + day.
private struct DayNav: View {
    @EnvironmentObject private var model: WatchModel
    var body: some View {
        HStack {
            Button { model.moveDay(by: -1) } label: { Image(systemName: "chevron.left") }
                .disabled(!model.canMove(by: -1))
                .accessibilityLabel("Previous day")
            Button { model.goToday() } label: { Text("Today").font(Fonts.body(14, .semibold)).lineLimit(1).minimumScaleFactor(0.6) }
                .disabled(model.screen?.isToday ?? true)
            Button { model.moveDay(by: 1) } label: { Image(systemName: "chevron.right") }
                .disabled(!model.canMove(by: 1))
                .accessibilityLabel("Next day")
        }
        .buttonStyle(.bordered)
        .listRowBackground(Color.clear)
    }
}

/// Shown until the phone has sent data once.
struct NotSyncedView: View {
    @EnvironmentObject private var model: WatchModel
    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Image(systemName: "iphone.and.arrow.forward").font(.title2).foregroundStyle(.secondary).accessibilityHidden(true)
                Text("Not synced yet").font(.headline).accessibilityAddTraits(.isHeader)
                Text("Open Earn the View on your iPhone. Your plan appears here after the first sync.")
                    .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
                if !model.connectionNote.isEmpty {
                    Text(model.connectionNote).font(.caption2).foregroundStyle(.secondary)
                }
                Button("Check again") { model.checkAgain() }
            }
            .padding(.horizontal, 4)
        }
    }
}
