import SwiftUI
import EarnTheViewCore

@main
struct EarnTheViewApp: App {
    @StateObject private var model = AppModel()

    init() {
        _ = Fonts.registered
        #if os(macOS)
        // never reopen with a stale or empty window set; saved for this app, because a registered default loses to the system-wide setting
        UserDefaults.standard.set(false, forKey: "NSQuitAlwaysKeepsWindows")
        if let out = ProcessInfo.processInfo.environment["ETV_SNAP"] { MainActor.assumeIsolated { Snap.run(out) } }
        #endif
    }      // register Barlow before the first view is drawn

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .tint(Color.etv.accent)
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
                .appliesAppearance()
                #if os(macOS)
                .frame(minWidth: 900, minHeight: 620)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: DemoMode.isOn ? (DemoMode.windowSize?.w ?? 1100) : 1100, height: DemoMode.isOn ? (DemoMode.windowSize?.h ?? 780) : 780)
        .commands { MacCommands(model: model) }
        #endif

        #if os(macOS)
        Window("Session", id: "session") {
            BigSessionView().environmentObject(model).tint(Color.etv.accent).appliesAppearance()
        }
        .defaultSize(width: 1000, height: 640)

        MenuBarExtra {
            MenuBarTimerContent(bar: model.timerBar).environmentObject(model)
        } label: {
            MenuBarTimerLabel(bar: model.timerBar)
        }
        #endif
    }
}

/// Picks the platform's layout: a sidebar on the Mac (`Mac/MacRootView.swift`), a tab bar on the iPhone (`iOS/PhoneRootView.swift`).
/// The sheet for an enlarged GIF and the error alert are shared.
@MainActor
struct RootView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var showOnboarding = false

    var body: some View {
        platformRoot
            // "#setup"-style links inside a sentence open that section; everything else goes to the system.
            .environment(\.openURL, OpenURLAction { url in
                guard let section = NavSection(href: url.absoluteString) else { return .systemAction }
                model.section = section
                return .handled
            })
            #if os(iOS)
            .safeAreaInset(edge: .top, spacing: 0) { ExpiryBanner() }
            #endif
            .onAppear {
                model.appBecameActive()
                if Onboarding.shouldShow(model) { showOnboarding = true }
            }
            .sheet(isPresented: $showOnboarding) { OnboardingView().environmentObject(model).appliesAppearance() }
            .sheet(item: $model.enlarged) { ref in GIFSheet(id: ref.id).appliesAppearance() }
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
            case .back: BackCareView()
            case .why: WhyView()
            case .guide: GuideView()
            case .setup: SetupView()
            }
        }
        .environment(\.screenID, section.rawValue)
    }
}

#if os(macOS)
import AppKit
@MainActor
enum Snap {
    static func run(_ out: String) {
        let env = ProcessInfo.processInfo.environment
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.finishLaunching()
        let dark = env["ETV_SNAP_DARK"] == "1"
        app.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let w = CGFloat(Double(env["ETV_SNAP_W"] ?? "1100")!), h = CGFloat(Double(env["ETV_SNAP_H"] ?? "1000")!)
        let model = AppModel()
        if let k = env["ETV_SNAP_SELECT"] { model.selectedKey = k }
        let detail = HStack(spacing: 0) {
            SectionView(section: model.section).frame(maxWidth: .infinity).environment(\.compactRows, model.section == .today && w >= 780)
            if model.section == .today && w >= 780 { Divider(); NowPanel().frame(width: 340) }
        }
        let root = detail.environmentObject(model).tint(Color.etv.accent).environment(\.colorScheme, dark ? .dark : .light)
            .frame(width: w, height: h).background(Color.etv.background)
        let host = NSHostingView(rootView: root)
        host.frame = NSRect(x: 0, y: 0, width: w, height: h)
        let win = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: true)
        win.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(4))
        host.layoutSubtreeIfNeeded()
        let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
        host.cacheDisplay(in: host.bounds, to: rep)
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
        print("wrote", out)
        exit(0)
    }
}
#endif
