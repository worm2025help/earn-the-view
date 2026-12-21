#if DEBUG
import SwiftUI
import EarnTheViewCore

// Xcode previews (DEBUG only). They use the app's own demo mode, so they never touch the real store.

@MainActor
private enum PreviewSupport {
    static func model() -> AppModel {
        UserDefaults.standard.set(true, forKey: "ETVDemo")
        UserDefaults.standard.set("2026-12-21", forKey: "ETVDate")      // a heavy Monday
        return AppModel()
    }
}

private struct TickPreview: View {
    var body: some View {
        HStack(spacing: Space.l) {
            TickControl(isOn: false, label: "Not done") {}
            TickControl(isOn: true, label: "Done") {}
        }
        .padding(Space.xl)
        .background(Color.etv.surface)
    }
}

@MainActor
private struct TodayPreview: View {
    @StateObject var model = PreviewSupport.model()
    var body: some View {
        TodayView().environmentObject(model)
    }
}

#Preview("Tick, light") { TickPreview().preferredColorScheme(.light) }
#Preview("Tick, dark") { TickPreview().preferredColorScheme(.dark) }
#Preview("Today, light") { TodayPreview().preferredColorScheme(.light) }
#Preview("Today, dark") { TodayPreview().preferredColorScheme(.dark) }
#Preview("Today, accessibility 3") { TodayPreview().environment(\.dynamicTypeSize, .accessibility3) }
#endif
