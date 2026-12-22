import SwiftUI
import EarnTheViewCore

/// First-run flow for the pre-start state: start date, units, hike day, prep. Shown once as a sheet; "Skip" is always there.
/// Every choice is saved the moment it is made (same actions as Setup), so leaving halfway loses nothing.
enum Onboarding {
    static let doneKey = "etv.onboarded"

    /// Forced with `-ETVOnboarding YES` (screenshots); never in demo or UI-test launches.
    @MainActor
    static func shouldShow(_ model: AppModel) -> Bool {
        let d = UserDefaults.standard
        if d.bool(forKey: "ETVOnboarding") { return true }
        if DemoMode.isOn || DemoMode.freshStore { return false }
        if d.bool(forKey: doneKey) { return false }
        let today = model.core.today
        return model.engine.plan(for: today).isPreStart
    }
}

@MainActor
struct OnboardingView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Onboarding.doneKey) private var onboarded = false
    @State private var step = 0
    private let last = 3

    var body: some View {
        let c = model.engine.config
        VStack(spacing: 0) {
            HStack {
                Text("Step \(step + 1) of \(last + 1)").font(Fonts.body(15, .semibold)).foregroundColor(Theme.mute)
                    .accessibilityIdentifier("onboarding-step")
                Spacer()
                Button("Skip") { finish() }
                    .font(Fonts.body(16, .semibold))
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityIdentifier("onboarding-skip")
            }
            .padding(.horizontal, 20).padding(.top, 8)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch step {
                    case 0: startStep(c)
                    case 1: unitsStep(c)
                    case 2: hikeStep(c)
                    default: prepStep()
                    }
                }
                .frame(maxWidth: 560, alignment: .leading)
                .padding(20)
                .frame(maxWidth: .infinity)
            }

            HStack(spacing: 10) {
                if step > 0 {
                    ActionButton(title: "Back", id: "onboarding-back") { step -= 1 }
                }
                Spacer()
                if step < last {
                    ActionButton(title: "Next", primary: true, id: "onboarding-next") { step += 1 }
                } else {
                    ActionButton(title: "Start the plan", primary: true, id: "onboarding-done") { finish() }
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
            .background(Theme.bg)
        }
        .background(Theme.bg)
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 560)
        #endif
        .interactiveDismissDisabled()
    }

    private func finish() { onboarded = true; dismiss() }

    // MARK: steps

    private func startStep(_ c: Config) -> some View {
        Group {
            Text("When do you start?").font(displayFont(34)).accessibilityAddTraits(.isHeader)
            Text("The plan runs on weeks, and Week 1 begins on a Monday. Pick the day you really will start, not the day you feel like it.")
                .font(Fonts.body(17)).foregroundColor(Theme.mute)
            HStack {
                Chip(title: ScreenText.startToday, id: "onboarding-start-today") { model.act(.startToday) }
                Chip(title: ScreenText.setupNextMonday, id: "onboarding-next-monday") { model.act(.startNextMonday) }
            }
            DatePicker("Start date", selection: Binding<Date>(
                get: { c.start.date() },
                set: { model.act(.setStart(Day(date: $0))) }
            ), displayedComponents: .date)
            .labelsHidden()
            .accessibilityIdentifier("onboarding-start-date")
        }
    }

    private func unitsStep(_ c: Config) -> some View {
        Group {
            Text("Pounds or kilos?").font(displayFont(34)).accessibilityAddTraits(.isHeader)
            Text("Every weight in the app uses this. Change it later in Setup.").font(Fonts.body(17)).foregroundColor(Theme.mute)
            HStack {
                Chip(title: ScreenText.unitLabels[0], on: !c.isKg, id: "onboarding-unit-lb") { model.act(.setSetting(key: "unit", value: "lb")) }
                Chip(title: ScreenText.unitLabels[1], on: c.isKg, id: "onboarding-unit-kg") { model.act(.setSetting(key: "unit", value: "kg")) }
            }
        }
    }

    private func hikeStep(_ c: Config) -> some View {
        Group {
            Text("Which day is your hike?").font(displayFont(34)).accessibilityAddTraits(.isHeader)
            HStack {
                Chip(title: TodayText.saturday, on: c.hike != "sun", id: "onboarding-hike-sat") { model.act(.setSetting(key: "hike", value: "sat")) }
                Chip(title: TodayText.sunday, on: c.hike == "sun", id: "onboarding-hike-sun") { model.act(.setSetting(key: "hike", value: "sun")) }
            }
            Hint(ScreenText.setupHikeHint)
        }
    }

    private func prepStep() -> some View {
        Group {
            Text(TodayText.preStartTitle).font(displayFont(34)).accessibilityAddTraits(.isHeader)
            Text("Tick what you have already done. The rest is your list for this week.").font(Fonts.body(17)).foregroundColor(Theme.mute)
            ForEach(Array(Content.prepItems.enumerated()), id: \.offset) { i, p in
                HStack(alignment: .top, spacing: 12) {
                    TickButton(on: model.data.prepDone(i), label: "Done: \(InlineMarkup.plainText(p.text))", id: "onboarding-prep-\(i)") { model.act(.togglePrep(i)) }
                    VStack(alignment: .leading, spacing: 2) {
                        InlineText(p.text, size: 17, weight: .semibold)
                        InlineText(p.why, size: 15, color: Theme.mute)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}
