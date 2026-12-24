import SwiftUI
import EarnTheViewCore

/// The menu bar. Every shortcut has a menu item, so the menus are also the way to find and use them with VoiceOver.
/// Space is not a global shortcut (it would fight the note field and focused buttons); "Tick Next Item" is ⌘Return,
/// and the Session window has a Space-to-tick of its own because it has no text fields.
struct MacCommands: Commands {
    @ObservedObject var model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        SidebarCommands()

        CommandGroup(replacing: .importExport) {
            Button("Export Data…") { model.section = .setup }.keyboardShortcut("e", modifiers: [.command, .shift])
            Button("Import Data…") { model.section = .setup }.keyboardShortcut("i", modifiers: [.command, .shift])
        }

        CommandGroup(after: .sidebar) {
            Divider()
            ForEach(Array(NavSection.allCases.enumerated()), id: \.element) { i, s in
                Button(s.title) { model.section = s }
                    .keyboardShortcut(KeyEquivalent(Character(String(i + 1))), modifiers: .command)
            }
            Divider()
            Button("Session Window") { openWindow(id: "session") }.keyboardShortcut("s", modifiers: [.command, .option])
        }

        CommandMenu("Plan") {
            Button("Go to Today") { model.goToday() }.keyboardShortcut("t", modifiers: .command)
            Button("Previous Day") { model.moveDay(by: -1) }.keyboardShortcut("[", modifiers: .command)
            Button("Next Day") { model.moveDay(by: 1) }.keyboardShortcut("]", modifiers: .command)
            Button("Previous Week") { model.moveWeek(by: -1) }.keyboardShortcut("[", modifiers: [.command, .option])
            Button("Next Week") { model.moveWeek(by: 1) }.keyboardShortcut("]", modifiers: [.command, .option])
            Divider()
            Button("Easy Week On or Off") { model.toggleEasyWeekOfViewing() }.keyboardShortcut("e", modifiers: [.command, .option])
        }

        CommandMenu("Session") {
            Button("Tick Next Item") { model.tickNext() }.keyboardShortcut(.return, modifiers: .command)
            Button("Select Next Item") { model.moveSelection(by: 1) }.keyboardShortcut(.downArrow, modifiers: [.command, .option])
            Button("Select Previous Item") { model.moveSelection(by: -1) }.keyboardShortcut(.upArrow, modifiers: [.command, .option])
            Button("Weight Up") { model.bumpWeight(up: true, picked: model.selectedItem) }.keyboardShortcut(.upArrow, modifiers: [.command, .control])
            Button("Weight Down") { model.bumpWeight(up: false, picked: model.selectedItem) }.keyboardShortcut(.downArrow, modifiers: [.command, .control])
            Button("Felt Easy") { model.toggleFeltEasy(picked: model.selectedItem) }.keyboardShortcut("e", modifiers: .command)
            Divider()
            Button("Start Rest") { model.startRest() }.keyboardShortcut("r", modifiers: .command)
            Button("Pause or Resume Timer") { model.togglePause() }.keyboardShortcut("p", modifiers: [.command, .shift])
            Button("Skip Timer Step") { model.skipTimer() }.keyboardShortcut(.rightArrow, modifiers: [.command, .shift])
            Button("Stop Timer") { model.stopTimer() }.keyboardShortcut(".", modifiers: .command)
        }

        CommandGroup(replacing: .help) {
            Button("Back Care and Safety Rules") { model.section = .back }
        }
    }
}
