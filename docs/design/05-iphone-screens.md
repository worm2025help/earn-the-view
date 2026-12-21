# Earn the View: Phase 5, iPhone screens

Eight screens. Tokens refer to `04-design-system.md` (`Space.l` = 16, `Radius.card` = 16, `.etv(.body)` = Barlow 17 and so on). Wireframes are low-fi, 40 columns wide, for an iPhone 15 / 16 (393 pt). `[ ]` is a button, `( )` a toggle or radio, `▓` a filled shape, `░` a mat or track.

Conventions used in every spec:
- **Eye order** is what the eye should land on first, second and third in the default state, not reading order.
- **States** always cover: empty / pre-start, normal, long (a lot of content or large type), error, offline. If a state does not apply it says why.
- **VoiceOver** lists the element order and the labels. Every control that is an icon has a label. Custom values use `accessibilityValue`.
- **Dynamic Type** gives what reflows. The app range is `...accessibility3`.

---

## 1. Today, session in progress

### 1.1 Purpose
Show *what is next*, let the user tick it in one tap, and keep the safety checks in the flow. This is 90% of all use.

### 1.2 Eye order
1. **The next unticked row** (name + dose, numeral weight on a lift) and its tick. The header is deliberately shorter than today's so a row is above the fold.
2. **The count** "3 of 8" with the ridge sun position (where am I in the day).
3. **The timer dock** when it is running (status, bottom), otherwise the headline sentence in the band.

### 1.3 Wireframe: Heavy Monday, gym card, rest running

```
┌──────────────────────────────────────┐
│ 9:41                          ▂▄▆ 100%│ status bar (spruce)
│ Week 1 of 12, Block 1: Rebuild  ‹Today›│ subhead / DayStepper (3 × 44 pt)
│ Today, Monday,                        │ largeTitle 40
│ December 21                           │
│ Hard sets, clean reps. Stop 1–2       │ body, bold run = bandBold
│ short, never at failure.              │
│ 3  of 8 done                          │ numeralL + subhead
│  ▲   ▲▲  ☀    ▲▲   ▲                  │ ridge, sun at x = 3/8
├──────────────────────────────────────┤
│▌ ◉ Gym: Heavy Monday          ◯ 3/8  │ stripe + glyph, title1, ring 48
│▌   about 42 min                      │ subhead
│▌ Hard sets, clean reps. Same five…    │ callout, 2 lines
│▌ [Read the rules]                    │
│▌ [⇄ Can't do it today?]              │ Menu (44 pt)
│▌ ──────────────────────────────────  │
│▌  A1 Overhead press          ┌────┐  │ label tag, itemName
│▌  3 × 6–8                    │ ✓  │  │ dose, TICK 44 drawn, 56 hit
│▌  ┌────────┐ Press up, ribs    └────┘  │ 96×72 thumb + callout cue
│▌  │ ▓▓▓ 📷 │ down, squeeze…            │
│▌  └────────┘                           │
│▌  ┌──────────┐                         │
│▌  │ −  95 +  │ (■) All 3 sets hit 8    │ stepper 48 high, toggle
│▌  └──────────┘                         │
│▌  Last time 95 lb, all 3 hit 8.        │ footnote, bold = achievement
│▌  [↑ Use 100 lb]                       │ outline pill, 44 pt
│▌  [Steps, demos, why ⌄]                │
│▌ ──────────────────────────────────  │
│▌  A2 Chest-supported row     ┌────┐  │
│▌  …                                   │
├──────────────────────────────────────┤
│ ◔ 1:12  Rest, next A2 Row    [+15][⏭] │ dock, 72 pt, elevatedSurface
│ ☀ Today   ▭ Week  ▥ 12wk  ☑ Check  ⋯ │ tab bar (system)
└──────────────────────────────────────┘
```

### 1.4 Layout spec (tokens)

- **Band** (`TodayHeader`): spruce, `Space.margin` (16) horizontal, 8 top, 64 bottom (ridge 56 + 8). Day stepper inside the band, top right. Height ≈ 238 pt at default size, versus ≈ 370 pt today. Sun x = 6% + 88% × fraction, on the far ridge; decorative (`accessibilityHidden`), the count is the readout.
- **Session card** (`SessionSection`): `surface`, `Radius.card`, 1 pt `separator`, 3 pt left stripe in the `SessionKind` colour, padding 16, gap 12. Header: kind glyph 22, `title1` title, `subhead` minutes, progress ring 48 (circle = progress), "Tick all" (The 10 only) under the ring.
- **Explanatory paragraph:** collapsed to 2 lines (`callout`, `textSecondary`) with "Read the rules" (44 pt target). The full text is the same string as today, nothing is deleted.
- **Swaps:** one `Menu` button, "Can't do it today?" (changes to "Swapped: Bad weather" with an accent outline when active). Choosing an option is 2 taps, but it is a rare action; the chips today take permanent space.
- **Rows** are not cards: they sit on the session card, separated by 1 pt `separator` hairlines, 14 pt above and below.

### 1.5 The exercise row (all items)

Anatomy, top to bottom:

| Zone | Content | Style | Notes |
|---|---|---|---|
| Header, left | Optional label tag (`A1`), name, dose below | tag: `title3` on `separator` fill, `Radius.tag`; name `itemName`; dose `dose` (tabular), both `textPrimary` | Name never truncates (wraps). Linked names (yoga) get an `arrow.up.right` glyph |
| Header, right | **Tick**: rounded square 44 drawn / 56 hit, right edge, same x on every row | empty: 2.5 pt `tickRing` outline; done: `success` fill, `onSuccess` check | 4 pt overhang into the card padding so the visible edge aligns with the padding |
| Media + cue | Thumb 96 × 72 (still) beside the cue | cue `callout`, `textSecondary`, 3 lines | Tap thumb = animated sheet. Items with no animation just show the cue |
| Lift controls (lifts only) | Stepper, "Felt easy" toggle, hint, "Use N lb" | see 1.6 | Always visible |
| Timer (holds, intervals) | Capsule button | holds: outline accent "Timer 0:45"; intervals: filled accent "Start intervals" | Only one accent-filled button per card on screen |
| Details | "Steps, demos, why" disclosure | `subhead`, 44 pt | Expands: all demos in a grid, numbered steps, YouTube links, why |

