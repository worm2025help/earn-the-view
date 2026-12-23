import SwiftUI
import EarnTheViewCore

@MainActor
struct TodayView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let engine = model.engine
        let day = model.viewing
        let screen = engine.todayScreen(for: day)
        let plan = engine.plan(for: day)

        ScrollViewReader { proxy in
        ScrollView {
            VStack(spacing: 0) {
                TodayHeader(screen: screen,
                            previous: { model.moveDay(by: -1) },
                            today: { model.goToday() },
                            next: { model.moveDay(by: 1) })
                Column {
                    prompts(screen)
                    DaySummaryCard(day: day)

                    ForEach(plan.morning, id: \.id) { session in
                        SessionSection(session: session, day: day) { scroll(proxy, to: $0) }.id("session-" + session.id)
                    }

                    if plan.isPreStart { PreStartCard(day: day) }

                    if !plan.evening.isEmpty {
                        Text(TodayText.eveningHeading).etv(.title2).foregroundColor(Color.etv.textPrimary).padding(.top, Space.s)
                        ForEach(plan.evening, id: \.id) { session in
                            SessionSection(session: session, day: day) { scroll(proxy, to: $0) }
                        }
                    } else if let free = screen.eveningFreeLine {
                        Text(free).foregroundColor(Theme.mute).padding(.vertical, 8)
                    }

                    if screen.showSundayCheckIn {
                        Card {
                            Text(TodayText.sundayTitle).font(displayFont(28)).accessibilityAddTraits(.isHeader)
                            Text(TodayText.sundaySub(done: screen.sundayCheckInDone).withoutDots).font(Fonts.body(15)).foregroundColor(Theme.mute)
                            InlineText(TodayText.sundayLead)
                            ActionButton(title: TodayText.sundayButton, primary: true, id: "sunday-open") { model.section = .checkin }
                        }
                    }

                    NoteCard(day: day, label: screen.noteLabel).id(day.iso)
                    Hint(model.storageLine)
                }
                .daySlide(day.iso)
            }
        }
        .dismissKeyboardOnScroll()
        .background(Theme.bg)
        .screenTitle(NavSection.today.title)
        .onAppear {
            if DemoMode.isOn, let target = DemoMode.scrollTo {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { proxy.scrollTo("session-" + target, anchor: .top) }
            }
        }
        }
    }

    private func scroll(_ proxy: ScrollViewProxy, to id: String) {
        withAnimation(Motion.resolved(Motion.slide, reduceMotion: reduceMotion)) { proxy.scrollTo(id, anchor: .top) }
    }

    @ViewBuilder
    private func prompts(_ screen: TodayScreen) -> some View {
        if let t = screen.notTodayNote {
            Note {
                Text(t)
                ActionButton(title: TodayText.backToToday, small: true, id: "back-to-today") { model.goToday() }
            }
        }
        if screen.notices.shinCheckForYesterday { shinPrompt(screen.shinPromptDay) }
        if screen.notices.missedYesterday { Note { InlineText(TodayText.missedHTML) } }
        if screen.notices.retestWeek {
            Note { InlineText(TodayText.retestHTML(includingTrip: screen.notices.retestIncludesTripCheck)) }
        }
        if screen.notices.cycleComplete {
            Card(hot: true) {
                Text(TodayText.cycleCompleteTitle).font(displayFont(28)).accessibilityAddTraits(.isHeader)
                InlineText(screen.cycleCompleteText)
            }
        }
    }

    private func shinPrompt(_ yesterday: Day) -> some View {
        Card(hot: true) {
            Text(TodayText.shinTitle).font(displayFont(28)).accessibilityAddTraits(.isHeader)
            InlineText(TodayText.shinLead)
            ButtonRow {
                ForEach(Content.shinLights, id: \.key) { l in
                    LightButton(key: l.key, title: l.name, on: false, id: "shinprompt-" + l.key) { model.act(.setShinLight(l.key, day: yesterday)) }
                }
            }
            Hint(TodayText.shinHint)
        }
    }
}

// MARK: - Back and shin boxes

@MainActor
struct BackBox: View {
    @EnvironmentObject var model: AppModel
    let day: Day
    var body: some View {
        let engine = model.engine
        let current = model.data.dayDoc(day).backLight
        let chosen = Content.backLights.first { $0.key == current }
        let hinge = engine.hingeStatus(at: day)
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            Text(TodayText.backCheckTitle).etv(.itemName).accessibilityAddTraits(.isHeader)
            ButtonRow {
                ForEach(Content.backLights, id: \.key) { l in
                    TrafficLightButton(key: l.key, title: l.name, range: TrafficTone(key: l.key).range, on: current == l.key, id: "back-" + l.key) { model.act(.setBackLight(l.key, day: day)) }
                }
            }
            if let c = chosen { InlineText(c.text, size: 15) } else { Hint(TodayText.backCheckHint) }
            Hint(hinge.text)
            ButtonRow {
                ActionButton(title: ScreenText.hingeBack, small: true, disabled: !hinge.canGoBack, id: "hinge-back") { model.act(.changeHingeStage(-1)) }
                ActionButton(title: ScreenText.hingeUp, primary: hinge.moveUpRecommended, small: true, disabled: !hinge.canMoveUp, id: "hinge-up") {
                    model.act(.changeHingeStage(1))
                }
            }
        }
        .padding(.top, 6)
    }
}

