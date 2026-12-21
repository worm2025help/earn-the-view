import SwiftUI
import EarnTheViewCore

@main
struct EarnTheViewApp: App {
    @StateObject private var model = AppModel()

    init() { _ = Fonts.registered }      // register Barlow before the first view is drawn

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .tint(Color.etv.accent)
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
                #if os(macOS)
                .frame(minWidth: 900, minHeight: 620)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: DemoMode.isOn ? (DemoMode.windowSize?.w ?? 1100) : 1100, height: DemoMode.isOn ? (DemoMode.windowSize?.h ?? 780) : 780)
        .commands { SidebarCommands() }
        #endif
    }
}

/// Picks the platform's layout: a sidebar on the Mac (`Mac/MacRootView.swift`), a tab bar on the iPhone (`iOS/PhoneRootView.swift`).
/// The sheet for an enlarged GIF and the error alert are shared.
@MainActor
struct RootView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        platformRoot
            .sheet(item: $model.enlarged) { ref in GIFSheet(id: ref.id) }
            .alert("Heads up", isPresented: Binding(get: { model.errorText != nil }, set: { if !$0 { model.dismissError() } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(model.errorText ?? "") }
            .onChange(of: scenePhase) { phase in
                if phase == .active { model.appBecameActive() }
            }
    }

    @ViewBuilder
    private var platformRoot: some View {
        #if os(macOS)
        MacRootView()
        #else
        PhoneRootView()
        #endif
    }
}

/// The content of a section (shared by the Mac detail pane and the iPhone tabs / More list).
@MainActor
struct SectionView: View {
    let section: NavSection
    var body: some View {
        Group {
            switch section {
            case .today: TodayView()
            case .week: WeekView()
            case .plan: PlanView()
            case .checkin: CheckInView()
            case .back: InfoPageView(page: Content.backCare)
            case .why: WhyView()
            case .guide: GuideView()
            case .setup: SetupView()
            }
        }
        .environment(\.screenID, section.rawValue)
    }
}
