# Earn the View: Phase 2, Audit of the current app

Date: 2026-12-20. Scope: every current screen on iPhone, Apple Watch and Mac, against the Phase 1 findings (`01-competitive-teardown.md`, "P1 #n" = its Steal-this list, "A#n" = its Avoid-this list) and Apple's Human Interface Guidelines (HIG).

## 0. Method and evidence

- **Read:** `README.md`, `Shared/Theme.swift`, `TodayView.swift`, `ItemRow.swift`, `TimerBar.swift`, `Metrics.swift`, `AppModel.swift`, `Platform.swift`, `iOS/PhoneRootView.swift`, `Mac/MacRootView.swift`, all `Watch/*.swift`, `PlanModels.swift`, `PlanLogic.swift`, `WatchToday.swift`, plus skims of Week, 12 weeks, Check-in, Pages and Setup.
- **Looked at:** `final-overview.png`, `final-iphone-gym-dark.png`, `final-iphone-timer-dark.png`, `final-iphone-plan-light.png`, `final-iphone-checkin-light.png`, `final-mac-gym-fullscreen.png`. I did not open every `round2-*` file; they are earlier rounds of the same screens.
- **Computed:** contrast ratios for the current palette (python, WCAG 2.x formula). Numbers below are computed, not estimated.
- **Not done:** I have not run the app. Nothing here was measured on a device. Screenshot-based claims are marked "(screenshot)". The `polish3-overview.png` file does not exist.
- Severity: **critical** = slows the tick loop or causes an error mid-workout. **major** = hurts comprehension, safety visibility, accessibility or consistency, but you can still finish the workout. **minor** = polish.
- Phase 1's visual specifics (colours, radii, sizes of Hevy/Strong/MacroFactor) are from memory and I do not use any of them as a measured fact here. Where I compare, I compare *behaviour* (taps), which Phase 1 supports better.

## 1. The core loop: tap counts

"Loop" = on the gym card, mark a lift done, for the common case (same weight as last time), a +5 lb case, and a weight typed from scratch. Counts are interactions that change state (scrolling is counted separately because it is the hidden cost).