@MainActor
struct ShinBox: View {
    @EnvironmentObject var model: AppModel
    let day: Day
    var body: some View {
        let engine = model.engine
        let current = model.data.dayDoc(day).shinLight
        let chosen = Content.shinLights.first { $0.key == current }
        let run = engine.runStatus(at: day)
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            Text(TodayText.shinBoxTitle).etv(.itemName).accessibilityAddTraits(.isHeader)
            Hint(TodayText.shinBoxHint)
            ButtonRow {
                ForEach(Content.shinLights, id: \.key) { l in
                    TrafficLightButton(key: l.key, title: l.name, on: current == l.key, id: "shin-" + l.key) { model.act(.setShinLight(l.key, day: day)) }
                }
            }
            if let c = chosen { InlineText(c.text, size: 15) }
            RunControls(day: day, status: run)
        }
        .padding(.top, 6)
    }
}

/// "Your runs are N weeks behind" and the repeat / drop back / undo buttons.
@MainActor
struct RunControls: View {
    @EnvironmentObject var model: AppModel
    let day: Day
    let status: RunStatus
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Hint(status.text).accessibilityIdentifier("run-status")
            ButtonRow {
                ActionButton(title: ScreenText.runRepeat, small: true, id: "run-repeat") { model.act(.adjustRun(.repeatNextWeek, viewing: day)) }
                ActionButton(title: ScreenText.runDrop, small: true, id: "run-drop") { model.act(.adjustRun(.dropBackNow, viewing: day)) }
                if status.canUndo { ActionButton(title: ScreenText.runUndo, small: true, id: "run-undo") { model.act(.adjustRun(.undo, viewing: day)) } }
            }
        }
    }
}

// MARK: - Before Week 1

@MainActor
struct PreStartCard: View {
    @EnvironmentObject var model: AppModel
    let day: Day
    var body: some View {
        let engine = model.engine
        Card {
            Text(TodayText.preStartTitle).font(displayFont(26)).accessibilityAddTraits(.isHeader)
            Text(TodayText.prepSub(done: engine.prepDoneCount, total: Content.prepItems.count))
                .font(Fonts.body(15)).foregroundColor(Theme.mute)
            VStack(spacing: 0) {
                ForEach(Array(Content.prepItems.enumerated()), id: \.offset) { i, p in
                    if i > 0 { Divider() }
                    HStack(alignment: .top, spacing: 12) {
                        TickButton(on: model.data.prepDone(i), label: "Done: \(InlineMarkup.plainText(p.text))", id: "prep-\(i)") { model.act(.togglePrep(i)) }
                        VStack(alignment: .leading, spacing: 3) {
                            InlineText(p.text, size: 17, weight: .semibold)
                            Details(summary: TodayText.why) { InlineText(p.why, size: 15, color: Theme.mute) }
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            ButtonRow {
                ActionButton(title: ScreenText.prepWeek0, id: "prestart-week0") { model.section = .checkin }
                ActionButton(title: ScreenText.prepChangeStart, id: "prestart-change") { model.section = .setup }
                ActionButton(title: ScreenText.startToday, primary: true, id: "prestart-today") { model.act(.startToday) }
            }
        }
    }
}

// MARK: - Note

@MainActor
struct NoteCard: View {
    @EnvironmentObject var model: AppModel
    let day: Day
    let label: String
    @State private var text: String = ""
    @State private var pending: Task<Void, Never>?
    @ScaledMetric(relativeTo: .body) private var editorHeight: CGFloat = 64

    var body: some View {
        Card {
            Text(label).font(Fonts.body(17, .semibold))
            TextEditor(text: $text)
                .font(Fonts.body(16))
                .scrollContentBackground(.hidden)
                .frame(minHeight: editorHeight)
                .padding(4)
                .background(Theme.bg)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                .onChange(of: text) { _ in schedule() }
                .accessibilityLabel(label)
                .accessibilityIdentifier("note-text")
        }
        .onAppear { text = model.data.dayDoc(day).note ?? "" }
        .onDisappear { commit() }
    }

    private func schedule() {
        pending?.cancel()
        pending = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 700_000_000)
            if !Task.isCancelled { commit() }
        }
    }
    private func commit() {
        pending?.cancel()
        if text != (model.data.dayDoc(day).note ?? "") { model.act(.setNote(text, day: day)) }
    }
}
