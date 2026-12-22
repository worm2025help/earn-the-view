# Earn the View: Phase 9, Backlog and Iteration 1 implementation spec

References: principles **Pr1-Pr7** are in `03-principles.md`; findings **T, R, W, L, C, B, S, A, M, X** are in `02-audit.md`. Effort: S ≤ 1 day, M ≈ 2-4 days, L ≈ 1-2 weeks (one engineer, who knows the code). Impact: H/M/L on the tick loop and comprehension.

## 1. Ordered backlog

### Iteration 1: design-system foundation, Today / session screen, rows

| # | Screen | Change | Why | Effort | Impact |
|---|---|---|---|---|---|
| 1.1 | Foundation | Add `Colors.swift`, `Typography.swift`, `Spacing.swift` (tokens, `SessionKind`, `Haptics`); expose `Fonts.has` | X1; Pr5, Pr7. Everything else depends on it | S | H |
| 1.2 | Rows | `TickControl`: rounded square 44 drawn / 56 hit, `tickRing` 3:1, `success` fill + `onSuccess` check; `TickButton` becomes a shim | T12, X2; Pr1, Pr6 | S | H |
| 1.3 | Lift row | Stepper + tap-to-type sheet + "Felt easy" toggle + "Use N lb" hint button (`LiftControls`) | T3; Pr2. Weight in 1-2 taps, no keyboard in the common path | M | H |
| 1.4 | Lift row | Ticking a lift saves last time's weight if the box is empty | T4; Pr2. Builds the history the "+5 lb" hint reads | S | H |
| 1.5 | Exercise row | New `ItemRow`: name/dose/tick header, still 96 × 72 thumb + cue (3 lines), timer button, "Steps, demos, why" disclosure; no strikethrough; no caps tags | T7, T10, T11, T16; Pr1, Pr5, Pr6 | M | H |
| 1.6 | Session card | `SessionSection`: kind glyph and stripe, paragraph collapsed to 2 lines, swaps behind a `Menu`, 44 pt targets | T2, T13; Pr1, Pr4 | M | H |
| 1.7 | Today header | `TodayHeader`: sentence-case kicker, one count, ridge with sun as progress, 44 pt day stepper | T2, T7, T8, T17, T18; Pr4, Pr5 | M | H |
| 1.8 | Rest | Auto-start the 90 s rest when A2/B2 is ticked on; setting `etv.autoRest` | T5, A4; Pr3 | S | H |
| 1.9 | Palette | Replace failing pairs: demo pill and note text, tick ring (done by tokens); `Theme` colours point at the new tokens | X2, T15 | S | M |
| 1.10 | Root | App Dynamic Type range to `accessibility3`; tint = `Color.etv.accent` | T16 | S | M |
| 1.11 | Tests | Migrate the UI tests (weight and swap controls changed) | X7 | S | n/a |

Order of work: 1.1 → 1.2 → 1.5 → 1.3 + 1.4 + 1.8 → 1.6 → 1.7 → 1.9-1.11. Ship after 1.6 if needed; 1.7 is the visual payoff.

### Iteration 2: Watch, timer, Live Activity

| # | Screen | Change | Why | Effort | Impact |
|---|---|---|---|---|---|
| 2.1 | Timer | `TimerDock` (72 pt, ring, digits, Pause 56, +15, Skip) and `TimerSheet`; remove the 290 pt panel on iPhone | T6, R4; Pr3 | M | H |
| 2.2 | Timer (core) | `SessionTimer.addSeconds(_:)` for +15 s; tests | R4 | S | M |
| 2.3 | Timer | Local notifications for each phase end and the end (permission prompt, Setup explainer) | R3; Pr3. Buzz when locked, mirrors to the Watch | M | H |
| 2.4 | Watch | `NowView` page (next item, 60 pt tick), page `TabView`, shortened Today list | A2, A3; Pr1 | M | H |
| 2.5 | Watch | Timer page: 52 pt buttons, tap digits to pause, Crown ±15 s, sentence-case phase names, Always-On variant | A5, A7; Pr3, Pr6 | M | H |
| 2.6 | Watch | Haptic map (`WatchHaptics`), new `HapticCue` cases, auto-rest after A2/B2 | A6, A4 | S | H |
| 2.7 | Watch | Crown weight (`WatchItem` gains `lift`, `weightText`, `unit`), `markDone` for the "on" direction | A3; Pr2 | M | M |
| 2.8 | Live Activity | Widget extension, display-only Lock Screen + Dynamic Island (iOS 16.1); iOS 17 buttons gated; start/stop from `AppModel` | R3; Pr3 | L | M-H (depends on free-account feasibility, test first) |
| 2.9 | Watch | Complications (WidgetKit): circular gauge, rectangular next item; fallback: static complication | A9 | M | M |
| 2.10 | Setup | Haptics and auto-rest switches; notification explainer; Watch "Return to App" tip | Pr3 | S | M |

#### 2.8 / 2.9 feasibility on a free Apple ID (decision)

| Feature | Verdict | Built as |
|---|---|---|
| 2.8 Live Activity | **(a) works with a free team, display-only** (not yet confirmed on a real device) | ActivityKit started, updated and ended locally by the app (`Shared/TimerLiveActivity.swift`); `NSSupportsLiveActivities` is an Info.plist key only. No push, no App Group, no entitlement. Needs iOS 16.2 for the activity calls (16.1 shows nothing). No iOS 17 buttons: those need App Intents that act on the app's state, so they are left open |
| 2.9 Complications | **(b) reduced design** | A static WidgetKit complication (circular, rectangular, inline, corner) that shows the app glyph and today's weekday, computed from the date, and opens the app. No done/total gauge and no next item, because that needs plan data in the extension |

Reasons and sources:
- A free team ("Personal Team") can run on-device builds with Xcode automatic signing, with at most 10 App IDs per 7 days, 3 devices, 3 apps per device, and profiles that expire after 7 days (Apple, "Choosing a Membership", developer.apple.com/support/compare-memberships). Widget extensions are ordinary extension targets signed with the same profile type; they add App IDs but no paid service.
- ActivityKit has no capability or entitlement: an Apple engineer answered a forum thread (developer.apple.com/forums/thread/808712) that `com.apple.developer.activitykit.allow-third-party-activity` is not a real entitlement and should be removed, and Apple's ActivityKit documentation names only the `NSSupportsLiveActivities` Info.plist key plus a widget extension. Only push-driven updates need Push Notifications, which a free team does not have; we use none.
- App Groups: Apple's supported-capabilities table (developer.apple.com/help/account/reference/supported-capabilities-ios) lists them, and forum answers describe them working inside one personal team, but group ids are registered per team, the capability must be on every target in the group, and I could not confirm it end to end for a free team. A signing failure there would break `update.sh` for everything, so the design avoids App Groups. That is why the complication is static and the Live Activity carries all its state inside ActivityKit.
- WidgetKit complications on watchOS 9 are widget extensions embedded in the watch app (developer.apple.com/documentation/widgetkit/creating-accessory-widgets-and-watch-complications).
- Upgrade path if App Groups are verified on a real free team: add the capability to the app and extension targets, write done/total and the next item to the group's `UserDefaults` after each save, and call `WidgetCenter.reloadAllTimelines()`. Build that only after the install is tested.

Only a real device can confirm: signing of both extensions, the Live Activity appearing on the Lock Screen, and the complication in the face gallery.

### Iteration 3: check-in charts, Week, 12 weeks, Mac

