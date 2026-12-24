# Earn the View: design overhaul, summary of Phases 1-9

Date: 2026-12-20. Documents in `docs/design/`: `01` competitive teardown (Phase 1), `02` audit, `03` principles, `04` design system, `05` iPhone screens, `06` Watch, `07` Mac, `08` cross-platform and OS decision, `09` backlog and Iteration 1 code. No app code in the repo was changed.

## What the work found
- Ticking is already as fast as Hevy or MacroFactor (1 tap). **The loop is slow only on lifts**: the weight is a keyboard field (about 4 interactions, and ticking does not save "same as last time", so the "+5 lb" history never builds), and the 90 s rest is a manual button at the bottom of the card. A full gym day costs about **30-35 interactions** now and about **8-13** after the redesign (02, section 1).
- The first tick on Heavy Monday sits at about 60% of screen height behind a 370 pt band, an 8-line paragraph, swap chips and five autoplaying GIFs. The timer panel covers a third of the screen.
- Palette is mostly sound; the failures are non-text: the empty tick ring is 2.6-2.7:1 (needs 3:1), two tinted pills are 4.41 and 4.49:1.

## The design in one paragraph
Dark-first spruce and trail red, kept. Barlow Condensed for titles and every numeral (tabular, verified `tnum` in the bundled fonts), Barlow for text, no tracked capitals or dot-joined meta strings. One accent meaning (act here or this is live), glacier blue for progression, session-type colours as a stripe plus a glyph. The tick is a rounded square (progress is a circle), 44 drawn and 56 hit. A lift is "tick = same weight", a stepper for ±5 lb, a "Felt easy" checkbox and a "Use 100 lb" button. The rest starts itself after the second lift of a pair and lives in a 72 pt dock, a Live Activity and a wrist haptic. The Watch is a "next item" page with a 60 pt button, the Crown for weight and ±15 s, and haptics as the primary channel. The Mac plans and reviews: three columns, tables, menus, keyboard shortcuts, an optional big-screen session window.

## Top 10 changes (ordered by impact on the loop)
1. **Tick confirms the weight**, so history builds and the hint works (`ItemRow.toggle`; 05 §1.6).
2. **Weight stepper replaces the keyboard field** (±5 lb / 2.5 kg, tap the number to type; 05 §1.6).
3. **Rest starts itself** after A2/B2 and never covers the next lift: 72 pt dock instead of a 290 pt panel (05 §2).
4. **Cut the chrome above the first tick**: header 370 → about 240 pt, paragraph collapsed to 2 lines, swaps behind a menu, thumbnails still and smaller (05 §1; code in 09).
5. **Semantic tokens**: `Color.etv.*`, `ETVTextStyle`, `Space/Radius/Tap/Motion`; every pair contrast-checked in both modes (04).
6. **Design out the AI tells**: sentence-case kicker, no ALL-CAPS tags, no "A · B · C" strings, one count instead of three (04 §3, 05).
7. **Watch "Now" page** with a full-width tick, Crown weight, Always-On variant, a real haptic map (06).
8. **Live Activity and local notifications** for locked-phone rest (display-only on iOS 16.1, buttons on 17); a notification mirrors to the wrist for free (05 §2.6).
9. **Check-in trend charts** with two-layer discipline: pale raw dots, strong trend line, honest gaps, fixed axis (05 §6).
10. **Safety kept in the flow**: back/shin status chip on the card, the red-flag card always first on Back care, traffic lights as glyph + word + range (05 §1.9, §7).

## Verification (done and not done)
- **Contrast:** computed with python for every text/background pair in both modes; all listed pairs pass (04 §1.3). Two earlier values failed and were changed.
- **Colour blindness:** Machado matrices plus ΔE2000 for status and session sets. Red/green status collapses under deuteranopia (ΔE 1.8 dark); the design never uses hue alone (glyph + word + shape). Weak session pairs are listed in 04 §1.4.
- **Swift code:** every listing passes `swiftc -parse`. **Not type-checked or built** (no SwiftUI here).
- **Not verified from here:** Phase 1's competitor visuals (memory-based), the SF Symbol names on iOS 16, Live Activity / App Group feasibility on a free Apple ID, whether the Watch extended runtime session keeps the app frontmost, iOS 26 API names, and that `monospacedDigit()` applies Barlow's `tnum` (the feature is present in all four font files).

