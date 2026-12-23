import SwiftUI
import EarnTheViewCore
import UniformTypeIdentifiers

@MainActor
struct SetupView: View {
    @EnvironmentObject var model: AppModel
    @AppStorage("etv.autoRest") private var autoRest = true
    @AppStorage("etv.haptics") private var haptics = true
    @State private var notifyStatus: TimerNotifications.Status = .unknown

    var body: some View {
        let engine = model.engine
        let c = engine.config

        ScrollView {
            VStack(spacing: 0) {
                Band(header: PlanEngine.setupHeader)
                Column {
                    planCard(engine, c)
                    whereCard(engine)
                    prepCard(engine)
                    DataCard()
                    AppearanceCard()
                    ExpiryNoteCard()
                }
            }
        }
        .dismissKeyboardOnScroll()
        .background(Theme.bg)
        .screenTitle(NavSection.setup.title)
    }

    // MARK: your plan

    private func planCard(_ engine: PlanEngine, _ c: Config) -> some View {
        Card {
            Text(ScreenText.setupPlanTitle).font(displayFont(26)).accessibilityAddTraits(.isHeader)

            field(ScreenText.setupStartLabel) {
                DatePicker(ScreenText.setupStartLabel, selection: Binding<Date>(
                    get: { c.start.date() },
                    set: { model.act(.setStart(Day(date: $0))) }
                ), displayedComponents: .date)
                .labelsHidden()
                .accessibilityIdentifier("setup-start-date")
                ButtonRow {
                    Chip(title: ScreenText.startToday, id: "setup-start-today") { model.act(.startToday) }
                    Chip(title: ScreenText.setupNextMonday, id: "setup-next-monday") { model.act(.startNextMonday) }
                }
            }

            field(ScreenText.setupHikeLabel) {
                ButtonRow {
                    Chip(title: TodayText.saturday, on: c.hike != "sun", id: "setup-hike-sat") { model.act(.setSetting(key: "hike", value: "sat")) }
                    Chip(title: TodayText.sunday, on: c.hike == "sun", id: "setup-hike-sun") { model.act(.setSetting(key: "hike", value: "sun")) }
                }
                Hint(ScreenText.setupHikeHint)
            }

            field(ScreenText.setupUnits) {
                ButtonRow {
                    Chip(title: ScreenText.unitLabels[0], on: !c.isKg, id: "setup-unit-lb") { model.act(.setSetting(key: "unit", value: "lb")) }
                    Chip(title: ScreenText.unitLabels[1], on: c.isKg, id: "setup-unit-kg") { model.act(.setSetting(key: "unit", value: "kg")) }
                }
            }

            field("Rest timer") {
                ButtonRow {
                    Chip(title: "Starts by itself", on: autoRest, id: "setup-rest-on") { autoRest = true }
                    Chip(title: "I start it", on: !autoRest, id: "setup-rest-off") { autoRest = false }
                }
                Hint("Ticking the second exercise of a pair (A2, B2) starts the 90 second rest.")
            }

            if Metrics.isPhone {
                field("Haptics") {
                    ButtonRow {
                        Chip(title: "On", on: haptics, id: "setup-haptics-on") { haptics = true }
                        Chip(title: "Off", on: !haptics, id: "setup-haptics-off") { haptics = false }
                    }
                    Hint("A tap when you tick, and a buzz at each phase of a timer.")
                }
                field("Timer alerts") {
                    notificationNote
                }
                field("Apple Watch") {
                    Hint("To keep a rest timer on your wrist when you lower it: on the Watch, open Settings, General, Return to Clock, Earn the View, and turn on Return to App.")
                }
            }

            field("Bodyweight (\(c.bodyweightUnit))") {
                BodyweightField(initial: plainNumber(c.bodyweight))
                Hint(ScreenText.setupBodyweightHint)
            }

            field(ScreenText.setupPyramid) {
                ButtonRow {
                    Chip(title: ScreenText.pyramidLabels[0], on: !c.longHoldPyramid, id: "setup-pyr-off") { model.act(.setSetting(key: "pyr", value: "0")) }
                    Chip(title: ScreenText.pyramidLabels[1], on: c.longHoldPyramid, id: "setup-pyr-on") { model.act(.setSetting(key: "pyr", value: "1")) }
                }
                Hint(ScreenText.setupPyramidHint)
            }
        }
    }

