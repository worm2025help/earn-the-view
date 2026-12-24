import SwiftUI
import EarnTheViewCore
import AppKit

/// Sidebar + detail, with the timer panel docked under the detail.
@MainActor
struct MacRootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationSplitView {
            // Plain buttons, not `List(selection:)`: the selection binding never matched the tagged rows on macOS 14+
            // (nothing highlighted and clicks did nothing, proven by the UI tests), so each row is a real button
            // that sets the section itself and draws its own selected state.
            List {
                Section {
                    ForEach(NavSection.allCases) { s in
                        SidebarRow(section: s, selected: model.section == s) { model.section = s }
                            .listRowInsets(EdgeInsets(top: 1, leading: 8, bottom: 1, trailing: 8))
                            .listRowBackground(Color.clear)
                    }
                } header: {
                    HStack(spacing: 10) {
                        SummitMark(size: 46)
                        VStack(alignment: .leading, spacing: 0) {
                            Text("EARN THE").font(Fonts.display(13, .semibold)).tracking(2).foregroundColor(Theme.mute)
                            Text("View").font(Fonts.display(34, .heavy)).foregroundColor(Theme.accent)
                        }
                    }
                    .padding(.bottom, 10)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Earn the View")
                    .accessibilityAddTraits(.isHeader)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 250)
        } detail: {
            GeometryReader { g in
                HStack(spacing: 0) {
                    let wide = model.section == .today && g.size.width >= 780
                    SectionView(section: model.section).frame(maxWidth: .infinity).environment(\.compactRows, wide)
                    // the Now panel needs a wide window (1000 pt: sidebar 210 plus 790 here)
                    if wide {
                        Divider()
                        NowPanel().frame(width: 340)
                            .onChange(of: model.viewing) { _ in model.selectedKey = nil }
                            .onDisappear { model.selectedKey = nil }
                    }
                }
            }
                .safeAreaInset(edge: .bottom, spacing: 0) { TimerBar(bar: model.timerBar) }
                .toolbarBackground(Theme.spruce, for: .windowToolbar)
                .toolbarBackground(.visible, for: .windowToolbar)
                .toolbarColorScheme(.dark, for: .windowToolbar)
                .toolbar { MacToolbar() }
        }
        .background(HideWindowTitle())
        .onAppear { placeDemoWindow() }
    }

    /// Screenshot mode: give the window the exact `-ETVWindowSize` and put it at the top-left of the screen, so the capture can crop to it.
    private func placeDemoWindow() {
        guard DemoMode.isOn, let size = DemoMode.windowSize else { return }
        for delay in [0.3, 1.5, 3.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                NSApp.activate(ignoringOtherApps: true)
                guard let w = NSApp.windows.first(where: { $0.canBecomeMain }), let screen = w.screen ?? NSScreen.main else { return }
                let vf = screen.visibleFrame
                w.setFrame(NSRect(x: vf.minX, y: vf.maxY - size.h, width: size.w, height: size.h), display: true)
                w.makeKeyAndOrderFront(nil)
            }
        }
    }
}

/// One sidebar line: a button over the whole row, highlighted when it is the open section.
private struct SidebarRow: View {
    let section: NavSection
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Label { Text(section.title).font(Fonts.body(15, .medium)) } icon: { Image(systemName: section.symbol) }
                .foregroundColor(selected ? Theme.onInk : Theme.ink)
                .padding(.vertical, 5).padding(.horizontal, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(selected ? Theme.accent : (hovering ? Color.etv.elevatedSurface.opacity(0.6) : Color.clear)))
                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .modifier(MacRowStates(radius: 8, hoverFill: false))
        .help(section.title)
        .accessibilityIdentifier("nav-" + section.rawValue)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Hides the window title ("Today" is dark text on the spruce toolbar and the band already says it); the sidebar toggle stays.
private struct HideWindowTitle: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        DispatchQueue.main.async { Self.apply(v.window) }
        return v
    }
    func updateNSView(_ v: NSView, context: Context) {
        DispatchQueue.main.async { Self.apply(v.window) }
    }
    private static func apply(_ w: NSWindow?) {
        guard let w = w else { return }
        w.titleVisibility = .hidden
    }
}

/// Toolbar: the date control in the middle (previous day, Today, next day) and the Session window button.
private struct MacToolbar: ToolbarContent {
    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .principal) { DateControl() }
        ToolbarItemGroup(placement: .primaryAction) { SessionWindowButton() }
    }
}

private struct DateControl: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        HStack(spacing: 4) {
            Button { model.moveDay(by: -1) } label: { Image(systemName: "chevron.left") }
                .help("Previous day (⌘[)").accessibilityLabel("Previous day").accessibilityIdentifier("toolbar-day-prev")
            Button { model.goToday() } label: { Text(model.viewing == model.core.today ? "Today" : "Back to today") }
                .help("Go to today (⌘T)").accessibilityIdentifier("toolbar-day-today")
            Button { model.moveDay(by: 1) } label: { Image(systemName: "chevron.right") }
                .help("Next day (⌘])").accessibilityLabel("Next day").accessibilityIdentifier("toolbar-day-next")
        }
    }
}

private struct SessionWindowButton: View {
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button { openWindow(id: "session") } label: { Image(systemName: "rectangle.expand.vertical") }
            .help("Session window (⌥⌘S)").accessibilityLabel("Session window").accessibilityIdentifier("toolbar-session")
    }
}
