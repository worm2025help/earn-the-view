import SwiftUI
import EarnTheViewCore

/// The tabs of the web app's phone layout: Today, Week, 12 weeks, Check-in and More.
enum PhoneTab: Hashable {
    case today, week, plan, checkin, more

    init(_ s: NavSection) {
        switch s {
        case .today: self = .today
        case .week: self = .week
        case .plan: self = .plan
        case .checkin: self = .checkin
        case .back, .why, .guide, .setup: self = .more
        }
    }

    /// The section a tab shows; `More` has no section of its own (its pages are pushed).
    var section: NavSection? {
        switch self {
        case .today: return .today
        case .week: return .week
        case .plan: return .plan
        case .checkin: return .checkin
        case .more: return nil
        }
    }
}

@MainActor
struct PhoneRootView: View {
    @EnvironmentObject var model: AppModel
    @State private var tab: PhoneTab = .today
    @State private var morePath: [NavSection] = []

    private let moreSections: [NavSection] = [.back, .why, .guide, .setup]

    var body: some View {
        TabView(selection: $tab) {
            tabPage { SectionView(section: .today) }
                .tabItem { Label(NavSection.today.title, systemImage: NavSection.today.symbol) }
                .tag(PhoneTab.today)
            tabPage { SectionView(section: .week) }
                .tabItem { Label(NavSection.week.title, systemImage: NavSection.week.symbol) }
                .tag(PhoneTab.week)
            tabPage { SectionView(section: .plan) }
                .tabItem { Label(NavSection.plan.title, systemImage: NavSection.plan.symbol) }
                .tag(PhoneTab.plan)
            tabPage { SectionView(section: .checkin) }
                .tabItem { Label(NavSection.checkin.title, systemImage: NavSection.checkin.symbol) }
                .tag(PhoneTab.checkin)
            moreStack
                .safeAreaInset(edge: .bottom, spacing: 0) { TimerBar(bar: model.timerBar) }
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
                .tag(PhoneTab.more)
        }
        .tint(Color.etv.accent)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { Platform.dismissKeyboard() }
            }
        }
        // The model's `section` (set by "Week 0 check-in", "Change start date", the week table …) drives the tab;
        // tapping a tab sets the section back. Each side only writes when the value differs, so it settles at once.
        .onAppear {
            guard DemoMode.isOn else { return }
            tab = DemoMode.tab == "more" ? .more : PhoneTab(model.section)
            if tab == .more, DemoMode.tab != "more" { morePath = [model.section] }
        }
        .onChange(of: model.section) { s in
            let t = PhoneTab(s)
            if tab != t { tab = t }
            if t == .more, morePath != [s] { morePath = [s] }
        }
        .onChange(of: tab) { t in
            if let s = t.section ?? (t == .more ? morePath.last : nil), model.section != s { model.section = s }
        }
        // Pages opened by hand in More set the section too, so a later link to another one is a change.
        .onChange(of: morePath) { path in
            if let s = path.last, model.section != s { model.section = s }
        }
    }

    /// One tab's content with the timer bar sitting above the tab bar.
    private func tabPage<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        NavigationStack {
            content()
                .navigationBarTitleDisplayMode(.inline)
                .spruceNavBar()
                // No title: the band owns the top of the screen; the day buttons sit in the bar (see `Band`).
                .toolbar { ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1) } }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { TimerBar(bar: model.timerBar) }
    }

    private var moreStack: some View {
        NavigationStack(path: $morePath) {
            List {
                ForEach(moreSections) { s in
                    NavigationLink(value: s) {
                        Label { Text(s.title).font(Fonts.body(18, .medium)).foregroundColor(Theme.ink) } icon: {
                            Image(systemName: s.symbol).foregroundColor(Theme.accent)
                        }
                        .padding(.vertical, 6)
                    }
                    .listRowBackground(Theme.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
            .navigationTitle("More")
            .navigationBarTitleDisplayMode(.inline)
            .spruceNavBar()
            .navigationDestination(for: NavSection.self) { s in
                SectionView(section: s)
                    .navigationBarTitleDisplayMode(.inline)
                    .spruceNavBar()
                    .background(DarkBar().frame(width: 0, height: 0).accessibilityHidden(true))
            }
        }
    }
}

/// Pushed pages only: in light mode they got dark status-bar text and a pale back button despite `spruceNavBar`,
/// so tell the UIKit bar, and every view in it, that it is dark.
private struct DarkBar: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController {
        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            darken()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            darken()
            // Once more after SwiftUI has finished updating the bar and the back button exists.
            DispatchQueue.main.async { [weak self] in self?.darken() }
        }

        private func darken() {
            guard let navigation = navigationController else { return }
            navigation.navigationBar.barStyle = .black
            // iOS 26 left the back button's glass light in light mode with only the bar itself set.
            darkenTree(navigation.navigationBar)
            navigation.setNeedsStatusBarAppearanceUpdate()
        }

        private func darkenTree(_ view: UIView) {
            view.overrideUserInterfaceStyle = .dark
            for child in view.subviews { darkenTree(child) }
        }
    }
}

extension View {
    /// A spruce navigation bar with light status-bar text, so the band below it reads as one piece with the top of the screen.
    func spruceNavBar() -> some View {
        self.toolbarBackground(Theme.spruce, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
