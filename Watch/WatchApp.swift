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
            TodayList()
                .environmentObject(model)
        }
        .onChange(of: scenePhase) { phase in      // watchOS 9 / iOS 16 form (one parameter)
            if phase == .active { model.becameActive() }
        }
    }
}