## Needs a higher minimum OS?
**No** for Iterations 1-3 on iOS 16 / watchOS 9 / macOS 13. Gate with `#available`: interactive Live Activity buttons (iOS 17), Smart Stack and double-tap (watchOS 10 / 10.1), Liquid Glass APIs (26). Avoid `.sensoryFeedback` (iOS 17), `.inspector` and `onKeyPress` (macOS 14). Recommendation: keep the floor, gate newer features (08 §4).

## Needs a new feature (not designed)
Per-set logging and set types; session duration and tick timestamps; Apple Health; share cards; iCloud sync; interactive Live Activity on iOS 16; a Mac-to-phone merge. Small additive core changes the design relies on are listed in 09 §1.

## The 3 least-sure decisions of each phase (collected)
- **02 Audit:** (1) rating the tall band and 8-line paragraph "critical" from one screenshot, (2) rating "tick doesn't save weight" critical from reading the code, not from the user's data, (3) rating the missing Watch "next item" page critical without knowing how the phone is carried.
- **03 Principles:** (1) a stepper over a keypad assumes 5 lb jumps cover most changes, (2) "the last tick ends the session" is a UI moment, not a record, (3) dark by default vs following the system.
- **04 Design system:** (1) glacier blue as a new brand hue, (2) six session colours may be more colour than needed (two pairs are close under colour blindness), (3) still thumbnails vs an animated preview.
- **05 iPhone:** (1) auto-rest depends on the `label` ending in "2", (2) multi-phase Live Activity labels may go stale while suspended, (3) the stepper as primary weight control.
- **06 Watch:** (1) no "Felt easy" on the wrist, (2) extended runtime session behaviour and App Groups on a free account, (3) Crown ±15 s on the timer.
- **07 Mac:** (1) a Now panel as a third column, (2) the big-screen Session window may serve no real use, (3) Space as "tick next".
- **08 Cross-platform:** (1) Mac as editor vs read-only viewer when data is separate, (2) one-owner timers when the phone usually starts the rest, (3) toggles replayed across devices can cancel out (suggest `markDone` for ticking on).
- **09 Backlog:** (1) whether the listings compile as written, (2) Live Activity and complication feasibility on a free account, (3) putting the Mac last.
- **01 Teardown (carried over):** competitor visuals are from memory, Crown/Watch timer behaviour unconfirmed, MacroFactor Workouts chart quality unconfirmed.

## Iteration 1 — built (branch `iteration-1`, now merged into `main` and compiled; see CLAUDE.md "Current state")

**Status:** code written on `iteration-1`. No macOS build had run when this was written: nothing had been type-checked against SwiftUI, no UI test had run, no screenshots existed. Core: `swift test` = 66 tests pass (57 old + 9 new), no golden changed.

**What changed**
- Tokens: `Shared/Colors.swift`, `Typography.swift`, `Spacing.swift`; `Theme.*` names now point at the tokens. Contrast fixes: empty tick ring 2.5:1 → 4.6:1; control outlines use that ring; primary buttons use an on-accent label (white on dark-mode trail red was 2.8:1); traffic-light buttons get on-fill colours.
- `TickControl` (44 drawn / 56 hit); `TickButton` is a shim. `ItemRow` rewritten: ±5 lb / ±2.5 kg stepper (tap the number for an exact-weight sheet), Felt easy, "Use N lb", one "Steps, demos, why" disclosure.
- Core: `AppCore.apply` saves last session's weight when a lift is ticked on with an empty box; `PlanEngine.startsRest`, `suggestedWeight`. Plain `AppData.apply` is unchanged, so parity is intact.
- Auto 90 s rest on A2/B2 (setting `etv.autoRest`, Setup chips); the timer bar is now a slim 72 pt dock with Pause 56 / Skip / Stop 44.
- Today: `TodayHeader` (sentence-case kicker, one count, ridge sun as progress, 44 pt day stepper), `SessionSection` (paragraph 2 lines, swaps in a Menu). No tracked caps or "A · B · C" in shared screens (core strings are de-dotted in the views, so the goldens stay as they are). Mac sidebar brand mark kept.
- UI tests migrated (`weight-*` stepper/sheet ids, `swap-menu-*`, auto-rest check, Setup rest chips); every old id kept.

**Verified:** core tests; `swiftc -parse` on every Swift file; pbxproj validator. **Not verified:** everything SwiftUI, both UI-test suites, the screenshots, the Watch build.