| # | Screen | Change | Why | Effort | Impact |
|---|---|---|---|---|---|
| 3.1 | Check-in | Trend small multiples (Swift Charts, two-layer rule), `chartTrend` token, audio-graph descriptors | C1; Pr5; Phase 1 #6 | L | H |
| 3.2 | Core | `liftHistory(_ key:)` read function, tests | C1 | S | M |
| 3.3 | Check-in | New rating control (48 pt discs, `textPrimary` selected), endpoint labels | C1 | S | M |
| 3.4 | Day complete | `DaySummaryCard` | X5; Pr4 | M | M |
| 3.5 | Week | New day rows with glyphs, counts, today marker, no meta strings; short band | W1 | M | M |
| 3.6 | 12 weeks | 3 × 4 grid with labels for now/easy, block headings, direct-labelled bar chart | L1 | M | M |
| 3.7 | Shared | Short `Band` variant (title + one line) for non-Today screens; no tracked caps in `Band` | T7, T18 | S | M |
| 3.8 | Mac | Three-column split, `NowPanel`, `MacTodayView` density | M2, M6 | L | H |
| 3.9 | Mac | Menu commands and shortcuts, toolbar date control, hover and focus states | M3, M4 | M | H |
| 3.10 | Mac | `Table` for Week and the 12-week plan, Session window, `MenuBarExtra` timer | M2, M6 | L | M |

### Iteration 4: motion, haptics, edge states

| # | Screen | Change | Why | Effort | Impact |
|---|---|---|---|---|---|
| 4.1 | All | Motion pass to the table in 04 section 6.1 (durations, Reduce Motion variants) | Pr6 | M | M |
| 4.2 | iPhone | Full haptic vocabulary (04 section 6.2), Setup switch | X3 | S | M |
| 4.3 | Back care | Red-flag card pinned first, traffic-light rows with glyph + word + range, safety status chip on gym/run cards | T14; Pr5 | M | H |
| 4.4 | Setup | Onboarding flow (start date, units, hike day, prep) for pre-start | S1 | M | M |
| 4.5 | Setup | Appearance (System / Dark / Light), Increase Contrast variants | X6 | S | M |
| 4.6 | Setup | Sideload expiry banner (best effort) | README 7-day expiry | S | M |
| 4.7 | Videos / Why | Searchable list, disclosure rules | B1 | M | L |
| 4.8 | All | Empty / long / error state pass; Dynamic Type AX3 audit on every screen | Pr6 | M | M |
| 4.9 | Accessibility | VoiceOver audit: labels, order, rotor actions | Pr6 | M | H |
| 4.10 | Visual QA | Colour-blindness and contrast re-check on screenshots; re-measure competitors (Phase 1 open question) | Phase 1 #1 | S | L |

### Would need a new feature (not scheduled)
Per-set logging, set types, per-set PRs and e1RM charts; session duration or timestamps on ticks (so "minutes remaining", workout length, forgotten-session handling); Apple Health write-back (HealthKit); sharing cards; cloud sync (iCloud); interactive Live Activity on an iOS 16 floor; a Mac to phone merge.

### Small core changes the designs rely on (additive; saved-data format unchanged)
`LiftHint.suggestedWeight: Double?`; `PlanEngine.liftHistory(_:)`; `SessionTimer.addSeconds(_:)`; `HapticCue` cases `hardPhase`, `restDone`, `dayComplete`; `WatchItem.lift / weightText / unit`.

## 2. OS decision (one recommendation)

Keep **iOS 16 / watchOS 9 / macOS 13**. Gate: interactive Live Activity buttons (`iOS 17`), Smart Stack and double-tap (`watchOS 10 / 10.1`), anything `glassEffect` (`26`). Avoid `.sensoryFeedback` (iOS 17) in favour of the `Haptics` enum (UIKit, works on 16). Raise the floor only if the user's devices are all newer *and* the user wants the buttons and the vertical Watch layout as defaults. Details in `08-cross-platform.md` section 4.

## 3. Iteration 1: implementation spec

**Status of the code below:** written against the real types in the repo (`AppModel`, `PlanEngine`, `PlanItem`, `Session`, `LiftHint`, `TimerSpec`, `UserAction`, `GIFView`, `GIFLibrary`, `Fonts`, `Theme`, `Metrics`, `ProgressRing`, `Chip`, `Note`, `Details`, `DemoLinks`, `RidgeShape`). Every file was run through `swiftc -parse` (syntax only). **It has not been type-checked or built**: there is no SwiftUI on the Linux box, and the repo is being edited elsewhere. Expect a few compile fixes on the first build, exactly as `Watch/INTEGRATION.md` says for the Watch code.

### 3.1 File map

| File | Action | Contents |
|---|---|---|
| `Shared/Colors.swift` | **new** | `ETVColors`, `Color.etv`, `SessionKind` |
| `Shared/Typography.swift` | **new** | `ETVTextStyle`, `View.etv(_:)`, `ETVFixedNumeral` |
| `Shared/Spacing.swift` | **new** | `Space`, `Radius`, `Tap`, `Motion`, `Haptics` |
| `Shared/TickControl.swift` | **new** | `TickControl` (uses the existing `TickPressStyle`) |
| `Shared/Fonts.swift` | **edit** (1 line) | `private static func has` → `static func has` |
| `Shared/Theme.swift` | **edit** | replace `TickButton` with the shim below; `GIFThumb`/old tokens stay until Iteration 3 |
| `Shared/ItemRow.swift` | **replace** | `RichText`, `ItemRow`, `RowThumb`, `LiftControls`, `WeightEntrySheet` (removes old `ItemRow`, `LiftRow`) |
| `Shared/TodaySession.swift` | **new** | `SessionSection`, `TodayHeader`, `DayStepper`, `RidgeProgress` |
| `Shared/TodayView.swift` | **edit** | four edits (3.2); delete `SessionCard` |
| `Shared/Previews.swift` | **new** (DEBUG) | `#Preview`s: light, dark, accessibility size |
| `Shared/App.swift` | **edit** | `.dynamicTypeSize(...DynamicTypeSize.accessibility3)`, `.tint(Color.etv.accent)` |
| `iOS/PhoneRootView.swift` | **edit** | `.tint(Color.etv.accent)` (line `.tint(Theme.accent)`) |
| `Shared/GIFView.swift` | **edit** | `GIFSheet` background `Color(hex: 0xf6f2eb)` → `Color.etv.gifMat` |
| `iOSUITests/iOSUITests.swift`, `MacUITests/MacUITests.swift` | **edit** | migrate weight and swap interactions (3.4) |
| `Tools/make_pbxproj.py` | **run** | `python3 Tools/make_pbxproj.py` then `python3 Tools/validate_pbxproj.py`. The generator lists only the top level of `Shared/`, `Mac/`, `iOS/` (`os.listdir`), which is why the new files sit directly in `Shared/` and not in a sub-folder |

### 3.2 Edits to existing files

**`Shared/Fonts.swift`**: change line 25
```swift
    private static func has(_ postScriptName: String) -> Bool {
```
to
```swift
    static func has(_ postScriptName: String) -> Bool {
```

**`Shared/Theme.swift`**: replace the `TickButton` struct (from `/// .tick: the big done button` to its closing brace; keep `TickPressStyle`) with:
```swift
/// Compatibility shim: old call sites (prep list, trip markers) keep compiling and get the new control.
struct TickButton: View {
    let on: Bool
    let label: String
    var id: String? = nil
    let action: () -> Void
    var body: some View { TickControl(isOn: on, label: label, identifier: id, action: action) }
}
```