**Done state:** tick filled + check; the row keeps full contrast; no strikethrough (the filled square and the VoiceOver value carry it); the row's weight controls stay editable (editing a done lift is allowed and never touches a running timer). Ticking again un-ticks (one tap, Phase 1 #5).

**Why the tick is on the right:** a right-handed thumb rests on the right edge of the screen; the tick is the most frequent target, so it keeps one x. (Setup offers "Tick on the left" for left-handers: see open questions; not specified further.)

### 1.6 The lift row, in detail

```
 A1  Overhead press                 [ ✓ ]
 3 × 6–8
 [thumb]  Press up, ribs down…
 ┌───────────┐  (■) All 3 sets hit 8
 │ −   95  + │
 │      lb   │
 └───────────┘
 Last time 95 lb, all 3 hit 8. Add 5 lb → 100 lb.
 [ ↑ Use 100 lb ]
```

**Weight entry, defended.** Candidates:

| Option | Taps for "same" | Taps for +5 | Taps for 87.5 | Covers the keyboard | Verdict |
|---|---|---|---|---|---|
| Decimal keypad in the row (today) | 4 (type) / 1 but not saved | 4-5 | 4-6 | yes | **No** (audit T3, T4) |
| Picker wheel | 1 + scroll | 2-4 | 3-5 | half the screen | **No**: slow, jitters, one hand |
| **Stepper (− value +) with tap-to-type** | **0 extra** (tick confirms) | **1** | 3 (tap value, type, Done) | only for the rare typed entry | **Yes** |
| Custom numeric pad (Hevy-style) | 1 | 2-3 | 3-4 | partial | Later, if typing becomes common |