**3 least-sure decisions**
1. Whether it compiles: the listings were adapted by reading only. Likeliest friction: `Menu` + `.menuStyle(.borderlessButton)` accessibility on macOS (the swap-menu UI test reads its label), `@MainActor` `Haptics` calls, the weight sheet on the Mac.
2. The tests find the swap options as `menuItems` (Mac) / `buttons` (iPhone) and expect the weight number's accessibility value "185 pounds"; both are guesses about XCUITest's view of SwiftUI.
3. "Slim dock" was read as shrinking the existing `TimerBar` to 72 pt (no dock existed in the repo); the iOS weight sheet uses medium/large detents with Done in the top row so the keyboard cannot cover it, untested.

## Iteration 2, iPhone and shared timer (branch `iteration-2`)
- 2.1 `TimerDock` (72 pt: ring, 40 pt digits, Pause 56, +15, Skip) and `TimerSheet` (big ring, −15/Pause/+15/Skip, Stop); the 290 pt panel is gone on iPhone. Stop is in the sheet and the dock's long-press menu (Mac keeps a Stop button).
- 2.2 `SessionTimer.addSeconds(_:)`, `phaseFraction`, `upcomingPhaseEnds`; core tests in `TimerAndWatchTests`.
- 2.3 `TimerNotifications`: one local notification per phase end, rescheduled on start/pause/skip/+15/stop; permission asked on first timer.
- 2.10 Setup (iPhone): haptics switch (`etv.haptics`), auto-rest switch (existing), notification explainer with "Allow notifications", Watch "Return to App" tip.
- Status: build green; UI tests green (Mac 6/6, iPhone 4/4, Stop via the sheet verified); screenshots checked (dock and Today/Setup fine in light and dark). The Watch switch over `HapticCue` now goes through `WatchHaptics`.

## Iteration 2, Watch side (branch `iteration-2-watch`)

- 2.4 done: `NowView` (next item, 60 pt Done button, Crown weight with minus/plus fallback), paged root (`WatchRoot`: Now, Today), Today rows without cues, no caps in headers, timer chip to reopen a swiped-away timer.
- 2.5 done: timer page with ring, tap digits to pause, 52 pt Pause/Skip, Crown ±15 s (only while running), sentence-case phase names, Always-On variant (thin ring, digits once a second), Stop in the toolbar, "Done" screen returns to Now after 2 s unless touched.
- 2.6 done: `WatchHaptics` map including `hardPhase`, `restDone`, `dayComplete`, one `.retry` after 10 s unsynced; auto-rest after A2/B2 (uses `startsRest`).
- 2.7 done: `WatchItem` lift fields, weight saved on Done or after 1.5 s; Done sends `markDone` (on), un-tick sends `toggleTick`; last time's weight carried when the box is empty.
- Not done: tomorrow's session name on the all-done state, double-tap gesture, "Last synced" line, Watch screenshots (the screenshots workflow has no Watch step). Built green on CI; never run on a device or simulator.

## Iteration 3, iPhone and shared screens (branch `iteration-3`, now merged into `main`; see CLAUDE.md "Current state")

**Status:** written without a Swift toolchain in the container; see the CI notes in the branch's last commit message for what has been compiled.

- 3.1 Check-in trends: `Shared/TrendCharts.swift` (`TrendCard`, `LiftTrendCard`, `RunChart`), one small chart per rating on a fixed 1-5 axis, pale raw dots under a 3-week trend line, missed weeks stay gaps, direction in words plus an arrow glyph, audio-graph descriptors. `chartTrend` token in `Colors.swift`.
- 3.2 Core: `liftHistory(_:)`, `liftTrends`, `ratingTrends`, `weekDoneFraction`, `dayCompleteSummary` in `Trends.swift`, tests in `TrendsTests.swift`.
- 3.3 Rating control: 48 pt discs, selected disc filled with `textPrimary`, "poor" and "great" under the ends.
- 3.4 `DaySummaryCard` first on Today when every morning item is ticked.
- 3.5 Week rows: glyph plus short name per session, done count, today bar and tag, short band with 44 pt week stepper.
- 3.6 12 weeks: three block rows of four 56 pt squares ("now", "easy", done check), directly labelled bar chart.
- 3.7 `Band` is the short variant; no tracked caps, no sun (Today keeps its own header).
- Demo: `-ETVStart yyyy-mm-dd` loads sample check-ins and lift logs for screenshots.

## Iteration 4, Setup items (4.4, 4.5, 4.6): branch `iteration-4-setup`