**`Shared/TodayView.swift`**: four edits in `TodayView.body`, then delete `SessionCard`:
```swift
// (a) replace the Band(...) { DayNav(...) } block with:
TodayHeader(screen: screen,
            previous: { model.moveDay(by: -1) },
            today: { model.goToday() },
            next: { model.moveDay(by: 1) })

// (b) both loops:
ForEach(plan.morning, id: \.id) { SessionSection(session: $0, day: day).id("session-" + $0.id) }
...
ForEach(plan.evening, id: \.id) { SessionSection(session: $0, day: day) }

// (c) heading
Text(TodayText.eveningHeading).etv(.title2).padding(.top, Space.s)

// (d) backgrounds
.background(Color.etv.background)          // was Theme.bg
```
Delete `struct SessionCard` (lines 98-~212: everything from `// MARK: - Session card` to the closing brace before `// MARK: - Back and shin boxes`). Keep `BackBox`, `ShinBox`, `RunControls`, `PreStartCard`, `NoteCard` untouched for now. The `Column` helper is unchanged (it adds 72 pt bottom padding; Iteration 2 replaces it with the dock's safe-area inset).

**`Shared/App.swift`** and **`iOS/PhoneRootView.swift`**: `.tint(Color.etv.accent)`; `.dynamicTypeSize(...DynamicTypeSize.accessibility3)`.

### 3.3 Behaviour to know about
- The new `ItemRow` is one layout for iPhone **and** Mac (width-adaptive). The Mac gets its dense row in Iteration 3.
- `RowThumb` shows a still frame (`GIFView(animates: false)`); the animated one opens in the existing `GIFSheet`.
- Ticking the second lift of a pair (`label` ends with "2") starts the existing `TimerBar` rest if `etv.autoRest` is on (default on). The dock replaces the bar in Iteration 2.
- Ticking a lift with no weight typed saves last time's weight first. This writes `lw[key].w` for the first time on days when the user only ticks. Intended.
- The stepper step is `5` (lb) or `2.5` (kg) to match `PlanEngine.progressionStep`.
- The "Use N lb" suggestion relies on the "→" in the core's progression sentence; replace with `LiftHint.suggestedWeight` when added to the core.
- `Haptics` methods are `@MainActor`, like `Platform.tap()` today, and are called from view closures in the same way.

### 3.4 UI test migration
| Old | New |
|---|---|
| `typeIn("weight-h1", "185")` | `tap("weight-h1")` (opens the sheet), `typeIn("weight-field-h1", "185")`, `tap("Done")` |
| `textValue("weight-h1") == "185"` | `expectValue("weight-h1", "185 pounds")` (accessibility value) |
| `tap("swap-gym-weather")`, `expectValue(… "on")` | `tap("swap-menu-gym")`, then the menu item "Bad weather"; assert the menu label reads "Swapped: Bad weather" |
| `band-kicker` contains "Week 1 of 12" | unchanged (the kicker keeps the identifier and the text) |
| `tick-<key>`, `easy-<lift>`, `tickall-<session>`, `day-prev/today/next`, `timer-<key>`, `rest-timer` | unchanged ids |

### 3.5 Acceptance checks
1. Heavy Monday, iPhone 15, default type: the first item's tick is visible without scrolling, and the session paragraph is 2 lines.
2. Tick A1 with no typing, relaunch: `lastLifts` finds a weight; next week the hint appears.
3. `+` then tick = 2 taps; no keyboard appears.
4. Ticking A2 starts the rest; unticking A2 does not; editing a weight while resting does not change the timer.
5. Dark and light: every label from the contrast table in 04 is the specified token (inspect with Accessibility Inspector > Audit).
6. AX3: no truncation of names or doses; tick, stepper and day-stepper remain ≥ 44 pt.
7. Reduce Motion on: ticking changes state with no spring; the sun jumps rather than glides.
8. VoiceOver: row reads name, dose and state; the weight adjusts with swipe up/down.
9. Mac: the app builds; ItemRow works with pointer; `presentationDetents` code is inside `#if os(iOS)`.

### 3.6 Listings

#### `Shared/Colors.swift`
```swift
import SwiftUI

// Shared/Colors.swift  (NEW)
// Semantic colour tokens. Uses the existing `Color(light:dark:)` / `Color(hex:)` initialisers from Theme.swift.
// Every foreground/background pair used in the app is in the contrast table of 04-design-system.md (all pass WCAG AA).

struct ETVColors {
    // Surfaces
    let background       = Color(light: 0xF4F6F4, dark: 0x0B1210)   // screen
    let groupedBackground = Color(light: 0xEAEFEC, dark: 0x101916)  // behind cards in Week / Check-in / Setup
    let surface          = Color(light: 0xFFFFFF, dark: 0x16211D)   // cards, rows
    let elevatedSurface  = Color(light: 0xFFFFFF, dark: 0x1E2B26)   // timer dock, sheets, popovers
    let separator        = Color(light: 0xCBD6D0, dark: 0x2E3E37)   // hairlines; never carries meaning alone

    // Text
    let textPrimary      = Color(light: 0x13201B, dark: 0xEAF1ED)
    let textSecondary    = Color(light: 0x48594F, dark: 0xA9BBB3)
    let textTertiary     = Color(light: 0x5A6D63, dark: 0x8A9E95)   // still >= 4.5:1 on every surface

    // Brand and action
    let accent           = Color(light: 0xC2381B, dark: 0xFF6D4A)   // trail red: the ONE primary action per screen, links, running timer ring
    let accentPressed    = Color(light: 0xA32D14, dark: 0xE8573A)
    let onAccent         = Color(light: 0xFFFFFF, dark: 0x1A0B06)   // label on an accent fill
    let spruce           = Color(hex: 0x1C392F)                      // header band, both modes
    let sage             = Color(hex: 0xA6C1B6)
    let bandText         = Color(hex: 0xEEF4F1)
    let bandSecondary    = Color(hex: 0xC5D8CF)
    let accentOnBand     = Color(hex: 0xFF7A57)                      // accent used on the spruce band (3:1+)

    // Status
    let success          = Color(light: 0x1B7443, dark: 0x45C47F)   // done / completed
    let onSuccess        = Color(light: 0xFFFFFF, dark: 0x0B1210)   // check mark on a success fill
    let achievement      = Color(light: 0x0B6A93, dark: 0x7CD1F0)   // PR / hint to add weight / "summit" moments
    let warning          = Color(light: 0x8A5200, dark: 0xF29E38)   // yellow-light, pain 3-5, "check"
    let destructive      = Color(light: 0xB0003A, dark: 0xFF7A86)   // red-light, stop, erase data
    let tickRing         = Color(light: 0x66796F, dark: 0x7A8F86)   // empty tick outline, >= 3:1
    let chartTrend       = Color(light: 0x1C392F, dark: 0xA6C1B6)   // the interpretation line in charts (12.5:1 / 8.6:1 on surface)
    let focusRing        = Color(light: 0x0A5FD0, dark: 0x9CC9FF)   // keyboard focus (Mac) and Switch Control

    // Media mat behind exercise GIFs (they are baked on a cream background)
    let gifMat           = Color(light: 0xF6F2EB, dark: 0xD9D5CC)
}

extension Color {
    /// `Color.etv.surface`, `Color.etv.accent`, ...
    static let etv = ETVColors()
}

/// The six session types. Colour is a secondary cue: it is always paired with the glyph and the session title.
enum SessionKind: CaseIterable {
    case mobility, gym, run, intervals, hike, evening

    /// Maps the plan engine's session ids ("ten", "gym", "run", "runw", "thu", "hike", "vest", "yoga", "yogaf").
    init(sessionID: String) {
        switch sessionID {
        case "gym": self = .gym
        case "run", "runw": self = .run
        case "thu": self = .intervals
        case "hike": self = .hike
        case "vest", "yoga", "yogaf": self = .evening
        default: self = .mobility
        }
    }

    var color: Color {
        switch self {
        case .mobility:  return Color(light: 0x0E7C74, dark: 0x4DB6AC)
        case .gym:       return Color(light: 0x8A4FD0, dark: 0xB9A3F5)
        case .run:       return Color(light: 0xB5481A, dark: 0xFF9B6B)
        case .intervals: return Color(light: 0xC2185B, dark: 0xFF6B8E)
        case .hike:      return Color(light: 0x4E7A12, dark: 0xA3D65C)
        case .evening:   return Color(light: 0x1F3FA0, dark: 0x6C8CF0)
        }
    }

    /// SF Symbols (all exist in SF Symbols 4 / iOS 16 - verify in the simulator; fall back to "circle.fill").
    var symbol: String {
        switch self {
        case .mobility: return "figure.cooldown"
        case .gym: return "dumbbell.fill"
        case .run: return "figure.run"
        case .intervals: return "bolt.fill"
        case .hike: return "mountain.2.fill"
        case .evening: return "moon.stars.fill"
        }
    }

    var name: String {
        switch self {
        case .mobility: return "Mobility"
        case .gym: return "Gym"
        case .run: return "Run"
        case .intervals: return "Intervals"
        case .hike: return "Hike"
        case .evening: return "Evening"
        }
    }
}
```

#### `Shared/Typography.swift`
```swift
import SwiftUI

// Shared/Typography.swift  (NEW)
// Barlow Condensed for display and numerals, Barlow for reading text. Every style scales with Dynamic Type via `relativeTo`.
// Requires one edit in Fonts.swift: change `private static func has` to `static func has`.

enum ETVTextStyle {
    case largeTitle, title1, title2, title3
    case itemName, dose, body, callout, subhead, footnote, caption
    case numeralXL, numeralL, numeralM       // weights / counts, tabular
}

struct ETVStyle {
    let font: Font
    let tracking: CGFloat
    let lineSpacing: CGFloat      // extra points added to the font's natural line height
}

extension ETVTextStyle {
    var style: ETVStyle {
        switch self {
        case .largeTitle: return .init(font: Self.cond("BarlowCondensed-Bold", 40, .largeTitle, .bold), tracking: 0, lineSpacing: -6)
        case .title1:     return .init(font: Self.cond("BarlowCondensed-Bold", 32, .title, .bold), tracking: 0, lineSpacing: -4)
        case .title2:     return .init(font: Self.cond("BarlowCondensed-Bold", 26, .title2, .bold), tracking: 0, lineSpacing: -3)
        case .title3:     return .init(font: Self.cond("BarlowCondensed-SemiBold", 22, .title3, .semibold), tracking: 0, lineSpacing: 0)
        case .itemName:   return .init(font: Self.text("Barlow-SemiBold", 20, .headline, .semibold), tracking: 0, lineSpacing: 2)
        case .dose:       return .init(font: Self.cond("BarlowCondensed-SemiBold", 22, .title3, .semibold).monospacedDigit(), tracking: 0.2, lineSpacing: 0)
        case .body:       return .init(font: Self.text("Barlow-Regular", 17, .body, .regular), tracking: 0, lineSpacing: 4)
        case .callout:    return .init(font: Self.text("Barlow-Regular", 16, .callout, .regular), tracking: 0, lineSpacing: 3)
        case .subhead:    return .init(font: Self.text("Barlow-Medium", 15, .subheadline, .medium), tracking: 0, lineSpacing: 2)
        case .footnote:   return .init(font: Self.text("Barlow-Regular", 14, .footnote, .regular), tracking: 0, lineSpacing: 2)
        case .caption:    return .init(font: Self.text("Barlow-Medium", 13, .caption, .medium), tracking: 0.1, lineSpacing: 1)
        case .numeralXL:  return .init(font: Self.cond("BarlowCondensed-ExtraBold", 56, .largeTitle, .heavy).monospacedDigit(), tracking: 0, lineSpacing: 0)
        case .numeralL:   return .init(font: Self.cond("BarlowCondensed-Bold", 34, .title, .bold).monospacedDigit(), tracking: 0, lineSpacing: 0)
        case .numeralM:   return .init(font: Self.cond("BarlowCondensed-SemiBold", 24, .title2, .semibold).monospacedDigit(), tracking: 0, lineSpacing: 0)
        }
    }

    private static func cond(_ name: String, _ size: CGFloat, _ rel: Font.TextStyle, _ w: Font.Weight) -> Font {
        Fonts.has(name) ? .custom(name, size: size, relativeTo: rel) : .system(size: size, weight: w, design: .default)
    }
    private static func text(_ name: String, _ size: CGFloat, _ rel: Font.TextStyle, _ w: Font.Weight) -> Font {
        Fonts.has(name) ? .custom(name, size: size, relativeTo: rel) : .system(size: size, weight: w, design: .default)
    }
}

extension View {
    /// `Text("Overhead press").etv(.itemName)`. Works on any view (Text, Label, TextField, Button).
    /// `tracking(_:)` on View needs iOS 16 / macOS 13 / watchOS 9, which are our minimums.
    func etv(_ s: ETVTextStyle) -> some View {
        let st = s.style
        return self.font(st.font).tracking(st.tracking).lineSpacing(st.lineSpacing)
    }
}

/// Unscaled digits for the running timer (never reflow while counting). Tabular, so "1:20" and "1:19" are the same width.
enum ETVFixedNumeral {
    static func font(_ size: CGFloat) -> Font {
        Fonts.has("BarlowCondensed-ExtraBold")
            ? Font.custom("BarlowCondensed-ExtraBold", fixedSize: size).monospacedDigit()
            : Font.system(size: size, weight: .bold).monospacedDigit()
    }
}
```

#### `Shared/Spacing.swift`
```swift
import SwiftUI
#if os(iOS)
import UIKit
#endif

// Shared/Spacing.swift  (NEW)  Space, Radius, Tap, Motion, Haptics.

/// 4-pt grid.
enum Space {
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 24
    static let xxxl: CGFloat = 32
    static let huge: CGFloat = 48

    /// Screen margin: 16 on iPhone, 20 on Mac (content column is capped at `Theme.contentWidth`).
    static var margin: CGFloat { Metrics.isPhone ? 16 : 20 }
    /// Gap between rows of the same session.
    static let rowInset: CGFloat = 14
}

enum Radius {
    static let tag: CGFloat = 6
    static let field: CGFloat = 10
    static let tick: CGFloat = 12
    static let button: CGFloat = 14
    static let card: CGFloat = 16
    static let media: CGFloat = 12
    static let dock: CGFloat = 24
}

/// Minimum hit areas, in points. Apple's floor is 44.
enum Tap {
    static let minimum: CGFloat = 44
    static let tick: CGFloat = 56          // drawn at 44, hit area 56 x 56
    static let tickDrawn: CGFloat = 44
    static let stepper: CGFloat = 48
    static let timerControl: CGFloat = 56
}

enum Motion {
    static let tick = Animation.spring(response: 0.28, dampingFraction: 0.72)        // ~250 ms settle
    static let expand = Animation.easeOut(duration: 0.22)
    static let phase = Animation.easeInOut(duration: 0.25)
    static let dayChange = Animation.easeInOut(duration: 0.28)
    static let timerRing = Animation.linear(duration: 0.25)
    static let sheet = Animation.easeOut(duration: 0.30)

    /// nil when Reduce Motion is on: state changes are then instant (a cross-fade is allowed for 150 ms by callers that want it).
    static func resolved(_ a: Animation, reduceMotion: Bool) -> Animation? { reduceMotion ? nil : a }
}

/// Haptic vocabulary on iPhone (the Watch has its own map in Watch/WatchHaptics). No-ops on the Mac.
@MainActor
enum Haptics {
    /// Ticking on is a firm tap, ticking off is a soft one.
    static func tick(on: Bool) {
        #if os(iOS)
        let g = UIImpactFeedbackGenerator(style: on ? .medium : .soft)
        g.impactOccurred()
        #endif
    }
    static func step() {
        #if os(iOS)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }
    static func timerStart() {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        #endif
    }
    static func hardPhase() {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #endif
    }
    static func finished() {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }
    static func dayComplete() {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        #endif
    }
}
```

#### `Shared/TickControl.swift`
```swift
import SwiftUI

// Shared/TickControl.swift  (NEW; replaces `TickButton` and `TickPressStyle` in Theme.swift - keep the old names as typealiases until every call site is moved)
// A rounded SQUARE, on purpose: squares are things you tick, circles in this app are progress rings.
// Drawn 44 pt, hit area 56 x 56. Done = filled green with a check mark (shape + fill, not colour alone).

struct TickControl: View {
    let isOn: Bool
    let label: String           // "Overhead press, 3 by 6 to 8"
    var identifier: String? = nil
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            Haptics.tick(on: !isOn)
            action()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: Radius.tick, style: .continuous)
                    .fill(isOn ? Color.etv.success : Color.clear)
                RoundedRectangle(cornerRadius: Radius.tick, style: .continuous)
                    .strokeBorder(isOn ? Color.etv.success : Color.etv.tickRing, lineWidth: 2.5)
                Image(systemName: "checkmark")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundColor(Color.etv.onSuccess)
                    .scaleEffect(isOn ? 1 : 0.4)
                    .opacity(isOn ? 1 : 0)
            }
            .frame(width: Tap.tickDrawn, height: Tap.tickDrawn)
            .frame(width: Tap.tick, height: Tap.tick)
            .contentShape(Rectangle())
            .animation(Motion.resolved(Motion.tick, reduceMotion: reduceMotion), value: isOn)
        }
        .buttonStyle(TickPressStyle(reduceMotion: reduceMotion))
        .accessibilityIdentifier(identifier ?? "tick-" + label)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "done" : "not done")
        .accessibilityHint(isOn ? "Double tap to undo" : "Double tap to mark done")
    }
}
```

#### `Shared/ItemRow.swift` (replaces the file)
```swift
import SwiftUI
import EarnTheViewCore

// Shared/ItemRow.swift  (REPLACES the file: ItemRow, LiftRow. `ItemRow(session:item:day:)` keeps its signature, so SessionCard/SessionSection call sites do not change.)
//
// Common loop: tick = 1 tap. Tick on a lift confirms "same weight as last time" (it writes last time's weight if the box is empty).
// Weight change = stepper (+/- 5 lb or 2.5 kg) = 1 tap, then tick = 2 taps. "Felt easy" is optional, one tap.
// Typing an exact weight is the rare path: tap the number, type, Done.

/// Inline-markup text in a design-system style (replaces `InlineText` for new code).
struct RichText: View {
    let html: String
    var style: ETVTextStyle = .body
    var color: Color = Color.etv.textPrimary
    var boldColor: Color? = nil
    init(_ html: String, style: ETVTextStyle = .body, color: Color = Color.etv.textPrimary, boldColor: Color? = nil) {
        self.html = html; self.style = style; self.color = color; self.boldColor = boldColor
    }
    var body: some View {
        Text(attributed(html, boldColor: boldColor))
            .etv(style)
            .foregroundColor(color)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@MainActor
struct ItemRow: View {
    @EnvironmentObject var model: AppModel
    @AppStorage("etv.autoRest") private var autoRest = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let session: Session
    let item: PlanItem
    let day: Day
    @State private var expanded = false

    private var key: String { session.id + ":" + item.id }
    private var spokenName: String {
        let n = InlineMarkup.plainText(item.name), d = InlineMarkup.plainText(item.dose)
        return [item.label, n, d].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
    }

    var body: some View {
        let engine = model.engine
        let on = model.data.dayDoc(day).isTicked(key)
        let gifs = GIFLibrary.available(item.demos ?? [])
        let hasMore = !(item.steps ?? []).isEmpty || !(item.why ?? "").isEmpty || gifs.count > 1 || !(item.demos ?? []).isEmpty

        VStack(alignment: .leading, spacing: Space.s) {
            // 1. name + dose (left), tick (right, same x on every row)
            HStack(alignment: .top, spacing: Space.m) {
                VStack(alignment: .leading, spacing: Space.xs) {
                    nameLine
                    RichText(item.dose, style: .dose)
                }
                TickControl(isOn: on, label: spokenName, identifier: "tick-" + key) { toggle(on: on) }
                    .padding(.trailing, -(Tap.tick - Tap.tickDrawn) / 2)    // optical: the drawn square meets the card padding
            }

            // 2. thumbnail + cue
            if !gifs.isEmpty || !(item.cue ?? "").isEmpty {
                HStack(alignment: .top, spacing: Space.m) {
                    if let g = gifs.first { RowThumb(id: g, more: gifs.count - 1) }
                    if let cue = item.cue, !cue.isEmpty {
                        RichText(cue, style: .callout, color: Color.etv.textSecondary)
                            .lineLimit(expanded ? nil : 3)
                    }
                }
            }

            // 3. lift controls: always visible, never behind a tap
            if let lift = item.lift { LiftControls(liftKey: lift, day: day) }

            // 4. timer (holds, run/walk, intervals)
            timerButton(engine)

            // 5. details on demand
            if expanded { details(gifs: gifs) }
            if hasMore {
                Button {
                    withAnimation(Motion.resolved(Motion.expand, reduceMotion: reduceMotion)) { expanded.toggle() }
                } label: {
                    Label(expanded ? "Less" : "Steps, demos, why", systemImage: expanded ? "chevron.up" : "chevron.down")
                        .etv(.subhead)
                        .foregroundColor(Color.etv.textSecondary)
                        .frame(minHeight: Tap.minimum, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("more-" + key)
                .accessibilityValue(expanded ? "expanded" : "collapsed")
            }
        }
        .padding(.vertical, Space.rowInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    // MARK: pieces

    @ViewBuilder private var nameLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            if let lab = item.label, !lab.isEmpty {
                Text(lab).etv(.title3)
                    .foregroundColor(Color.etv.textPrimary)
                    .padding(.horizontal, Space.s).padding(.vertical, Space.xxs)
                    .background(RoundedRectangle(cornerRadius: Radius.tag, style: .continuous).fill(Color.etv.separator))
                    .accessibilityHidden(true)       // the tick's label already says it
            }
            if let link = item.link, let url = URL(string: link) {
                Link(destination: url) { Text(item.name).etv(.itemName) }
            } else {
                Text(item.name).etv(.itemName).foregroundColor(Color.etv.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder private func timerButton(_ engine: PlanEngine) -> some View {
        if let title = engine.timerButtonTitle(for: item) {
            let phases = item.phases != nil
            Button { Haptics.timerStart(); model.startTimer(engine.timerSpec(for: item, in: session, day: day)) } label: {
                Label(phases ? "Start intervals" : "Timer \(title)", systemImage: "timer")
                    .etv(.subhead)
                    .foregroundColor(phases ? Color.etv.onAccent : Color.etv.accent)
                    .padding(.horizontal, Space.l)
                    .frame(minHeight: Tap.minimum)
                    .background(Capsule().fill(phases ? Color.etv.accent : Color.clear))
                    .overlay(Capsule().strokeBorder(Color.etv.accent, lineWidth: phases ? 0 : 1.5))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("timer-" + key)
            .accessibilityLabel(phases ? "Start the timer for \(item.name)" : "Start a \(item.timerSeconds ?? 0) second timer")
        }
    }

    @ViewBuilder private func details(gifs: [String]) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            if gifs.count > 1 {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: Space.s, alignment: .top)], alignment: .leading, spacing: Space.s) {
                    ForEach(gifs, id: \.self) { RowThumb(id: $0, more: 0) }
                }
            }
            if let steps = item.steps, !steps.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                            Text("\(i + 1).").etv(.subhead).foregroundColor(Color.etv.textSecondary).frame(minWidth: 22, alignment: .trailing)
                            RichText(step.text, style: .callout)
                        }
                    }
                }
            }
            if let demos = item.demos, !demos.isEmpty { DemoLinks(ids: unique(demos)) }
            if let why = item.why, !why.isEmpty { RichText(why, style: .callout, color: Color.etv.textSecondary) }
        }
        .transition(.opacity)
    }

    private func unique(_ ids: [String]) -> [String] { var s = Set<String>(); return ids.filter { s.insert($0).inserted } }

    // MARK: the tick

    private func toggle(on: Bool) {
        let engine = model.engine
        if !on, let lift = item.lift {
            // "Same as last time": ticking a lift with an empty weight box saves last time's weight, so the history keeps growing.
            let h = engine.liftHint(lift, on: day)
            if h.currentWeightText.isEmpty, let last = h.lastWeight { model.act(.setLiftWeight(lift: lift, weight: last, day: day)) }
        }
        model.act(.toggleTick(key: key, day: day))
        // Rest starts when the SECOND lift of a pair (A2, B2) is ticked on. Un-ticking never starts it; editing a weight never touches it.
        if !on, autoRest, session.hasRestTimer, item.label?.hasSuffix("2") == true {
            model.startTimer(TimerSpec.rest(day: day))
        }
    }
}

// MARK: - Thumbnail (still frame in the list, animated in the sheet)

struct RowThumb: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.colorScheme) private var scheme
    let id: String
    let more: Int
    static let width: CGFloat = 96

    var body: some View {
        let isIllustration = PlanEngine.exerciseMedia(id)?.isIllustration ?? false
        Button { model.enlarged = GIFRef(id: id) } label: {
            ZStack(alignment: .bottomTrailing) {
                GIFView(id: id, animates: false)
                    .frame(width: Self.width, height: Self.width * 0.75)          // 4:3 window; the picture is fitted inside, never cropped
                    .background(Color.etv.gifMat)
                    .colorMultiply(scheme == .dark ? Color(white: 0.92) : .white)  // takes the glare off cream mats at night
                HStack(spacing: Space.xxs) {
                    Image(systemName: isIllustration ? "pencil.and.outline" : "camera.fill").font(.system(size: 11, weight: .bold))
                    if more > 0 { Text("+\(more)").etv(.caption) }
                }
                .foregroundColor(.white)
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(Capsule().fill(Color.etv.spruce.opacity(0.92)))
                .padding(Space.xs)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.media, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.media, style: .continuous).strokeBorder(Color.etv.separator, lineWidth: 1))
            .frame(minWidth: Tap.minimum, minHeight: Tap.minimum)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Demo: \(PlanEngine.demoName(id)), \(isIllustration ? "illustration" : "photo")")
        .accessibilityHint("Opens a larger animated view")
    }
}

// MARK: - Lift controls

@MainActor
struct LiftControls: View {
    @EnvironmentObject var model: AppModel
    let liftKey: String
    let day: Day
    @State private var entering = false

    var body: some View {
        let hint = model.engine.liftHint(liftKey, on: day)
        let step: Double = hint.unit == "kg" ? 2.5 : 5
        let current = Double(hint.currentWeightText.replacingOccurrences(of: ",", with: ".")) ?? hint.lastWeight
        // The core's progression sentences contain "→ <new weight>". (Cleaner: add `suggestedWeight: Double?` to LiftHint.)
        let suggestion: Double? = (hint.text?.contains("→") ?? false) ? hint.lastWeight.map { $0 + step } : nil

        VStack(alignment: .leading, spacing: Space.s) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.m) { stepper(current, step, hint.unit); easy(hint) }
                VStack(alignment: .leading, spacing: Space.s) { stepper(current, step, hint.unit); easy(hint) }
            }
            if let h = hint.text { RichText(h, style: .footnote, color: Color.etv.textSecondary, boldColor: Color.etv.achievement) }
            if let s = suggestion, s != current {
                Button {
                    Haptics.step()
                    model.act(.setLiftWeight(lift: liftKey, weight: s, day: day))
                } label: {
                    Label("Use \(plainNumber(s)) \(hint.unit)", systemImage: "arrow.up")
                        .etv(.subhead)
                        .foregroundColor(Color.etv.achievement)
                        .padding(.horizontal, Space.l)
                        .frame(minHeight: Tap.minimum)
                        .overlay(Capsule().strokeBorder(Color.etv.achievement, lineWidth: 1.5))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("use-" + liftKey)
            }
        }
        .sheet(isPresented: $entering) { WeightEntrySheet(liftKey: liftKey, day: day, unit: hint.unit, start: current) }
    }

    private func set(_ w: Double?) { model.act(.setLiftWeight(lift: liftKey, weight: w, day: day)) }

    private func stepper(_ current: Double?, _ step: Double, _ unit: String) -> some View {
        HStack(spacing: 0) {
            stepButton("minus", "Lighter by \(plainNumber(step)) \(unit)") { set(max(0, (current ?? step) - step)) }
            Button { entering = true } label: {
                VStack(spacing: 0) {
                    Text(current.map(plainNumber) ?? "–").etv(.numeralM).foregroundColor(Color.etv.textPrimary)
                    Text(unit).etv(.caption).foregroundColor(Color.etv.textSecondary)
                }
                .frame(minWidth: 72, minHeight: Tap.stepper)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("weight-" + liftKey)
            .accessibilityLabel("Weight")
            .accessibilityValue(current.map { "\(plainNumber($0)) \(unit == "kg" ? "kilograms" : "pounds")" } ?? "not set")
            .accessibilityHint("Double tap to type an exact weight")
            .accessibilityAdjustableAction { dir in
                switch dir {
                case .increment: set((current ?? 0) + step)
                case .decrement: set(max(0, (current ?? step) - step))
                @unknown default: break
                }
            }
            stepButton("plus", "Heavier by \(plainNumber(step)) \(unit)") { set((current ?? 0) + step) }
        }
        .background(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).fill(Color.etv.elevatedSurface))
        .overlay(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).strokeBorder(Color.etv.separator, lineWidth: 1))
    }

    private func stepButton(_ symbol: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button { Haptics.step(); action() } label: {
            Image(systemName: symbol).font(.system(size: 18, weight: .bold))
                .foregroundColor(Color.etv.textPrimary)
                .frame(width: Tap.stepper, height: Tap.stepper)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityHidden(true)       // VoiceOver users use the adjustable weight value instead
    }

    private func easy(_ hint: LiftHint) -> some View {
        Button {
            Haptics.tick(on: !hint.feltEasyOn)
            model.act(.toggleLiftEasy(lift: liftKey, day: day))
        } label: {
            HStack(spacing: Space.s) {
                Image(systemName: hint.feltEasyOn ? "checkmark.square.fill" : "square").font(.system(size: 22))
                    .foregroundColor(hint.feltEasyOn ? Color.etv.achievement : Color.etv.tickRing)
                Text(hint.chipLabel).etv(.subhead).foregroundColor(Color.etv.textPrimary)
            }
            .frame(minHeight: Tap.minimum, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("easy-" + liftKey)
        .accessibilityLabel(hint.chipLabel)
        .accessibilityValue(hint.feltEasyOn ? "on" : "off")
        .accessibilityAddTraits(.isToggle)
    }
}

/// Typing an exact weight (rare). Saves on Done; the stepper and the hint button save immediately.
struct WeightEntrySheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let liftKey: String
    let day: Day
    let unit: String
    let start: Double?
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Text("Weight").etv(.title2)
            HStack(spacing: Space.m) {
                TextField("0", text: $text)
                    .etv(.numeralL)
                    .decimalKeyboard()
                    .focused($focused)
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, Space.m)
                    .frame(minHeight: 56)
                    .background(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).fill(Color.etv.elevatedSurface))
                    .onSubmit(save)
                    .accessibilityIdentifier("weight-field-" + liftKey)
                Text(unit).etv(.title3).foregroundColor(Color.etv.textSecondary)
            }
            HStack(spacing: Space.m) {
                Button("Clear", role: .destructive) { model.act(.setLiftWeight(lift: liftKey, weight: nil, day: day)); dismiss() }
                    .frame(minHeight: Tap.minimum)
                Spacer()
                Button("Done", action: save)
                    .etv(.itemName)
                    .foregroundColor(Color.etv.onAccent)
                    .padding(.horizontal, Space.xxl)
                    .frame(minHeight: Tap.minimum)
                    .background(Capsule().fill(Color.etv.accent))
                    .buttonStyle(.plain)
            }
        }
        .padding(Space.xl)
        .background(Color.etv.elevatedSurface.ignoresSafeArea())
        .onAppear { text = start.map(plainNumber) ?? ""; focused = true }
        #if os(iOS)
        .presentationDetents([.height(280)])
        #else
        .frame(width: 360)
        #endif
    }

    private func save() {
        let t = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let v = Double(t), v >= 0 else { return }       // not a number: stay open
        model.act(.setLiftWeight(lift: liftKey, weight: v, day: day))
        dismiss()
    }
}
```

#### `Shared/TodaySession.swift`
```swift
import SwiftUI
import EarnTheViewCore

// Shared/TodaySession.swift  (NEW file; `SessionCard` in TodayView.swift is deleted and its call sites use `SessionSection`)
// One session = one card: kind glyph + title + count, the explanatory paragraph collapsed to two lines, swaps behind a menu,
// then the rows. BackBox, ShinBox, RunControls, PreStartCard and NoteCard in TodayView.swift are unchanged.

@MainActor
struct SessionSection: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let session: Session
    let day: Day
    @State private var lineOpen = false

    var body: some View {
        let engine = model.engine
        let doc = model.data.dayDoc(day)
        let swap = engine.activeSwap(for: session, in: doc)
        let replaced = swap != nil && !(swap!.option.keepsSession)
        let progress = engine.progress(of: session, in: doc)
        let kind = SessionKind(sessionID: session.id)

        VStack(alignment: .leading, spacing: Space.m) {
            header(kind: kind, progress: progress, swapActive: swap != nil)

            if let line = session.line, !line.isEmpty, !replaced {
                VStack(alignment: .leading, spacing: 0) {
                    RichText(line, style: .callout, color: Color.etv.textSecondary)
                        .lineLimit(lineOpen ? nil : 2)
                    Button {
                        withAnimation(Motion.resolved(Motion.expand, reduceMotion: reduceMotion)) { lineOpen.toggle() }
                    } label: {
                        Text(lineOpen ? "Less" : "Read the rules").etv(.subhead).foregroundColor(Color.etv.textSecondary)
                            .frame(minHeight: Tap.minimum, alignment: .leading).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("rules-" + session.id)
                    .accessibilityValue(lineOpen ? "expanded" : "collapsed")
                }
            }
            if session.hasHikePicker { hikePicker(engine) }
            if let opts = session.swapOptions, !opts.isEmpty { swapMenu(opts, active: swap) }

            if replaced, let sw = swap {
                swapBlock(sw, doc: doc, engine: engine)
            } else {
                if let sw = swap {
                    Note { RichText("<b>\(Content.swapLabels[sw.key] ?? sw.option.label):</b> \(sw.option.text)", style: .callout) }
                }
                VStack(spacing: 0) {
                    ForEach(Array(session.items.enumerated()), id: \.element.id) { i, item in
                        if i > 0 { Rectangle().fill(Color.etv.separator).frame(height: 1) }
                        ItemRow(session: session, item: item, day: day)
                    }
                }
            }
            if session.hasRestTimer && !replaced {
                Button { Haptics.timerStart(); model.startTimer(TimerSpec.rest(day: day)) } label: {
                    Label("Rest 1:30", systemImage: "timer").etv(.subhead).foregroundColor(Color.etv.accent)
                        .padding(.horizontal, Space.l).frame(minHeight: Tap.minimum)
                        .overlay(Capsule().strokeBorder(Color.etv.accent, lineWidth: 1.5)).contentShape(Capsule())
                }
                .buttonStyle(.plain).accessibilityIdentifier("rest-timer")
            }
            if let foot = session.foot, !foot.isEmpty { RichText(foot, style: .footnote, color: Color.etv.textSecondary) }
            if session.hasBackCheck { BackBox(day: day) }
            if session.hasShinCheck { ShinBox(day: day) }
        }
        .padding(.horizontal, Space.l).padding(.vertical, Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.etv.surface)
        .overlay(alignment: .leading) { Rectangle().fill(kind.color).frame(width: 3).accessibilityHidden(true) }
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.etv.separator, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(session.title), \(progress.done) of \(progress.total) done")
    }

    private func header(kind: SessionKind, progress: Progress, swapActive: Bool) -> some View {
        HStack(alignment: .center, spacing: Space.m) {
            Image(systemName: kind.symbol).font(.system(size: 22, weight: .semibold)).foregroundColor(kind.color)
                .frame(width: 28).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(session.title).etv(.title1).foregroundColor(Color.etv.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                Text(session.mins).etv(.subhead).foregroundColor(Color.etv.textSecondary)
            }
            Spacer(minLength: Space.s)
            if !session.items.isEmpty && !swapActive {
                VStack(spacing: Space.xxs) {
                    ProgressRing(done: progress.done, total: progress.total, size: 48)
                    if session.tickAll {
                        Button { model.act(.toggleAll(sessionId: session.id, day: day)) } label: {
                            Text(progress.done == progress.total ? "Untick all" : "Tick all").etv(.subhead).foregroundColor(Color.etv.accent)
                                .frame(minHeight: Tap.minimum).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).accessibilityIdentifier("tickall-" + session.id)
                    }
                }
            }
        }
    }

    private func swapMenu(_ opts: [SwapOption], active: ActiveSwap?) -> some View {
        Menu {
            ForEach(opts, id: \.key) { o in
                Button { model.act(.toggleSwap(sessionId: session.id, option: o.key, day: day)) } label: {
                    if active?.key == o.key { Label(o.label, systemImage: "checkmark") } else { Text(o.label) }
                }
            }
        } label: {
            Label(active.map { "Swapped: \(Content.swapLabels[$0.key] ?? $0.option.label)" } ?? "Can’t do it today?", systemImage: "arrow.triangle.swap")
                .etv(.subhead).foregroundColor(Color.etv.textPrimary)
                .padding(.horizontal, Space.l).frame(minHeight: Tap.minimum)
                .overlay(Capsule().strokeBorder(active == nil ? Color.etv.separator : Color.etv.accent, lineWidth: 1.5))
                .contentShape(Capsule())
        }
        .accessibilityIdentifier("swap-menu-" + session.id)
    }

    private func hikePicker(_ engine: PlanEngine) -> some View {
        let hd = engine.hikeWeekday(for: day)
        return HStack(spacing: Space.s) {
            Text(TodayText.hikeDayLabel).etv(.footnote).foregroundColor(Color.etv.textSecondary)
            Chip(title: TodayText.saturday, on: hd == 6, id: "today-hike-sat") { model.act(.setHikeDay("sat", viewing: day)) }
            Chip(title: TodayText.sunday, on: hd == 0, id: "today-hike-sun") { model.act(.setHikeDay("sun", viewing: day)) }
        }
    }

    // Unchanged logic from SessionCard.swapBlock (restyled with tokens).
    private func swapBlock(_ sw: ActiveSwap, doc: DayDoc, engine: PlanEngine) -> some View {
        let sid = session.id + ":swap"
        let on = doc.isTicked(sid)
        return VStack(alignment: .leading, spacing: Space.m) {
            RichText("<b>\(Content.swapLabels[sw.key] ?? sw.option.label):</b> \(sw.option.text)", style: .body)
            if let demos = sw.option.demos, !demos.isEmpty {
                ForEach(Array(Set(demos)).sorted(), id: \.self) { id in
                    HStack(alignment: .top, spacing: Space.m) {
                        if GIFLibrary.has(id) { RowThumb(id: id, more: 0) }
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text(PlanEngine.demoName(id)).etv(.itemName)
                            DemoLinks(ids: [id])
                        }
                    }
                }
            }
            HStack(alignment: .center, spacing: Space.m) {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(TodayText.swapDoneTitle).etv(.itemName)
                    Text(TodayText.swapDoneCue).etv(.callout).foregroundColor(Color.etv.textSecondary)
                }
                Spacer()
                if let spec = engine.swapTimerSpec(for: session, in: doc, day: day) {
                    ActionButton(title: TodayText.startTimer, primary: true) { model.startTimer(spec) }
                }
                TickControl(isOn: on, label: TodayText.swapDoneTitle, identifier: "tick-" + sid) { model.act(.toggleTick(key: sid, day: day)) }
            }
            if let why = session.swapWhy, !why.isEmpty {
                Details(summary: TodayText.whySwap) { RichText(why, style: .callout, color: Color.etv.textSecondary) }
            }
        }
        .padding(Space.m)
        .background(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).fill(Color.etv.groupedBackground))
    }
}

// MARK: - Header: the ridge is the progress bar

/// Spruce band with the date, the one-line headline, and a ridge whose sun climbs from the left edge to the right as items are ticked.
/// Replaces `Band(...)` + `DayNav` in TodayView only (other screens keep `Band` until Iteration 3).
struct TodayHeader: View {
    @Environment(\.screenID) private var screenID      // UI tests find the title as `screen-today` and the kicker as `band-kicker`
    let screen: TodayScreen
    let previous: () -> Void
    let today: () -> Void
    let next: () -> Void

    var body: some View {
        // "Week 1 of 12 · Block 1: Rebuild" -> "Week 1 of 12, Block 1: Rebuild" (sentence, no tracked capitals)
        let kicker = screen.header.kicker.replacingOccurrences(of: " · ", with: ", ")
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .center) {
                Text(kicker).etv(.subhead).foregroundColor(Color.etv.bandSecondary)
                    .accessibilityIdentifier("band-kicker")
                Spacer(minLength: Space.s)
                DayStepper(isToday: screen.isToday, previous: previous, today: today, next: next)
            }
            Text(screen.header.title).etv(.largeTitle).foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("screen-" + screenID)
            RichText(screen.header.lineHTML, style: .body, color: Color.etv.bandText, boldColor: Color(hex: 0xFFD9CC))
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text("\(screen.done)").etv(.numeralL).foregroundColor(.white)
                Text("of \(screen.total) done").etv(.subhead).foregroundColor(Color.etv.bandSecondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(screen.done) of \(screen.total) items done")
        }
        .padding(.horizontal, Space.margin).padding(.top, Space.s).padding(.bottom, 64)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .bottom) { RidgeProgress(fraction: screen.fraction).frame(height: 56).accessibilityHidden(true) }
        .background(Color.etv.spruce.ignoresSafeArea(edges: .top))
    }
}

struct DayStepper: View {
    let isToday: Bool
    let previous: () -> Void
    let today: () -> Void
    let next: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            stepper("chevron.left", "Previous day", previous)
            Button(action: today) {
                Text("Today").etv(.subhead).foregroundColor(isToday ? Color.etv.bandSecondary : .white)
                    .padding(.horizontal, Space.s).frame(minHeight: Tap.minimum).contentShape(Rectangle())
            }
            .buttonStyle(.plain).disabled(isToday).accessibilityIdentifier("day-today")
            stepper("chevron.right", "Next day", next)
        }
    }
    private func stepper(_ symbol: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                .frame(width: Tap.minimum, height: Tap.minimum).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(label).accessibilityIdentifier(symbol == "chevron.left" ? "day-prev" : "day-next")
    }
}

/// Far ridge in the band with the sun sitting on it at x = progress. Decorative: the count beside the title is the real readout.
struct RidgeProgress: View {
    let fraction: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { g in
            let f = max(0, min(1, fraction))
            let x = 0.06 + 0.88 * f
            ZStack(alignment: .bottom) {
                RidgeShape.far.fill(Color(hex: 0x2B5547))
                RidgeShape.near.fill(Color.etv.background).frame(height: 28)
                Circle().fill(Color.etv.accentOnBand).frame(width: 24, height: 24)
                    .position(x: g.size.width * x, y: g.size.height * ridgeY(at: x) - 10)
                    .animation(Motion.resolved(Motion.dayChange, reduceMotion: reduceMotion), value: f)
            }
        }
    }

    /// Height of the far ridge (0 = top, 1 = bottom of the frame) at x, by linear interpolation of its points.
    private func ridgeY(at x: Double) -> Double {
        let pts = RidgeShape.far.points
        guard var prev = pts.first else { return 0.5 }
        for p in pts.dropFirst() {
            if Double(p.x) >= x {
                let t = (x - Double(prev.x)) / max(0.0001, Double(p.x - prev.x))
                return Double(prev.y) + t * Double(p.y - prev.y)
            }
            prev = p
        }
        return Double(prev.y)
    }
}
```

#### `Shared/Previews.swift`
```swift
#if DEBUG
import SwiftUI
import EarnTheViewCore

// Shared/Previews.swift  (NEW, DEBUG only). Uses the app's own demo mode, so previews never touch the real store.

@MainActor
enum PreviewSupport {
    static func model() -> AppModel {
        UserDefaults.standard.set(true, forKey: "ETVDemo")
        UserDefaults.standard.set("2026-12-21", forKey: "ETVDate")     // a Heavy Monday
        return AppModel()
    }
    static func session(_ m: AppModel, _ id: String) -> Session {
        m.engine.plan(for: m.viewing).morning.first { $0.id == id } ?? m.engine.plan(for: m.viewing).morning[0]
    }
}

private struct RowPreview: View {
    @StateObject var model = PreviewSupport.model()
    var body: some View {
        let gym = PreviewSupport.session(model, "gym")
        ScrollView {
            VStack(spacing: Space.l) {
                // the first lift, and the warm-up
                ItemRow(session: gym, item: gym.items.first { $0.lift != nil } ?? gym.items[0], day: model.viewing)
                ItemRow(session: gym, item: gym.items[0], day: model.viewing)
            }
            .padding(Space.l)
        }
        .background(Color.etv.background)
        .environmentObject(model)
    }
}

private struct TodayPreview: View {
    @StateObject var model = PreviewSupport.model()
    var body: some View {
        NavigationStack { TodayView() }.environmentObject(model)
    }
}

#Preview("Row, light") { RowPreview().preferredColorScheme(.light) }
#Preview("Row, dark") { RowPreview().preferredColorScheme(.dark) }
#Preview("Row, accessibility 3") { RowPreview().preferredColorScheme(.dark).environment(\.dynamicTypeSize, .accessibility3) }
#Preview("Today, dark") { TodayPreview().preferredColorScheme(.dark) }
#Preview("Today, light") { TodayPreview().preferredColorScheme(.light) }
#Preview("Today, accessibility 3") { TodayPreview().environment(\.dynamicTypeSize, .accessibility3) }
#endif
```

## Decisions & open questions (the 3 I am least sure about)

1. **Whether the listings compile as written.** They parse, and I used only APIs available on iOS 16 / macOS 13 (`View.tracking`, `ViewThatFits`, `Menu`, `presentationDetents` behind `#if os(iOS)`, `accessibilityAdjustableAction`), but I could not type-check against SwiftUI. The most likely friction: `@MainActor` calls to `Haptics` from non-isolated closures, `RidgeShape.far.points` visibility, and `attributed(_:boldColor:)` use inside `RichText`.
2. **The free-account feasibility of the Live Activity (2.8) and complications (2.9).** Both are scheduled in Iteration 2 with fallbacks (notifications, a static complication), but their value depends on capabilities I could not verify. Do a one-hour spike on the user's real devices before committing the Large estimate.
3. **Priority of the Mac (3.8-3.10) over the Watch's polish.** I put the Mac last because the user's loop happens on the phone and wrist; but the Mac is also where the 7-day-renewal build runs (the Mac builds both). If the Mac window is the user's main planning tool, move 3.9 (menus and shortcuts) earlier; it is cheap.
