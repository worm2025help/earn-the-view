import SwiftUI
import EarnTheViewCore

/// Root screen: today's sessions, a way to change day, and the full-screen timer.
struct TodayList: View {
    @EnvironmentObject private var model: WatchModel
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
            .navigationTitle(model.screen?.title ?? "Earn the View")
            .tint(WT.accent)
            .navigationDestination(for: String.self) { sessionId in
                SessionView(sessionId: sessionId)
            }
        }
        .sheet(isPresented: $model.timerShown, onDismiss: { model.stopTimer() }) {
            TimerView().environmentObject(model)
        }
    }

    private func list(_ s: WatchToday) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        WatchRing(fraction: s.total > 0 ? Double(s.done) / Double(s.total) : 0, size: 58, line: 8) {
                            Text("\(s.done)/\(s.total)").font(Fonts.display(17, .semibold))
                        }
                        Text(s.weekLine).font(Fonts.body(13, .medium)).foregroundStyle(WT.sage).lineLimit(3)
                    }
                    if !s.headline.isEmpty {
                        Text(s.headline).font(Fonts.body(12)).foregroundStyle(.secondary).lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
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
                Section { Text(free).font(Fonts.body(13)).foregroundStyle(.secondary).listRowBackground(Color.clear) }
            }
            Section {
                DayNav()
                if model.pendingCount > 0 {
                    Text("\(model.pendingCount) waiting for iPhone").font(Fonts.body(12)).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func sectionHeader(_ t: String) -> some View {
        Text(t.uppercased()).font(Fonts.display(14, .semibold)).tracking(1.2).foregroundStyle(WT.accent)
    }
}

private struct SessionRow: View {
    let session: WatchSession
    var body: some View {
        NavigationLink(value: session.id) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.title).font(Fonts.display(20)).lineLimit(2).minimumScaleFactor(0.8)
                    Text(session.mins).font(Fonts.body(12)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                WatchRing(fraction: session.total > 0 ? Double(session.done) / Double(session.total) : 0, size: 36, line: 5,
                          color: session.isComplete ? WT.green : WT.accent) {
                    if session.isComplete { Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(WT.green) }
                    else { Text("\(session.done)/\(session.total)").font(Fonts.display(12, .semibold)) }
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
            Button { model.goToday() } label: { Text("Today").font(Fonts.body(14, .semibold)) }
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
private struct NotSyncedView: View {
    @EnvironmentObject private var model: WatchModel
    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Image(systemName: "iphone.and.arrow.forward").font(.title2).foregroundStyle(.secondary)
                Text("Not synced yet").font(.headline)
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