| Task | Current app | Best competitor (Phase 1) | Target design |
|---|---|---|---|
| Tick a non-lift item (warm-up, the 10) | **1 tap**, tick is 46 pt on the right | 1 tap | 1 tap |
| Tick a lift, **same weight as last time** | **1 tap, but the weight is not saved.** The last weight shows only as grey placeholder text, so history never builds unless the user also types. To *log* it: tap the field, type 2-3 digits, Return, tick = **4 interactions** | Hevy / MacroFactor: **1 tap**, previous values pre-filled [P1 #1] | **1 tap** (tick confirms the carried weight) |
| Lift, **+5 lb** | tap field, clear, type, Return, tick = **4-5** | Hevy about 2-3 (custom keyboard since Oct 2026 [S2]) | **2 taps** (`+` then tick) or **2 taps** (hint button "Use 100 lb" then tick) |
| Lift, **exact weight** (e.g. 87.5) | 4-6 plus the keyboard covering the row | about 3 | **3 taps + digits** (tap number, type, Done, then tick) |
| "Felt easy" / "All 3 sets hit 8" | +1 tap (chip) | n/a (not a concept there) | +1 tap, optional |
| Start the 90 s rest between pairs | scroll to the bottom of the card, tap "Rest timer": **1 tap + a scroll of roughly 2 screens on Heavy Monday** (screenshot) | **0 taps**, auto-starts on set completion [S9, S18] | **0 extra taps**: ticking the second lift of a pair starts it |
| Pause / skip the timer | 1 tap, buttons 50 pt, inside a panel that covers about a third of the screen (screenshot) | 10-15 s nudges, in the Live Activity [S9, S18] | 1 tap, in a compact dock (no layout cover) |
| Complete a full gym day (5 lifts, warm-up, finisher, cool-down: 8 items) | 8 ticks + 5 weights (about 4 each) + 1-3 rests + scrolling = **about 30-35 interactions** | about 15-20 | **8 ticks + 0-5 stepper taps = 8-13** |

**Conclusion:** ticking itself is as fast as any competitor. The loop is slow only on lifts: the weight box (a text field and keyboard) and the manual, distant rest button. Both are fixable without touching the data model (Section 3, findings I1, I2).

## 2. Findings by screen

Format: **what works / what doesn't, why (principle), severity**. "HIG" cites the guideline by topic; I cite by topic because I cannot link to the live pages from here.

### 2.1 iPhone: Today, session in progress

| # | Finding | Principle / reference | Severity |
|---|---|---|---|
| T1 | **Works:** the whole plan on one scroll, one tick per item, ring per session, "Tick all" on the 10. The structure matches the need for a fixed order. | Predictable structure | n/a |
| T2 | **The first tick is far below the fold.** On Heavy Monday the sequence before "Warm-up" is: status bar, 160 pt of spruce band (kicker, 2-line title at 48 pt, headline, progress bar), then the card title, a 3-line subtitle, an **8-line paragraph**, "Why this session", "SWAP:" and a 2-row chip wrap. In `final-iphone-gym-dark.png` the first item header sits at about 60% of screen height. | HIG: *prioritise content, minimise chrome*; Phase 1 implication #9 (session = headline). A tick-first app should show a tick above the fold. | **critical** |
| T3 | **Lift weight is a system text field + decimal keypad** (`LiftRow`, `.textFieldStyle(.roundedBorder)`, 90 pt wide). The rounded-border field is about 34 pt high (below 44), the keypad hides the rows, and entering is 4+ interactions. The "last weight" is a placeholder only. | HIG touch targets (44 pt); P1 #1, #10; A#10 (hands moving between fields). | **critical** |
| T4 | **Ticking a lift does not record "same as last time".** `currentWeightText` stays empty, so `lastLifts` finds no history and the "+5 lb" hint can never appear unless the user types every week. The progression feature depends on the slowest interaction. | Data integrity: a tap should produce the data the product relies on. | **critical** |
| T5 | **The rest timer is a button at the bottom of the card, manual.** Nothing links the tick of A2 to the 90 s rest. | P1 #2, #3; implication #4. | **critical** |
| T6 | **Timer panel covers about a third of the screen.** `TimerBar` is a 26 pt-radius gradient panel, about 290 pt tall including three 50 pt buttons (screenshot). While resting you need to see the *next* lift; the panel covers it. The gradient changes between rest (spruce) and hard (red), which is colour plus the word in the label, so it passes "not colour alone", but the panel is the whole screen's loudest object during a rest. | Use the least intrusive element for a status (HIG: Live Activities, ongoing tasks); focus management. | major |
| T7 | **Typographic tells:** tracked ALL-CAPS kicker ("WEEK 1 OF 12 · BLOCK 1: REBUILD"), "SWAP:", "PHOTO" / "ILLUSTRATION" tags, "REST"; meta strings joined with middle dots ("Press, pull and squat 3 × 6–8 · deadlift 2 × 5 · Block 1: Rebuild · about 42 min · 3/8 done"). The meta string repeats the 3/8 that the ring beside it already shows, and it is 3 lines at 15 pt. Every label shouts at equal volume, so nothing does. | Legibility; hierarchy by size/weight, not case; `frontend-design` guidance on tracked-caps and dot-joined meta as template tells. | major |
| T8 | **Progress is shown three times** on the same screen: 71% bar, "12 of 17 morning items done", ring "9/9", "3/8 done" in subtitle. | One fact, one place. | minor |
| T9 | **Accent colour has no single meaning.** Trail red marks: the dose ("6 min"), bold hint words, links/demo pills, the "Start" timer button, "Tick all", the "hot" border (Thursday, prompts), progress ring, the selected tab. A user cannot learn "red = do this". | Colour consistency (HIG: colour *means* something); one primary action per screen. | major |
| T10 | **Exercise GIFs: five animations loop at once** in the gym warm-up (screenshot), on a cream mat (`#f6f2eb`) that glares in dark mode, with a tracked-caps tag overlapping the picture (the "ILLUSTRATION" tag covers the figure's feet). Reduce Motion is honoured in `GIFView` (good). The thumbnails are a 3-column grid that pushes the warm-up's text down by about 260 pt. | Motion should be user-triggered or purposeful; distraction; HIG *Reduce Motion* (works); contrast. | major |
| T11 | **Done state:** the name is struck through *and* the tick turns green with a check. Shape + fill + strike = not colour alone (good). But strikethrough lowers the legibility of what you just did, which you may want to re-read mid-set. README says done rows keep full text contrast: so only the strike is the cost. | Non-colour cues: pass. Readability: minor cost. | minor |
| T12 | **Tick:** 46 pt visible, same hit area, right edge. Good size, good consistent position. Empty ring `#8fa399` on white is **2.67:1** and `#4d6259` on `#141d1a` is **2.63:1**, below the 3:1 WCAG 1.4.11 asks of a UI component's boundary. White check on the green fill `#2e9a5f` is 3.56:1 (acceptable for a graphic, not for text). Spring + light haptic: good. | WCAG 1.4.11; HIG touch target. | major (contrast), the rest works |
| T13 | **Swap chips** (4 pills) are always shown on every swappable card. They are rare actions occupying prime space; 10 pt vertical padding gives about 36 pt high pills (below 44). | Progressive disclosure; touch target. | major |
| T14 | **Safety visible:** back check and shin check are inline at the bottom of the session, "Stop sign, not an alarm" copy lives in Back care. Good: the rules are not hidden. But the check sits *after* the last item, so a user who stops early never sees it. | The safety rules stay visible (brief). | minor (suggest moving a one-line status up; see 05 section 1) |
| T15 | **Done / pre-start / missed** prompts are `Note`s with a 4 pt accent bar on a pink-brown tint. `#c93a1a` on that tint is 4.49:1, a hair under 4.5. Demo-link pills: `#c93a1a` on `#fbebe5` is **4.41:1** at 15 pt semibold. | WCAG 1.4.3. | minor (fails by 0.1) |
| T16 | **Dynamic Type:** capped at `accessibility2` and body text is mostly 14-16 pt custom sizes using `relativeTo`. Scales, but base sizes sit below 17 pt (cue 15-16, hints 14). In a gym, at arm's length, in bad light, small text is a legibility problem before it is an accessibility one. | HIG Typography (body 17 pt default); gym context. | major |
| T17 | **Day navigation** (`DayNav`, phone): chevron frames are 24 × 24 pt inside a 40 pt pill; each of the three hit areas is far under 44 pt, and they sit in the corner above the date (screenshot) where a thumb must stretch. | HIG touch target; reachability. | major |
| T18 | **Header band + ridge:** distinctive and the strongest brand element. It also costs 370 pt per screen on every tab (screenshot: Today, Week, 12 weeks, Check-in all open with a ~320 pt band). Brand at the cost of the task. | Chrome vs content; keep the brand, reduce the footprint. | major |
| T19 | **Offline / error states:** `errorText` surfaces as a single "Heads up" alert; the app is local-first (no network), so offline is a non-issue except for YouTube links (they just open Safari) and the Watch. Empty state exists for pre-start. | n/a | minor |

### 2.2 iPhone: rest and interval timer

| # | Finding | Principle | Severity |
|---|---|---|---|
| R1 | **Works:** digits are fixed-size, `monospacedDigit` (Barlow has a `tnum` feature, verified in the font files), minimum-scale-factor for large text, a ring, "what's next" line, keep-awake while running, sounds + haptic map by event, the timer state machine is pure and tested. | Core quality | n/a |
| R2 | Auto-ticks the item when a phase timer finishes (`autoTickKey`): good, a Phase 1 idea (finishing = ticking). | P1 #2 | n/a |
| R3 | **No Lock Screen presence.** `isIdleTimerDisabled` keeps the screen on, but pressing the side button, an incoming call or a pocketed phone loses the visible timer; sounds are system sounds that silent mode mutes (README). With the phone locked, nothing is scheduled to buzz. | P1 #3; A#6 (battery drain from screen-on is the cost of not having a Live Activity). | major |
| R4 | **No nudges:** no ±15 s, only Pause / Skip / Stop. | P1 #4. | minor |
| R5 | **Buttons are 50 pt:** fine. Labelled with symbol + text: good. | HIG | n/a |
| R6 | Phase name is uppercased and tracked at 20 pt in `bandBold`; on the Watch it can be 2 lines of 12 pt caps ("HALF-KNEELING HIP-FLEXOR STRETCH WITH A REACH" in `final-overview.png`). Long names in caps are hard to read. | Legibility; case. | minor |

### 2.3 iPhone: Week, 12 weeks, Check-in, Back care / Why / Videos, Setup

| # | Screen | Finding | Principle | Severity |
|---|---|---|---|---|
| W1 | Week | **Works:** Mon-Sun blocks with done counts, today tinted and underlined (not colour alone). **Doesn't:** meta strings "12/17 · eve 0/1", "The 10 + Gym heavy" in 14 pt rows; each day block is a button but the whole row is not; 300+ pt band repeats. | Scannability; tap target. | minor |
| L1 | 12 weeks | **Works:** the 12-square map with the current week outlined (shape cue), easy weeks striped (pattern cue, so not colour alone), three block greens. **Doesn't:** the three block colours `#5f8178`, `#2f5247`, `#173229` differ only in lightness, and the darkest (`#173229`) vs a dark `#0c1311` background is almost invisible in dark mode. The longest-run bars use one pale sage with the current week red, no axis scale; labels "W1…W12" and values at the far edge (a long scan across empty space). | Colour relies on lightness only; data-ink and proximity (MacroFactor discipline, P1 #6). | major |
| C1 | Check-in | **Works:** 1-5 buttons (44-50 pt circles) per question, big and clear; trend table (numbers per week); benchmarks and Trip-ready ticks. **Doesn't:** **there are no charts at all**: trends are a table of digits (`CheckInView` lines 97-130), so the "watch the trend over 3-4 weeks" instruction in the header has no visual to support it. Ratings are a solid dark spruce fill on selection in light mode: selection is shown by fill *only* (outline is light grey), contrast of unselected outline vs white is about 1.4:1. | P1 #6 (two-layer trend chart); WCAG 1.4.11; "numbers where a picture would do". | major |
| C2 | Check-in | The Sunday prompt on Today appears *after* the day's cards and the note, far from where the user finishes the day. | Timing and placement of a weekly action. | minor |
| B1 | Back care / Why / Videos | **Works:** structured blocks (lead, list, details), the red-flag card is bordered and set apart (safety stays visible). **Doesn't:** these live under More (2 taps); on Today the Back care link is not present outside the back-check box. Long text blocks at 15-16 pt; Videos is a long list with thumbnails in the same cream mats. | Safety visible; reading comfort. | minor |
| S1 | Setup | **Works:** import/export with explicit confirm ("Replace" destructive). **Doesn't:** a pre-start user lands on Today with a "Before Week 1" card instead of a guided first run; Setup is the 4th item in More. For a first launch of an app whose entire value is a start date, that is hidden. | Onboarding for a date-driven plan. | minor |

### 2.4 Apple Watch

| # | Finding | Principle | Severity |
|---|---|---|---|
| A1 | **Works:** it is a real companion: today's list, session list, ticks apply instantly and queue for the phone, `WKRunsIndependentlyOfCompanionApp = YES`, a "N waiting for iPhone" line, timers with the phone's state machine, `WKExtendedRuntimeSession` so the timer survives wrist-down, haptics mapped from timer events. The "Not synced yet" screen explains itself. | Offline-first, honest state | n/a |
| A2 | **Session lists are long.** One list row = tick + label + name (up to 3 lines of condensed 19 pt) + dose + cue (up to 3 lines of 12 pt) (`ItemRowWatch`). Two lifts fill the screen; the cue is the least useful thing at 12 pt on a wrist. | Glanceability: a Watch screen is read in under 2 s (HIG watchOS: *glanceable, focused*). | major |
| A3 | **No "current item" view.** The user has to scroll a list to find the next unticked item mid-set; there is no "next" page with a single big tick. This is the Watch's best use (one tap, one hand). | Phase 1 implication #6; ≤ 2 interactions. | **critical** for Watch use mid-workout |
| A4 | **Rest timer is a list row** ("Rest 1:30") at the bottom of the session list, and not auto-started when A2/B2 is ticked. | P1 #2. | major |
| A5 | **Tick is 38 pt** and the whole row is the button (good for hit area). Timer sheet buttons are 34 pt tall (small; the system minimum for a bordered watch button is about 44 pt tall). | HIG watchOS touch targets. | major |
| A6 | **Haptic map is thin:** the tick plays `.click`; timer events map to `.start / .stop / .notification / .click`. There is no distinction between "ran out of rest" and "interval hard phase begins", no haptic confirmation that the tick reached the phone. | Haptics as the main channel (brief). | major |
| A7 | **Always-On:** no `isLuminanceReduced` handling; ring and digits stay at full colour and brightness, and the 100 pt ring drains the battery in a 40 min session. Timer digits are fixed 36 pt (good). | HIG watchOS Always-On. | major |
| A8 | **Tracked-caps section headers** ("MORNING") and caps phase names. Same tells as the phone. | As T7. | minor |
| A9 | **No complications / Smart Stack.** One tap from the watch face to the timer is the single best thing a lifting watch app does; today there is none. | P1 implication #6; free-account feasibility is discussed in 06. | major |
| A10 | **Crown unused.** Scrolling works by default; nothing assigns the Crown to the timer or the weight. Phase 1 could not confirm competitors use it either. | n/a | minor |

### 2.5 Mac

| # | Finding | Principle | Severity |
|---|---|---|---|
| M1 | **Works:** `NavigationSplitView` with an eight-item sidebar and SF Symbols, spruce unified toolbar, a docked timer panel, plan content capped at 860 pt, data in a real file, daily backups. | HIG macOS: sidebar navigation | n/a |
| M2 | **It is the phone layout in a window.** Wide screens show one column of cards, 860 pt wide, with large empty margins (screenshot at 900 pt shows the 3-GIF vertical stack in a 120 pt column beside the text). No second column for the week/map, no inspector, no table for the 12 weeks. | HIG macOS: use the space; density. | major |
| M3 | **No menu commands** other than the sidebar toggle (`SidebarCommands()`); no keyboard shortcuts for navigating days, ticking, starting the timer. `.keyboardShortcut(.cancelAction)` exists on the GIF sheet only. | HIG macOS: menu bar and keyboard. | major |
| M4 | **No hover or focus states** (all `.buttonStyle(.plain)`, so no focus ring and no hover highlight); a tick under the pointer gives no feedback before the click. With *Full Keyboard Access* off, plain buttons cannot be reached by Tab. | HIG pointing devices; accessibility (keyboard). | major |
| M5 | **Tracked-caps "EARN THE" wordmark** in the sidebar, red "View" at 38 pt ExtraBold. Fine as a logo, but in a sidebar it takes about 70 pt. | As T7. | minor |
| M6 | **Mac role is undefined**: it ticks like the phone. Per Phase 1 and the brief, the Mac should be for planning and review (12 weeks, check-in charts, import/export) and an optional big-screen session view. | Role clarity per platform. | major |

## 3. Cross-cutting findings

| # | Finding | Principle | Severity |
|---|---|---|---|
| X1 | **No design tokens.** `Theme` is a bag of web-CSS colours (`bandKicker`, `bandBold`, `timerHard`, `noteBg`…), fonts are called with raw point sizes in views (`Fonts.body(15)`), spacing and radii are literals (20, 12, 14, 10, 8, 26 radii in one file). One change touches many files; every size decision is local. | Consistency, maintainability. | major |
| X2 | **Colour pairs failing or near failing** (computed): ring of unticked tick 2.67:1 and 2.63:1 (need 3:1); demo pill 4.41:1; note accent 4.49:1; `progressFill` `#ff7a57` on spruce 4.88:1 (fine); accent `#c93a1a` on white 5.12:1 (fine); `mute` text 5.7-7.5:1 (fine). The palette is *mostly* sound; the failures are all non-text outlines and pale tinted pills. | WCAG 1.4.3 / 1.4.11. | major |
| X3 | **Haptics are inconsistent between platforms:** iPhone `UIImpactFeedbackGenerator(.light)` for tick, notification generator for beeps; Watch `.click`. No documented vocabulary; no haptic for day complete. | Haptics as feedback grammar. | minor |
| X4 | **iOS 26 Liquid Glass** (README, `DayNav` comment): the system already puts pale glass behind nav bar buttons and the floating tab bar; the app fights it with opaque pills. The floating tab bar overlaps the last card (hence 72 pt bottom padding). | Use system materials as intended; do not fight them. | minor |
| X5 | **Completion moment is missing.** When the last item is ticked, nothing happens except the ring turning green and the percentage reading 100%. For a tired user, a finish line is the reward and the stop signal (focus drops after 35-40 min). | Phase 1 #9, #10: calm completion, auto-end. | major |
| X6 | **No light/dark choice** beyond system. README says dark is likely default in the gym. | Context. | minor |
| X7 | **UI tests depend on identifiers** (`weight-<lift>`, `easy-<lift>`, `tick-…`). Any redesign of the lift row must keep or migrate these ids. | Engineering note. | n/a |

## 4. What to keep (explicitly)

The spruce/trail-red palette and ridge motif; Barlow Condensed for titles; one tick per item with spring and haptic; the pure, tested core (`SessionTimer`, `WatchToday`, `liftHint`); the copy tone ("Nothing resets.", "Stop 1-2 short, never at failure."); animations honouring Reduce Motion; the Watch's offline queue and extended runtime session; keeping the screen awake while a timer runs.

## Decisions & open questions (the 3 I am least sure about)

1. **T2/T18, how far to shrink the band.** I rate the oversized band and 8-line paragraph as critical because the first tick sits at about 60% of screen height in the screenshot. That is one screenshot of one session on one device size (the demo data). On a Pro Max or in light mode it may be better; on SE-sized screens worse. I'd verify on the real Heavy Monday on the user's phone before accepting the severity.
2. **T4, "tick confirms the weight".** I call it critical because the history that powers "+5 lb" never builds without typing. I am inferring this from `LiftRow`/`liftHint` (the placeholder is `lastWeight`, but only a typed value writes `lw[key].w`). If the user has been typing weights faithfully, the practical severity is "slow", not "broken". Needs confirmation.
3. **A3/A9, Watch role.** I rate the missing "next item" page critical *for Watch-led workouts*. If the user runs the gym session from the phone propped on a rack and only uses the Watch for timers, then A3 is major. I do not know how the phone is actually carried.
