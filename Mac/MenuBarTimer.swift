import SwiftUI
import EarnTheViewCore

/// The menu bar extra: the timer's digits while one runs, with Pause, Skip and Stop, so it is visible behind other windows.
struct MenuBarTimerLabel: View {
    @ObservedObject var bar: TimerBarModel
    var body: some View {
        if let d = bar.display { Label(d.time, systemImage: "timer") } else { Image(systemName: "timer") }
    }
}

struct MenuBarTimerContent: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var bar: TimerBarModel
    var body: some View {
        if let d = bar.display {
            Text("\(d.phase), \(d.time)")
            Button(d.pauseTitle) { model.togglePause() }
            Button("Skip") { model.skipTimer() }
            Button("Stop") { model.stopTimer() }
        } else {
            Text("No timer running")
        }
    }
}