    /// Why the app asks for notifications, and what to do when they are off.
    @ViewBuilder
    private var notificationNote: some View {
        Group {
            switch notifyStatus {
            case .allowed:
                Hint("On. The rest buzzes when your phone is locked, and on your Watch.")
            case .denied:
                Hint("Off. Allow notifications for Earn the View in the Settings app so the rest buzzes when your phone is locked.")
            case .notAsked, .unknown:
                Hint("Allow notifications so the rest buzzes when your phone is locked. They also reach your Watch.")
                if notifyStatus == .notAsked {
                    ActionButton(title: "Allow notifications", small: true, id: "setup-notify") {
                        TimerNotifications.requestPermissionIfNeeded { notifyStatus = $0 }
                    }
                }
            }
        }
        .onAppear { TimerNotifications.status { notifyStatus = $0 } }
    }

    private func field<Content: View>(_ label: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(Fonts.body(17, .semibold))
            content()
        }
        .padding(.top, 8)
    }

    // MARK: where you are

    private func whereCard(_ engine: PlanEngine) -> some View {
        let day = model.viewing
        return Card {
            Text(ScreenText.setupWhereTitle).font(displayFont(26)).accessibilityAddTraits(.isHeader)
            InlineText(engine.whereYouAreLine(viewing: day)).accessibilityIdentifier("setup-where")
            let hinge = engine.hingeStatus(at: day)
            Hint(hinge.text)
            ButtonRow {
                ActionButton(title: ScreenText.hingeBack, small: true, disabled: !hinge.canGoBack, id: "hinge-back") { model.act(.changeHingeStage(-1)) }
                ActionButton(title: ScreenText.hingeUp, primary: hinge.moveUpRecommended, small: true, disabled: !hinge.canMoveUp, id: "hinge-up") {
                    model.act(.changeHingeStage(1))
                }
            }
            RunControls(day: day, status: engine.runStatus(at: day))
            let easy = engine.extraEasyWeeks
            if !easy.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text(ScreenText.setupEasyWeeks).font(Fonts.body(14)).foregroundColor(Theme.mute)
                    ForEach(Array(easy.enumerated()), id: \.offset) { _, w in
                        ButtonRow {
                            Text("\(ScreenText.setupEasyWeekOf) \(w.label)").font(Fonts.body(15))
                            ActionButton(title: ScreenText.setupUndo, small: true, id: "easy-undo-" + w.monday.iso) { model.act(.toggleEasyWeek(monday: w.monday)) }
                        }
                    }
                }
            }
        }
    }

    private func prepCard(_ engine: PlanEngine) -> some View {
        Card {
            Text(TodayText.preStartTitle).font(displayFont(26)).accessibilityAddTraits(.isHeader)
            ForEach(Array(Content.prepItems.enumerated()), id: \.offset) { i, p in
                if i > 0 { Divider() }
                HStack(alignment: .top, spacing: 12) {
                    TickButton(on: model.data.prepDone(i), label: "Done: \(InlineMarkup.plainText(p.text))", id: "prep-\(i)") { model.act(.togglePrep(i)) }
                    VStack(alignment: .leading, spacing: 2) {
                        InlineText(p.text, size: 17, weight: .semibold)
                        InlineText(p.why, size: 15, color: Theme.mute)
                    }
                }
                .padding(.vertical, 6)
            }
        }
    }
}

/// Bodyweight box: saves when you press Return or leave the field.
@MainActor
struct BodyweightField: View {
    @EnvironmentObject var model: AppModel
    @State private var text: String
    @FocusState private var focused: Bool
    /// The saved value: the box follows it when it changes (import), and only an edited box is saved.
    private let initial: String

    init(initial: String) {
        self.initial = initial
        _text = State(initialValue: initial)
    }

    var body: some View {
        TextField("", text: $text)
            .textFieldStyle(.roundedBorder)
            .fieldOutline()
            .decimalKeyboard()
            .frame(width: 110)
            .focused($focused)
            .accessibilityLabel("Bodyweight")
            .accessibilityIdentifier("setup-bodyweight")
            .onSubmit { commit() }
            .onChange(of: focused) { f in if !f { commit() } }
            .onChange(of: initial) { text = $0 }
            .onDisappear { commit() }
    }

    private func commit() {
        guard text != initial else { return }      // untouched: don't re-save it (under a new unit, say)
        let t = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        if let v = Double(t), v > 0, v <= 10_000 { model.act(.setBodyweight(v)) }
    }
}