- **4.4 Onboarding:** `Shared/OnboardingView.swift`. A four-step sheet (start date, units, hike day, prep) shown once, only when the plan is still pre-start and `etv.onboarded` is unset. "Skip" is always visible; each choice saves at once through the same actions as Setup. Never shown in demo or `-ETVFreshStore` launches, so UI tests are unaffected; `-ETVOnboarding YES` forces it (screenshots).
- **4.5 Appearance:** `Shared/Appearance.swift`. System / Dark / Light chips in Setup (`etv.appearance`), applied with `preferredColorScheme` at the app root. Increase Contrast: `Color(light:dark:lightHC:darkHC:)` in `Colors.swift`, used for textPrimary, textSecondary, textTertiary, separator, accent and tickRing. The HC values are chosen, not yet measured.
- **4.6 Expiry banner:** reads `ExpirationDate` from the embedded provisioning profile (iPhone builds installed from Xcode only). Banner at the top of the app when 2 days or less remain, dismissible per day, plus a "This install" card in Setup. Hidden on the simulator, Mac and any build without a profile. `-ETVExpiryDays N` fakes it.
- **Not verified on a Mac yet** unless CI results are listed in the hand-off.

## Iteration 4: Back care, Videos, Why (branch `iteration-4-safety`)

**Done:** 4.3 and 4.7 (presentation and ordering only; plan text, safety copy and links untouched).
- `Shared/SafetyViews.swift`: `TrafficLightButton` (glyph + word + range, 56 pt, ids `back-g/y/r`, `shin-g/y/r` unchanged), `SafetyChip` ("Back: green", "Back: not checked", "Back: red, stop"; shins likewise) shown in the gym and run card header, `RedFlagCard` (2 pt destructive outline, `xmark.octagon.fill`, never collapsed, pinned first), `BackCareView`.
- Traffic-light rows on the Back care page get a glyph per tone next to the core's own words.
- Why: rules are disclosure rows (`why-rule-N`, 44 pt, "Why rule N, collapsed"). Videos: search field (`videos-search`), "No demos match" + Clear search, rows with 96 pt thumbnail, "Watch on YouTube" and "Show animation".
- UI test: `testSafetyPages`, plus a chip check in the Today flow.

**Not done:** the chip does not scroll to the check on tap (it needs the Today scroll proxy, owned elsewhere); the Back care page does not repeat the hinge-stage buttons (they stay in the Today back check). Videos uses an inline search field, not `.searchable`, so it works without a navigation container.

**Not verified:** nothing SwiftUI has been compiled yet.

## Iteration 3, Mac status (branch `iteration-3-mac`)

**Update:** 3.8, 3.9 and 3.10 are now built and in `main` (compact rows, picked row in the Now panel, row hover and focus, Week columns, 12-week grid). The grid is a SwiftUI `Grid`, not `Table`. The notes below describe the first pass. Checked by build and offscreen drawings only, not by real clicks.

- **3.8 partial.** Today on a window of 1000 pt or more gets a Now panel (340 pt, right of the content) showing the next unticked item: big demo, cue, steps, demo links and the running timer; it is hidden on narrower windows and on other screens. It is an `HStack` inside the detail column, not a third `NavigationSplitView` column (a hidden third column is fragile on macOS 13, and the sidebar keeps its plain button rows). No row selection model yet: the panel follows "next item". `MacTodayView` density is not done (Today is still the shared view).
- **3.9 done except row hover/focus.** `Mac/MacCommands.swift`: File (Export, Import: open Setup), View (⌘1 to ⌘8, Session Window ⌥⌘S), Plan (⌘T, ⌘[ ⌘], ⌥⌘[ ⌥⌘], Easy Week ⌥⌘E), Session (Tick Next ⌘Return, weight ⌃⌘↑/↓, Felt Easy ⌘E, Rest ⌘R, Pause ⇧⌘P, Skip ⇧⌘→, Stop ⌘.), Help. Deviations from 07: no global Space (it would fight the note field; Space works in the Session window), weight uses ⌃⌘↑/↓ because ⌥↑/↓ move the caret in text. Toolbar date control (previous, Today, next) and a Session window button; sidebar rows have a hover state and tooltip.
- **3.10 partial.** Session window (`Window("Session")`, Space ticks, ↑/↓ weight, E, R) and a menu bar timer (`MenuBarExtra`) are in. `Table` for Week and the 12-week plan is not: those views belong to the iPhone check-in work.
