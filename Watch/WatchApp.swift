import SwiftUI
import EarnTheViewCore

@main
@MainActor
struct EarnTheViewWatchApp: App {
    @StateObject private var model = WatchModel()
    @Environment(\.scenePhase) private var scenePhase

    init() { _ = Fonts.registered }

    var body: some Scene {
        WindowGroup {
            WatchRoot()
                .environmentObject(model)
        }
        .onChange(of: scenePhase) { phase in      // watchOS 9 / iOS 16 form (one parameter)
            if phase == .active { model.becameActive() }
        }
    }
}

/// Two pages (swipe left / right): Now (the next item, the default) and Today (the whole day).
/// A timer takes over in a sheet; swiping it away leaves a chip at the top of both pages.
struct WatchRoot: View {
    @EnvironmentObject private var model: WatchModel
    @State private var page = (WatchDemo.isOn && WatchDemo.tab != "now") ? 1 : 0

    var body: some View {
        TabView(selection: $page) {
            NowView().tag(0)
            TodayList().tag(1)
        }
        .tabViewStyle(.page)
        .tint(WT.accent)
        .sheet(isPresented: $model.timerShown) {
            TimerView().environmentObject(model)
        }
    }
}

/// Tap to bring the running timer back after swiping it away.
struct TimerChip: View {
    @EnvironmentObject private var model: WatchModel
    var body: some View {
        if let t = model.timer, !t.isFinished, !model.timerShown {
            Button { model.timerShown = true } label: {
                Label(t.remainingText, systemImage: t.isRunning ? "timer" : "pause.fill")
                    .font(Fonts.digits(16))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .tint(WT.accent)
            .accessibilityLabel("Timer, \(t.remainingText) left. Open")
        }
    }
}