// MARK: - Your data: import and export

@MainActor
struct DataCard: View {
    @EnvironmentObject var model: AppModel
    @State private var importText = ""
    @State private var status: String?
    @State private var statusIsError = false
    @State private var confirmImport = false
    @State private var pickingFile = false
    @State private var exporting = false
    @State private var exportDoc = TextFileDocument(text: "")

    var body: some View {
        Card {
            Text(ScreenText.dataTitle).font(displayFont(26)).accessibilityAddTraits(.isHeader)
            InlineText(model.storageLine)

            importSection
            exportSection
            if let s = status {
                Text(s).font(Fonts.body(15, .semibold)).foregroundColor(statusIsError ? Theme.accent : Theme.green)
                    .accessibilityIdentifier("data-status")
            }
        }
        .alert("Replace everything?", isPresented: $confirmImport) {
            Button("Replace", role: .destructive) { runImport() }.accessibilityIdentifier("import-confirm")
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This replaces all the data in this app with what you pasted. A backup of the current data is kept in the Backups folder.")
        }
    }

    private var importSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(ScreenText.importTitle).font(displayFont(21)).padding(.top, 8).accessibilityAddTraits(.isHeader)
            InlineText(ScreenText.importHowTo, size: 15)
            Hint(ScreenText.importAccountNote)
            TextEditor(text: $importText)
                .font(.system(size: 13, design: .monospaced))
                .scrollContentBackground(.hidden)
                .frame(minHeight: 90, maxHeight: 160)
                .padding(4)
                .background(Theme.bg)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                .accessibilityLabel("Data to import")
                .accessibilityIdentifier("import-text")
            ButtonRow {
                ActionButton(title: "Paste from clipboard", small: true, id: "import-paste") { importText = Platform.clipboardString() ?? importText }
                ActionButton(title: "Choose a file…", small: true, id: "import-file") { pickingFile = true }
                ActionButton(title: "Import (replaces everything)", primary: true, small: true,
                             disabled: importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, id: "import-go") { confirmImport = true }
            }
        }
        .fileImporter(isPresented: $pickingFile, allowedContentTypes: [.json, .plainText, .text, .data]) { result in
            switch result {
            case .success(let url):
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                if let text = try? String(contentsOf: url, encoding: .utf8) { importText = text } else { report("Couldn’t read that file as text.", error: true) }
            case .failure(let e):
                report(e.localizedDescription, error: true)
            }
        }
    }

    private var exportSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(ScreenText.exportTitle).font(displayFont(21)).padding(.top, 12).accessibilityAddTraits(.isHeader)
            Hint(ScreenText.exportHint)
            ButtonRow {
                ActionButton(title: "Copy to clipboard", small: true, id: "export-copy") {
                    Platform.copyToClipboard(model.exportText()); report("Copied \(model.exportText().count) characters.", error: false)
                }
                ActionButton(title: Metrics.isPhone ? "Save to Files…" : "Save to a file…", small: true, id: "export-file") {
                    exportDoc = TextFileDocument(text: model.exportText())
                    exporting = true
                }
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDoc, contentType: .json,
                      defaultFilename: "earn-the-view-data") { result in
            switch result {
            case .success(let url): report("Saved to \(url.lastPathComponent).", error: false)
            case .failure(let e): report("Couldn’t save: \(e.localizedDescription)", error: true)
            }
        }
    }

    private func runImport() {
        do {
            try model.importData(importText)
            importText = ""
            report("Imported. Everything now matches the web app’s data.", error: false)
        } catch {
            report("\(error)", error: true)
        }
    }

    private func report(_ s: String, error: Bool) { status = s; statusIsError = error }
}

// MARK: - Sideload expiry note (Setup)

/// Shows how long this install lasts, when the app can tell (iPhone build installed from Xcode). Hidden otherwise.
@MainActor
struct ExpiryNoteCard: View {
    var body: some View {
        if let n = SideloadExpiry.daysLeft {
            Card {
                Text("This install").font(displayFont(26)).accessibilityAddTraits(.isHeader)
                Text(SideloadExpiry.message(daysLeft: n)).font(Fonts.body(17)).accessibilityIdentifier("setup-expiry")
                Hint("Apps signed with a free Apple ID stop opening after 7 days. Reinstalling over the old copy keeps your data. Deleting the app deletes it.")
            }
        }
    }
}