The plan's progression is **5 lb (2.5 kg) at a time**, stated in the app's own copy, so the common change is exactly one stepper tap, and the "Use 100 lb" button is the same change presented as a suggestion (it appears only when the core's progression sentence is shown). The stepper acts immediately (no debounce, no race with the tick). Tap the number for the exact-weight sheet.

**Tick semantics (data):** ticking a lift whose weight box is empty first writes last session's weight (`UserAction.setLiftWeight`) and then the tick. That makes the history that the "+5 lb" hint reads. It uses existing core actions only.

**Felt easy:** a checkbox with its label from the core (`hint.chipLabel`: "Felt easy" or "All 3 sets hit 8" on heavy press, pull and squat). It is a toggle (not a chip) because it reads as a statement about the session, not a filter; `checkmark.square.fill` in `achievement` when on.

**The hint** is the core's sentence, `footnote`, bold phrases in `achievement` colour (not accent). One button turns the suggestion into the weight.

**Taps:** same weight = **1** (tick). +5 lb = **2** (`+`, tick), or (Use, tick). Exact = 3 + digits. Felt easy = +1, optional. Rest = 0.

### 1.7 Auto rest and the dock

Ticking the second lift of a pair (`label` ending in 2: A2, B2) starts the 90 s rest, unless the "Start rest automatically" setting is off. Un-ticking never starts it. The dock appears (see Screen 2). There is no rest after C (the carry) or the finisher.

### 1.8 States

| State | Behaviour |
|---|---|
| **Pre-start** (before Week 1) | Band says "Week 1 starts Monday, December 28, 7 days away" (core line). One card, "Before Week 1": six prep ticks, then three buttons ("Week 0 check-in", "Change start date", "Start today", the last the only accent-filled one). The 10 is shown as today's session if the user has started it |
| **Normal** | as the wireframe |
| **Long** | Warm-up with 5 demos: first thumb + "+4", all in the details grid; The 10's 9 items collapse each cue to 3 lines; Thursday's intervals in 3 timers |
| **Done (day complete)** | the last tick turns the band's headline into the summary (Screen 3) |
| **Not today** | An `etv.warning` note at the top, "You're looking at Tuesday, December 22, not today." with the "Back to today" button |
| **Easy week** | A `groupedBackground` note above the session: "Easy week: planned, lighter and complete. Not skipped." |
| **Prompts** | Shin check (yesterday you ran): warning note with the three lights, in the flow *above* the gym card; missed yesterday: "Nothing resets." (existing copy), as a quiet note, never red; retest week and cycle complete as notes |
| **Swap active** | Card shows the swap's own block (existing `swapBlock`) or a note and the rows |
| **Error** | Storage or import failure remains an alert ("Heads up") with the core's message; no inline error exists elsewhere on Today |
| **Offline** | There is no network dependency. YouTube demo links open in Safari and fail there. Show nothing extra |

### 1.9 Back and shin checks (safety in the flow)

- A one-line **status chip** appears in the header of the gym and run cards: `✓ Back: green` / `△ Back: not checked` / `✕ Back: red, stop`, glyph + word + colour, tap scrolls to the check. It is the only thing the safety rule adds to the top of the card, so a user who stops early still sees it.
- The check itself stays at the bottom, restyled with the traffic-light buttons: 56 pt wide buttons, each `glyph + word + range` ("Green 0–2/10"). Selecting a light shows the core's existing text for it; do not paraphrase safety copy.

### 1.10 Interactions and gestures

| Gesture | Result |
|---|---|
| Tap tick | toggle + haptic |
| Tap stepper / `Use` | weight changes + selection haptic |
| Tap the weight number | sheet to type |
| Tap thumbnail | animated demo sheet |
| Long-press a tick | nothing (no hidden actions); VoiceOver custom actions mirror visible buttons |
| Swipe horizontally on the date title | previous / next day (matches the existing chevrons); never on rows |
| Pull to refresh | not used (no remote data) |
| Shake | none |

### 1.11 Accessibility

- **Order per row:** name + dose + state (the tick: "A1, Overhead press, 3 by 6 to 8, not done. Double tap to mark done"), then weight ("Weight, 95 pounds, adjustable": swipe up/down to step by 5), then "All 3 sets hit 8, off, toggle button", then hint text, then "Use 100 pounds" button, then demo, then "Steps, demos, why, collapsed". The thumb, label tag and − / + visuals are hidden from VoiceOver (their function is exposed by the adjustable weight).
- **Session card:** `accessibilityElement(children: .contain)` with a label "Gym: Heavy Monday, 3 of 8 done".
- **Header:** the day stepper has labels ("Previous day", "Today", "Next day"); the progress is read as "3 of 8 items done".
- **Switch Control / Full Keyboard Access:** every custom control is a real `Button`, so it is focusable.
- **Dynamic Type:** Section 3.4 of 04. At accessibility sizes a row is about 1.5 screens tall; that is acceptable because ticking never requires scrolling past the tick (the tick is in the header).
- **Reduce Motion:** tick, expand, sun and ring become instant.
- **Differentiate without colour:** done = fill + check; toggle = checked box; traffic lights = glyph + word + range; session type = glyph + title.

### 1.12 SwiftUI structure

```
TodayView                                (ScrollViewReader + ScrollView)
├─ TodayHeader(screen:)                  band, DayStepper, RidgeProgress
├─ Column
│  ├─ prompts(screen)                    Note / Card(hot) (shin, missed, retest, cycle)
│  ├─ ForEach(plan.morning) SessionSection
│  │   ├─ header (glyph, title1, ring, Tick all)
│  │   ├─ rules (RichText, 2 lines + toggle)
│  │   ├─ hikePicker / swapMenu
│  │   ├─ ForEach(items) ItemRow
│  │   │   ├─ name/dose + TickControl
│  │   │   ├─ RowThumb + RichText(cue)
│  │   │   ├─ LiftControls (stepper, easy, hint, Use)
│  │   │   ├─ timerButton
│  │   │   └─ details (expanded)
│  │   ├─ rest button (manual)
│  │   └─ BackBox / ShinBox
│  ├─ PreStartCard (if isPreStart)
│  ├─ evening sessions
│  ├─ Sunday card
│  └─ NoteCard
└─ .safeAreaInset(.bottom) TimerDock
```
Code: `09-backlog.md` (Iteration 1).

---

## 2. The rest and interval timer, Live Activity, Dynamic Island, Lock Screen, Watch hand-off

### 2.1 Purpose
Run a 90 s rest, a hold, a run/walk or Thursday's intervals, so that the user never needs to look at the phone until it buzzes.

### 2.2 Eye order
1. **Countdown digits** (40 pt tabular in the dock, 96 pt full screen).
2. **What is next** ("Next: A2 Chest-supported row", "Walk 2 min").
3. **Controls** (Pause / +15 s / Skip). Stop lives behind a long-press menu and the expanded view, not the dock (a stop tap while sweaty is the costly error).

### 2.3 Wireframes

Dock (collapsed, over any tab; 72 pt plus safe area; `elevatedSurface`, top corners `Radius.dock`):
```
┌──────────────────────────────────────┐
│ ◔  1:12  Rest        [⏸ 56][+15][⏭]  │  ring 48, digits 40, phase label
│    Next: A2 Chest-supported row       │  callout, 1 line
└──────────────────────────────────────┘
```
Pause is 56 pt, +15 s and Skip are 44 pt, 8 pt apart. Tapping anywhere else on the dock expands it.

Expanded (sheet, `.presentationDetents([.height(320), .large])`):
```
┌──────────────────────────────────────┐
│ ▔▔▔                                  │ grabber
│ Rest between pairs                   │ title2
│                                      │
│        ╭──────────╮                  │
│        │   1:12   │   96 pt, ring    │
│        ╰──────────╯   ring = 220 pt  │
│  Next: A2 Chest-supported row        │
│                                      │
│  [ −15 ] [ ⏸ Pause ] [ +15 ] [ Skip ]│ 56 pt
│  [ Stop timer ]                      │ destructive text button, 44
└──────────────────────────────────────┘
```

Interval timer (Thursday): same dock with a segment strip under the digits: `▓▓░░ ▓▓░░ ▓░░░` (one segment per phase, filled = done; width ∝ duration), phase label "Hard 3 of 6" (glyph `bolt.fill` + word), accent ring for hard phases and `success` for easy phases (glyph differs too: `bolt.fill` vs `figure.walk`).

### 2.4 Layout spec
- Dock: `elevatedSurface`, top corner radius `Radius.dock` 24, 1 pt top hairline in `separator`, height 72 plus the bottom safe area, sits **above the tab bar** via `safeAreaInset(edge: .bottom)` (already how the app does it), so content scrolls under and never behind. Everything above it stays interactive: this is the key change from today's 290 pt panel.
- The digits are **fixed size** tabular (40 pt, `ETVFixedNumeral`), reserved for `88:88` width.
- Ring: 48 pt dock, 220 pt expanded; 6 pt stroke, `accent` for running; paused = `textTertiary`; finished = `success` with a check glyph.
- Hard phase: label "Hard" + `bolt.fill`, accent ring; easy: "Easy" + `figure.walk`, success ring. Rest: `timer` glyph, accent ring.
- Auto-collapse: 3 s after finishing the dock shows "Rest done. Go." for 3 s (`success` text + check), then slides away. A finished interval timer shows "Intervals done" with the auto-ticked item.

### 2.5 States

| State | Behaviour |
|---|---|
| No timer | dock absent |
| Running | as above |
| Paused | digits `textSecondary`, button becomes Resume, ring grey |
| Finishing (3-2-1) | haptic ticks; digits unchanged (no flashing) |
| Finished | success state 3 s then collapses; haptic success |
| App backgrounded / phone locked | timer keeps counting (it is clock-based, `SessionTimer` with an injected clock); a **local notification** is scheduled for each phase end (and the end) as the guaranteed buzz; Live Activity shows the countdown (2.6) |
| Phone call / other audio | sounds duck; haptics and notification unaffected |
| Error | if notifications are denied, a one-time inline note in Setup: "Allow notifications so the rest buzzes when your phone is locked" |
| Offline | n/a |

### 2.6 Live Activity, Dynamic Island, Lock Screen (gated by OS)

**Requires:** a widget extension target with `ActivityKit` (iOS **16.1**), `NSSupportsLiveActivities = YES`. No push needed: the activity is started and updated by the running app. *Free Apple ID feasibility is uncertain:* widget extensions can be signed with a Personal Team, and local Live Activities need no special entitlement as far as I know, but I could not verify this from here; test on the device first. **Interactive buttons need iOS 17** (App Intents, `Button(intent:)`).

| OS | What the user gets |
|---|---|
| iOS 16.0 | Nothing from ActivityKit. Local notifications (below) still buzz at the end |
| **iOS 16.1-16.x** | Lock Screen Live Activity and Dynamic Island, **display only**; tapping opens the app (deep link `earnTheView://timer`) |
| **iOS 17+** | Same, plus **buttons**: Pause/Resume, +15 s, Skip, and "Tick A2" |
| iOS 18 | same as 17; may show on a paired Watch's Smart Stack (watchOS 11; uncertain) |
| iOS 26 | System styling changes the Lock Screen glass; no code change needed; test contrast |

**Recommended approach:** keep the deployment target at **iOS 16.0**, add the Live Activity target in Iteration 2 with a `#available(iOS 16.1, *)` check at the start call, and add buttons behind `if #available(iOS 17, *)` in the widget view. Do **not** raise the minimum for this alone (see 09, "OS decision").

**Lock Screen layout** (the activity is 160 pt tall max):
```
┌──────────────────────────────────────┐
│ ◔  Rest                        1:12  │ phase glyph, label, Text(timerInterval:) 40 pt
│ Next: A2 Chest-supported row         │ callout, 1 line
│ [ −15 ]  [ ⏸ ]  [ +15 ]  [ ⏭ ]       │ iOS 17 only
└──────────────────────────────────────┘
```
- Digits are `Text(timerInterval: start...end, countsDown: true)`, rendered by the system, tabular (`.monospacedDigit()`), width reserved with a hidden `"88:88"` so it never jitters, with no per-second updates from the app. The progress ring is `ProgressView(timerInterval:)`.
- Colours: `elevatedSurface` background (dark) / `surface` (light) via `activityBackgroundTint`; text `textPrimary`; ring `accent`.

**Dynamic Island:**
- **Compact leading:** phase glyph (`timer` / `bolt.fill` / `figure.walk`), 16 pt, accent.
- **Compact trailing:** `Text(timerInterval:)`, 15 pt tabular, width fixed 44 pt.
- **Minimal:** the ring only.
- **Expanded:** leading phase glyph + label; trailing digits (28 pt); center "Next: A2 Chest-supported row"; bottom (iOS 17) the four buttons, ≥ 44 pt.

**Limit you must know (uncertain, verify on device):** an app that is suspended cannot update the activity. A *single-phase* timer (rest, hold) works completely because the system counts down the interval. A *multi-phase* run/walk or Thursday's intervals can show the **whole workout's remaining time** with a static label ("Intervals, 6 of 8 left") but the **phase name and colour will go stale** after the first phase boundary unless the app is allowed to run (screen on, or an audio background mode). Mitigation: the activity for multi-phase timers displays *total remaining* only, and each boundary is signalled by a scheduled local notification (sound + haptic, and mirrored to the Watch).

**Local notifications** (all OS versions, free account OK, needs the user's permission): one per phase end and one for the end, `UNTimeIntervalNotificationTrigger`, default (`.active`) interruption level; I am not relying on `.timeSensitive` because I could not confirm it works without a paid entitlement. iOS mirrors notifications to a paired Watch when the iPhone is locked, so the wrist gets a tap with no Watch code.

### 2.7 Hand-off to the Watch
Two cases, simplest first:
1. **Phone started it, wrist wants to feel it.** Free, automatic: the local notification above mirrors to the Watch while the iPhone is locked and the Watch is on the wrist.
2. **Watch started it** (a tap on the wrist, Screen 06): the Watch is the owner. It sends `{label, phases, startedAt}` via `WCSession.updateApplicationContext` to the phone; if the phone app is in the foreground it shows the dock as a **mirror** (digits computed from `startedAt`, controls disabled except Stop, which sends a message back). Only one device owns the timer; the other displays "On your Watch" or "On your iPhone". No two-way phase sync.

The Watch app also schedules its own end-of-timer local notification so a wrist-down timer still taps.

### 2.8 Accessibility
Dock labelled "Rest timer, 1 minute 12 seconds left, next: A2 Chest-supported row". Digits do not announce every second; VoiceOver announces at 30, 10 and 0 s ("Rest finished. Go.") via `UIAccessibility.post(.announcement)`. Buttons: "Pause rest", "Add 15 seconds", "Skip rest". The expanded sheet is a standard sheet. Dynamic Type: digits fixed; labels wrap; at AX sizes the dock gains a second row.

### 2.9 SwiftUI structure
```
TimerDock(bar: TimerBarModel)            replaces TimerBar on iPhone
├─ ring + digits (ETVFixedNumeral)
├─ phase label + next line
├─ [Pause 56] [+15 44] [Skip 44]
└─ .onTapGesture → TimerSheet (detents)
TimerSheet
├─ big ring + digits
├─ PhaseStrip (intervals)
└─ controls row, Stop (confirm only if > 1 min left)
```
`+15 s` needs `SessionTimer` support for adding seconds to the current phase: small core addition (`addSeconds(_:)`); listed in 09 under core changes.

---

## 3. Day-complete summary

### 3.1 Decision
**In the design**, because everything in it is derivable from data the core already has (tick state, lift weights and hints, next day's plan). **Not** in the design: session duration, time of day finished, or any "total volume lifted". Those are in the new-feature list at the end of this document.

### 3.2 Purpose and eye order
Close the day, stop the session (focus is limited), say what changed for next time. 1. "Done." 2. What the weights were and the one progression note. 3. What tomorrow is.

### 3.3 Wireframe (replaces the headline and count in the band; a card sits first in the list)
```
┌──────────────────────────────────────┐
│ Today, Monday, December 21           │ band
│ Done. 8 of 8.                        │ title (largeTitle), sun on the right peak
├──────────────────────────────────────┤
│ ✓ Gym: Heavy Monday                  │ success glyph + title1
│                                      │
│  Press           100 lb  ↑ +5        │ numeralM + caption, achievement arrow
│  Pull             90 lb              │
│  Squat           135 lb  ↑ +5 next   │
│  Deadlift        185 lb              │
│  Carry           60 lb               │
│                                      │
│ All three sets hit 8 on press and    │ body
│ squat. Add 5 lb next Monday.         │ (the core's sentence)
│                                      │
│ Tomorrow: The 10 and run/walk.       │ callout
│ Tonight: vest walk, 20 lb.  [Open]   │ evening still to do
│                                      │
│ Stop here. Eat. Sleep.               │ blunt, one line
└──────────────────────────────────────┘
```
(Copy follows the app's tone; the last line is a placeholder for the user's tone: keep it short and non-moralising.)

### 3.4 Layout, states, interactions
- Appears when all morning items are ticked, as the first card in the list (above the session card) and replaces the band's headline. `Haptics.dayComplete()` once, `success` colour accent only on the check glyph and the sun reaching the right edge. No confetti, no sharing, no streak banner (Phase 1 #7: weekly progress goes to Week).
- Un-ticking an item removes it; no confirmation.
- **States:** *evening still open* (shows "Tonight: …" with a link); *no lifts today* (The 10 + run: summary is "Done. 12 of 12." plus tomorrow, no weights); *easy week* ("Easy week, completed"); *swap used* ("Gym swapped for low energy"); *viewing another day* (a past-day summary reads "Monday, December 14: 8 of 8").
- **Error / offline:** none.
- **Accessibility:** the card is a single heading + list; announces "Day complete" once through `UIAccessibility.post(.announcement)`.

### 3.5 SwiftUI structure
`DaySummaryCard(day:)` reading `engine.todayScreen`, `engine.liftHint(_, on:)` for each `item.lift`, `engine.summary(for: day.adding(days: 1))`, `engine.dayProgress(day, evening: true)`.

---

## 4. Week

### 4.1 Purpose and eye order
See the seven days at a glance, jump to one, and mark an easy week. 1. **Today's row** (marked and expanded). 2. The **done counts** per day. 3. The easy-week control and the notes.

### 4.2 Wireframe
```
┌──────────────────────────────────────┐
│ Week 1 of 12, Block 1: Rebuild  ‹Today›│ band, short (≈ 150 pt)
│ This week                             │ largeTitle
├──────────────────────────────────────┤
│ ▌ Mon 21  ◉ The 10 ◉ Gym heavy   ◔ 12/17│ today: bold, "Today" tag, count
│ │         ☾ Vest walk 20 lb   0/1      │
│ ──────────────────────────────────── │
│   Tue 22  ◉ The 10 ◉ Run/walk     0/12│
│           ☾ Yoga                      │
│ ──────────────────────────────────── │
│   Thu 24  ◉ The 10 ⚡ Intervals   0/12│
│   …                                   │
├──────────────────────────────────────┤
│ Hike day      Sat 26   (Sat)(Sun)     │
│ [ Make this an easy week ]            │
│ Block notes (2 cards)                 │
└──────────────────────────────────────┘
```

### 4.3 Layout spec
- **Day row** (a whole-row button, ≥ 64 pt): left date (`title3`: "Mon 21"), middle the session kinds as glyph + short name (`subhead`) with the kind colour on the glyph only, right a count "12 / 17" (`numeralM` for the number, `caption` "done"; tabular so the column aligns). Today: bold date, a "Today" `caption` tag on `separator` fill (not a colour), and an `accent` 3 pt leading bar (today = the live thing). Past days with all ticked: `checkmark.circle.fill` instead of the count. Missed past day (0 done): count in `textSecondary`, no red (tone: "Nothing resets").
- Meta strings are gone: "12/17 · eve 0/1" becomes two lines ("12 of 17" and "Evening 0 of 1").
- Band shrinks on Week: title and week line only, no ridge sun; the ridge stays.
- **Easy week:** one bordered button; when on, a note and a "Make this a normal week" button.

### 4.4 States
Pre-start: the table shows the week of the start date, days greyed, header "Week 1 starts Monday, December 28". Normal, long (a Saturday with hike picker), easy week (note), error: none, offline: none.

### 4.5 Interactions
Tap a row → `model.show(day:)` and switch to Today. Swipe horizontally on the list: previous / next week. Day stepper in the band moves a week.

### 4.6 Accessibility
Each row reads "Monday 21 December, today. The 10 and Gym heavy. Evening, vest walk 20 pounds. 12 of 17 done." as one element with the button trait; order is Monday to Sunday. Count is not announced separately. Dynamic Type: sessions wrap onto 2 lines; the count moves below the title at AX sizes.

### 4.7 SwiftUI structure
`WeekView → WeekHeader, List/VStack of DayRow(row: WeekRow), HikePicker, EasyWeekButton, WeekCards`. Uses `engine.weekScreen(containing:)` unchanged.

---

## 5. 12 weeks

### 5.1 Purpose and eye order
Where am I in the plan; what is each block about; what comes next on running. 1. **"You're in week 1"** and the 12-week map. 2. The block it belongs to. 3. The run progression chart.

### 5.2 Wireframe
```
┌──────────────────────────────────────┐
│ Your 12 weeks                         │ band
│ You're in week 1. Three blocks of four.│
├──────────────────────────────────────┤
│ Block 1  Rebuild                      │ title3
│ [1▌] [2] [3] [4▨]                     │ squares 56 × 56, ▨ = easy week (hatch + "easy" label)
│ Block 2  …                            │
│ [5] [6] [7] [8▨]                      │
│ Block 3  …                            │
│ [9] [10] [11] [12▨]                   │
│ ▌ = this week   ▨ = easy week         │ legend, glyph + text
├──────────────────────────────────────┤
│ Longest run, week by week             │ title2
│  W1 ▓▓ 3 min                          │ horizontal bars, labelled directly
│  W2 ▓▓ 3 min                          │
│  W3 ▓▓▓ 4 min   …                     │
└──────────────────────────────────────┘
```

### 5.3 Layout spec
- Blocks as three rows of four squares (rather than one row of twelve at 36 pt): each square is 56 × 56 (≥ 44), number in `numeralM`; **current week** has a 3 pt accent outline and the word "now" in `caption` below; **easy weeks** are hatched and labelled "easy" in `caption` (pattern + word, not colour); **done weeks** show a check glyph if 80%+ of items are ticked (derivable from `engine.dayProgress` over the week).
- Block colour: **no longer lightness-only greens**. Blocks are named; the square fill is `surface` with the block name in the row heading; the block row has a 3 pt left bar in a sage ramp (three steps, each ≥ 3:1 against both backgrounds) only as a hint; the heading carries the real information.
- **Run chart:** Swift Charts `BarMark` horizontal, one bar per week, bar `chartTrend`, the *current* week bar in `accent`, value directly labelled at the end of the bar (`numeralM` + "min"), no axis, no gridlines. Easy weeks hatched. This replaces labels at the far edge and the long scan.
- Block descriptions (existing copy) under each block row in `callout`.

### 5.4 States
Pre-start: no "now" marker; header "Starts Monday, December 28". Normal. Long: week 13+ ("Twelve weeks, done." card, the plan holds Week 13 targets). Error / offline: none. Large type: squares stay 56 pt (2 per row at AX3 via `LazyVGrid(.adaptive)`).

### 5.5 Interactions and accessibility
Tap a week → Week screen for that week (`model.show(day:)` Monday of that week). VoiceOver: "Week 1, current, block 1, Rebuild" / "Week 4, easy week, block 1" / "Week 5, not started"; bars read "Week 6, longest run 6 minutes". Charts get `accessibilityChartDescriptor` (iOS 15+ on Charts: `AXChartDescriptorRepresentable`) so the series can be explored by audio graph.

### 5.6 SwiftUI structure
`PlanView → Band(short), BlockSection×3 (WeekCell grid + description), RunChart (Charts.Chart), cards`. Swift Charts needs **iOS 16 / macOS 13 / watchOS 9**: no OS change.

---

## 6. Check-in, with the trend charts

### 6.1 Purpose
Two minutes on Sunday: rate six things 1-5, read what the app changes next week, see whether anything is *trending*, tick benchmarks and the Trip-ready markers. Phase 1's lesson: raw data visible but quiet, the interpretation as the hero [S15].

### 6.2 Eye order
1. **This week's ratings** (the action). 2. **The app's suggested changes** (the result). 3. **Trends** (context).

### 6.3 Wireframe
```
┌──────────────────────────────────────┐
│ Sunday check-in                       │ band, short
├──────────────────────────────────────┤
│ This week                             │ title2
│ Energy                                │ itemName
│ ( 1 )( 2 )( 3 )(■4■)( 5 )             │ 48 pt, selected = filled + numeral
│ poor                          great   │ caption under ends only
│ Sleep      ( 1 )( 2 )(■3■)( 4 )( 5 )  │
│ …                                     │
├──────────────────────────────────────┤
│ What changes next week                │ title2
│ △ Sleep is low for 2 weeks. …         │ the core's suggestions, glyph + text
├──────────────────────────────────────┤
│ Trends                                │ title2
│ ┌──────────────────────────────────┐ │
│ │ Back comfort            4  ↗ +0.7│ │ name, latest value, delta in words+glyph
│ │ 5┤        ·   ·─────●             │ │ raw dots, trend line, last point labelled
│ │ 3┤ ·  ·─────·                     │ │
│ │ 1┤                                │ │
│ │   W1      W4       W8      W12    │ │
│ └──────────────────────────────────┘ │
│ (one card per rating, small multiples)│
│ Working weight                        │
│ Press   95 ▁▁▂▂▃▃ 100 lb  (step line) │
├──────────────────────────────────────┤
│ Benchmarks      W0   W4   W8   W12    │ rows with ↑ glyph + word where improved
│ Trip-ready markers     3 of 8       │ tick list (Week 12)
└──────────────────────────────────────┘
```

### 6.4 Chart discipline (the MacroFactor lesson, applied)
Rules for every chart in the app:
1. **Two layers.** Raw values as small dots in `textTertiary` (5 pt); the interpretation as a 2.5 pt `chartTrend` line. Only the trend line has weight.
2. **Trend definition:** for ratings, a **3-week trailing mean** of the points that exist (Swift Charts `LineMark` over a computed series; the mean ignores missing weeks, it does not invent them). For working weight, the **step line** itself (a lift's weight is a decision, not a measurement, so no smoothing) with one dot per session logged.
3. **Gaps are gaps.** A missed week has no dot, and the trend line **breaks** at gaps longer than one week (separate `series` values per contiguous run), never interpolated across them.
4. **Nothing else:** no gridlines except 3 faint horizontal rules at 1, 3 and 5 (`separator`); no axis lines; no legend (direct labels); no area fills; no gradients; no 3D; x labels only at W1, W4, W8, W12; y labels 1, 3, 5. Retest weeks (8 and 12) are marked with a dashed vertical `RuleMark` and the word "retest" at the top in `caption`.
5. **Direct labelling:** the latest value (`numeralM`) and a change phrase in words + glyph ("up 0.7 over 3 weeks", `arrow.up.right`), not colour. Direction never uses red/green: improving and worsening use the same ink; the phrase says which. For *Back comfort*, a fall of 1 or more over 3 weeks adds a `warning` note linking to Back care.
6. **Axis range is fixed** (1-5), not auto-scaled, so a flat line looks flat.
7. **Small multiples**, one card per metric at 96 pt chart height, not one chart with six lines.
8. **Minimum data:** under 3 weeks, show the dots and a caption "Trends start after 3 check-ins" (empty state, no line).
9. **Accessibility:** each chart supplies an audio-graph descriptor and a text summary ("Back comfort: 4 now, up 0.7 over 3 weeks").

*Swift Charts availability:* iOS 16 / macOS 13 / watchOS 9, all inside the minimums. A fallback for earlier systems is not needed.

**Data availability (checked against the core):** weekly ratings and benchmarks exist in `CheckIn.swift` / the trend table; **working weight per lift per session exists** in `lw` (via `lastLifts`), but there is no engine call that returns *all* history of a lift as an array, so the chart needs a small additive read function in the core (`liftHistory(_:)`; listed in 09). No new stored data.

### 6.5 Rating control
Five 48 pt circles per question, 8 pt gaps, labelled endpoints ("poor", "great"). Selected: a **`textPrimary` disc with the numeral in `background` colour** (high contrast, no hue). Unselected: 2 pt `tickRing` outline (≥ 3:1) and the numeral in `textPrimary`. The disc grows 1.0 → 1.08 over 120 ms on select. Tap again deselects. The ratings do not use red/green ramps.

### 6.6 States
- **Empty (first week):** ratings only, trends say "Trends start after 3 check-ins".
- **Normal / long:** as drawn; 12 weeks of data.
- **Partially rated:** unrated questions show "Not rated" in `textSecondary`; "What changes" shows only what the core can compute.
- **Retest weeks:** the benchmarks card is pinned to the top with a note ("Retest week") and the Trip-ready markers in week 12.
- **Error / offline:** none.

### 6.7 Interactions and accessibility
Tap a rating to set. Scrub a chart (long-press then drag, `chartOverlay`) shows a callout for that week. VoiceOver: rating rows are `adjustable` ("Energy, 4 of 5, swipe up or down to change") and the circles are hidden; charts use descriptors. Dynamic Type: question label above the circles; the circles stay 48 and wrap to two rows at AX3 only if needed (3 + 2).

### 6.8 SwiftUI structure
`CheckInView → Band(short), RatingsCard(RatingRow×6), ChangesCard, TrendsSection(TrendCard×6 + LiftTrendCard×n), BenchmarksCard, TripCard`. `TrendCard` wraps a `Chart { PointMark…; LineMark… }`.

---

## 7. Back care, Why, Videos

### 7.1 Purpose
Reference reading for the rules: pain and red flags (Back care), the reasoning (Why), the demo library plus outdoor tips (Videos + Outdoors). They are used between sets, so they must read fast. The safety rules stay one tap from Today.

### 7.2 Eye order
Back care: **the red-flag card** first (it must be the first thing on the page), then the traffic light, then the exercises. Why: the **rule titles**. Videos: the **exercise name and thumbnail**.

### 7.3 Wireframe: Back care
```
┌──────────────────────────────────────┐
│ Back care                             │ band, short
│ Pain is an alarm to read, not a stop   │ body, the core's lead
│ sign. …                               │
├──────────────────────────────────────┤
│ ✕ Go to the ER the same day if you have│ card, 2 pt destructive outline
│  • New trouble passing urine …        │ list, body
│  • Numbness in the saddle area …      │
│  See a doctor promptly if …           │
├──────────────────────────────────────┤
│ Traffic light, any session            │ title2
│ ✓ Green  0–2/10  carry on and progress │ glyph + word + range in a row
│ △ Yellow 3–5/10  …                     │
│ ✕ Red    above 5/10  …                 │
├──────────────────────────────────────┤
│ Hinge stage 1  [Back] [Move up]        │ existing controls
└──────────────────────────────────────┘
```
Why: a list of `DisclosureGroup` rows, each rule's title in `title3`, 44 pt, expands to `body`. Videos: `List` in sections (the core's `Content.demoGroups`) with a `.searchable` field, each row 96 × 72 still thumb + name (`itemName`) + "Watch on YouTube" (`subhead`, `play.rectangle.fill`) and a separate "Animation" button that opens the sheet; "Outdoors" is a section of places with the same row format.

### 7.4 Layout spec
- Reading width: max 560 pt column; body `body` 17 / 24; paragraphs separated by 12 pt; lists with 8 pt item gaps and bullet glyphs 6 pt.
- Red-flag card: `surface` with a 2 pt `destructive` outline, a glyph `xmark.octagon.fill` in `destructive`, the heading in `textPrimary`; it is **never collapsed**. It is also reachable from Today (see 1.9) and in Setup.
- The band is shortened to the title and one line on all these pages (no ridge sun).

### 7.5 States
Empty: n/a (static content). Long: the Why page (about 14 rules) uses collapsed disclosure groups. Search with no match: "No demos match" and a "Clear search" button. Error / offline: a YouTube link that cannot load opens Safari's own error; the animations are bundled and work offline; Outdoors links are external (mention "needs a connection" in `footnote` under that heading).

### 7.6 Interactions and accessibility
Disclosure groups: whole row is the button; VoiceOver "Why rule 3, collapsed". Video rows: two buttons, labelled "Watch Goblet squat on YouTube" and "Show animation". Headings carry `.isHeader`. Dynamic Type: the row thumbnails stack above the text at AX sizes.

### 7.7 SwiftUI structure
`InfoPageView(page:)` (existing) restyled with `PageBlockView` tokens; `RedFlagCard`, `TrafficLightRows`, `WhyView → List { DisclosureGroup… }`, `GuideView → List + searchable`.

---

## 8. Setup and onboarding (pre-start)

### 8.1 Purpose
One-time: set the start date, units and hike day, then get to the first tick. Afterwards: settings, data.

### 8.2 Eye order
First run: 1. "When does Week 1 start?" (three buttons). 2. The prep checklist. 3. Import link. Settings: 1. Plan, 2. Timers and haptics, 3. Data.

### 8.3 First-run flow (pre-start mode, no new feature: it re-presents the existing pre-start card and settings)
```
Step 1                    Step 2                     Step 3
┌────────────────┐        ┌────────────────┐        ┌────────────────┐
│ When does      │        │ Your numbers    │        │ Before Week 1  │
│ Week 1 start?  │        │ Units  (lb)(kg) │        │ ◻ Get a gym…   │
│ [Start today ] │ accent │ Hike   (Sat)(Sun)│       │ ◻ …            │
│ [Next Monday ] │        │ Body weight [ ] │        │ 6 prep ticks   │
│ [Pick a date…] │        │ [Continue]      │        │ [Go to Today]  │
│ Moving from the│        └────────────────┘        └────────────────┘
│ web app? Import│
└────────────────┘
```
- Step 1 buttons map to `.startToday`, `.startNextMonday`, `.setStart(day)`; the first is the only accent-filled one. The import link opens the existing Data card.
- Step 2 maps to `.setSetting(key:"unit"/"hike")` and `.setBodyweight`. Defaults are pre-selected; Continue is always enabled (nothing is mandatory).
- Step 3 is the existing prep list; **Go to Today** ends onboarding. The three steps are one `NavigationStack` sheet shown once when `plan.isPreStart` and no start was ever set; re-openable from Setup > "Start over".

### 8.4 Settings layout (Setup tab, under More)
`List` with grouped sections, `groupedBackground`:
- **Plan:** start date (date picker), units, hike day, "Hinge stage", "Run adjustments" (existing).
- **Timers:** "Start rest automatically" (toggle, default on), sounds (toggle), **haptics** (toggle), "Keep the screen on while a timer runs" (toggle).
- **Appearance:** System / Dark / Light (segmented). Default System.
- **Data:** export, import, backups (existing), a **sideload banner**: "This build expires in N days. Plug in and press Run to renew." (reads the profile's expiry date from `embedded.mobileprovision`; best-effort, see backlog; free Apple ID builds last 7 days).
- **Safety:** link to Back care and the red-flag card.

### 8.5 States
Pre-start (above); normal; error (invalid import text: inline `destructive` message with the line that failed, existing behaviour, restyled); offline: none; data present (Replace needs a confirmation with the word "Replace", already there).

### 8.6 Accessibility
Standard form controls; step 1's three buttons are 56 pt tall; date picker uses the system control. Dynamic Type: sections stack naturally.

### 8.7 SwiftUI structure
`OnboardingFlow(steps)` as a sheet over `PhoneRootView` + the existing `SetupView` refactored into `Form` sections with `@AppStorage` for the new toggles (`etv.autoRest`, `etv.haptics`, `etv.appearance`).

---

## Would need a new feature (not in the design)

- **Per-set logging** (reps, RPE, set types), per-set PRs, volume or e1RM charts.
- **Session duration, start/stop times, time-of-day finished** (the plan has no timestamps on ticks), and therefore "minutes remaining", a duration in the summary, and "forgot to end the session" handling beyond the UI moment.
- **Interactive Live Activity buttons** on a minimum of iOS 16 (they need iOS 17).
- **Apple Health write-back** (needs HealthKit, not on a free account).
- **Sharing cards** and Stories export.
- **A lift-history read API** in the core (`liftHistory`), a `suggestedWeight` field in `LiftHint`, `HapticCue` cases and `SessionTimer.addSeconds`: small *additive* core changes the designs rely on; none changes the saved-data format.
- **Profile-expiry banner** (reads the provisioning profile; optional, best-effort).
- **Widgets and complications** beyond the app (Section 06).
- **Cloud sync** (no iCloud on a free account).

## Decisions & open questions (the 3 I am least sure about)

1. **Auto-start rest on the second lift of a pair.** It rests on the `label.hasSuffix("2")` convention in the plan items; if the user does a pair differently (rests after each lift, or the plan changes labels) the rule is wrong. Default on with a Setup switch; I have not seen the gym content in full.
2. **Live Activity phase staleness for interval timers.** My claim that a suspended app cannot update the activity and so multi-phase labels go stale is from knowledge of ActivityKit, not tested here. If wrong, the multi-phase design improves; if right, the "total remaining only" fallback is needed.
3. **The stepper as the primary weight control.** It assumes 5 lb jumps cover 90% of changes. If the user changes weights by other amounts (dumbbells, machines, a deload at 10% less), `+` / `−` could be tedious; the typed sheet is then the common path and the keypad should be pre-focused by a long-press on the number.
