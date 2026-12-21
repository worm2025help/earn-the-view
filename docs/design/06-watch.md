# Earn the View: Phase 6, Apple Watch companion

Targets watchOS 9 (README: `WATCHOS_DEPLOYMENT_TARGET = 9.0`). Anything newer is marked **watchOS 10+** and gated. The Watch app already exists (`Watch/*.swift`, never compiled on the Linux box: `INTEGRATION.md`), works offline, and owns its timer; this document specifies what it should become: **ticks, timers and haptics, nothing else** (Phase 1 implication #6, Strong's complaints [S7]).

## 1. Role and rules

| The Watch does | The Watch does not |
|---|---|
| Show **the next thing to do** and tick it (1 tap) | Edit notes, swaps, hike day, check-in, pain lights, settings, anything needing a keyboard |
| Run and own the rest/hold/interval timers, with the phone out of reach | Show GIFs, steps, "why" text, trends (the phone and the Mac do) |
| Change a lift's weight with the Crown (±5 lb / 2.5 kg) | Add or reorder exercises |
| Tell you what to do **by touch** (haptics are the main channel) | Play sounds by default |

**Interactions budget:** tick = 1; tick a lift with a weight change = 2 (Crown turn counts as one interaction); rest timer = 0 (auto-starts); skip a timer = 1. "Felt easy" is not on the Watch (decision, see open questions); the phone takes it after the set or on the way home.

## 2. Navigation model

Three places, flat, no drill-downs in the main loop:

```
          swipe left / right (page TabView)
   ┌───────────┐   ┌───────────┐
   │  NOW      │ ◂▸│  TODAY    │       + a TIMER takeover when one runs
   │ next item │   │ all items │
   └───────────┘   └───────────┘
```

1. **Now** (default page when the app opens): one item, huge tick. This is the loop.
2. **Today:** the existing list, shortened (name, dose, tick circle; no cues). For skipping ahead, un-ticking, seeing the evening session and changing day.
3. **Timer:** appears over everything while a timer runs (a sheet that returns to the previous page when it ends or is dismissed). Swiping it away leaves a **timer chip** at the top of Now and Today, tap to reopen.

watchOS 9 constraints: `TabView` with `.tabViewStyle(.page)` (watchOS 7+); `NavigationStack` (watchOS 9). On **watchOS 10+** the same structure can use the vertical `TabView` with the Crown paging; keep the page style until the minimum is raised. Toolbar placement names differ (`navigationBarLeading` in 9, `topBarLeading` in 10): wrap in `#available`.

**Which item is "next"?** The first unticked item of the first incomplete session of the viewed day (morning, then evening). Ticking advances automatically with a 200 ms slide; the previous item stays reachable by swiping to Today.

## 3. Now page (wireframes at 45 mm, 198 × 242 pt)

Non-lift item:
```
┌────────────────────────┐
│ 3/8                9:41│ count (numeralM), system time
│                        │
│ Warm-up                │ itemName 22 (Barlow Condensed Bold, 2 lines max)
│ 6 min                  │ dose 26
│ 3 min easy on the      │ callout 15, 2 lines, only if it fits
│ rower or bike…         │
│ ┌────────────────────┐ │
│ │       ✓  Done      │ │ full-width button, 60 pt tall, accent fill
│ └────────────────────┘ │
└────────────────────────┘
```
Lift:
```
┌────────────────────────┐
│ 3/8   A1           9:41│
│ Overhead press         │
│ 3 × 6–8                │
│      ◂  95 lb  ▸       │ Crown turns it, 5-lb detents; shows "Crown" glyph hint first time
│ Add 5 lb → 100 lb      │ hint, 13 pt, only when the core says so
│ ┌────────────────────┐ │
│ │       ✓  Done      │ │
│ └────────────────────┘ │
└────────────────────────┘
```
Done state: the item flashes the success colour and the next item slides in; if A2/B2 was ticked the **timer** takes over (auto-rest).

Specs:
- Primary button: full width minus 8 pt margins, **60 pt tall**, `Radius.button` 14 (on watch: continuous), label `title3` + `checkmark`, accent fill with `onAccent`. A tick is the one accent-filled thing on the screen.
- Title and dose never truncate; the cue is shown only when the screen has room (`ViewThatFits`) and is cut at 2 lines.
- Weight: `numeralM` 28 on the Watch, unit `caption`. Crown: `.digitalCrownRotation($weight, from: 0, through: 1000, by: 5 (2.5 in kg), sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)` with `.focusable()`; weight is saved when the tick is pressed (or after 1.5 s idle); the first Crown turn shows a small `crown` hint once.
- First tick on a lift with an empty weight saves last time's weight (same rule as the phone).
- Optional (**watchOS 10.1+, Series 9 / Ultra 2 only, uncertain**): `handGestureShortcut(.primaryAction)` makes the **double-tap gesture** tick the item without touching the screen: a real win with chalky hands. Gate with `#available(watchOS 10.1, *)`; not available on watchOS 9.

States: **all done** → "Done. 8 of 8" with `checkmark.circle.fill`, tomorrow's session name; **rest day / no session** → "Nothing today" + evening line from the core; **pre-start** → "Starts Monday. 7 days"; **not synced yet** → the existing explainer with "Check again"; **swap** → the swap item (existing `swap` item with its dose line).

## 4. Timer page

```
┌────────────────────────┐
│ Rest              1:12 │ ← not shown: digits live in the ring
│     ╭─────────╮        │
│     │  1:12   │ 100 pt ring, 9 pt stroke
│     │ next A2 │        │ 13 pt
│     ╰─────────╯        │
│ [ ⏸ 56×52 ] [ ⏭ 56×52 ] │ two buttons, 52 high
└────────────────────────┘
```
- **Digits:** fixed-size tabular (44 pt on 41/45 mm, 50 on 49 mm), `minimumScaleFactor(0.7)`, never reflow. Ring is `accent` (rest and hard), `success` (easy), `textSecondary` (paused). Phase name above the ring in **sentence case** ("Rest between pairs", "Run 2 of 4"), 2 lines max, no capitals (today it is uppercased 12 pt).
- **Crown:** turning the Crown adds or removes **15 s** on the running phase per detent (haptic per detent, "+15" toast 600 ms). Disabled when paused to prevent accidents. *Phase 1 could not confirm that any competitor does this (uncertain), so it is an experiment.*
- **Tap the digits** = pause / resume (the biggest target). Pause and Skip buttons: 52 pt tall (the current 34 is too small). Stop is in the toolbar's overflow, not beside Pause.
- **Interval timers (Thursday):** the ring shows the current phase; a strip of dots under it shows phases done and left; hard phase has the `bolt.fill` glyph and an accent ring, easy phases `figure.walk` and a success ring. Haptic tells you which (Section 6) so the display is optional.
- **Finish:** the screen shows `checkmark.circle.fill`, "Done", the auto-ticked item, then returns to Now after 2 s (or stays if the user touches it).

## 5. Always-On display (watchOS 8+: `@Environment(\.isLuminanceReduced)`)

| Screen | Normal | Always-On (dim) |
|---|---|---|
| Now | accent button, full colour | button becomes outline `textSecondary`, no fill; name and dose in `textPrimary` at 80% brightness; no animation; seconds hidden |
| Timer | colour ring + digits | ring becomes a thin 3 pt outline arc, digits only, `textPrimary`, **update once per second** (the system limits refresh anyway); `Pause`/`Skip` hidden; phase name kept |
| Today list | normal | ticks as outlines; row backgrounds removed |

Rules: no motion, no spinning or draining animations, no pure-white large fills (OLED burn and battery), keep the numerals legible (the time-critical thing). Digits use `TimelineView(.periodic(from: .now, by: 1))` only in the reduced state.

**Keeping the app on screen (important, uncertain):** without HealthKit there is no `HKWorkoutSession`, which is how workout apps stay frontmost. The app already runs a `WKExtendedRuntimeSession` (`physical-therapy`, no paid entitlement) so timers survive a lowered wrist. Whether this also keeps the app frontmost is **not confirmed**; assume it does not. Mitigations: (1) the timer fires its haptic from the extended session even if the screen is off; (2) a local notification is scheduled for each phase end as a backup; (3) in Setup, show "On your Watch: Settings > General > Return to Clock > Earn the View > Always Return to App" (the per-app setting exists on watchOS; **check the exact path on a device**). Note an extended runtime session lasts about 1 hour at most, which covers sessions of 35-45 minutes.

## 6. Haptics: the main channel

Watch sound is **off by default** (a gym is loud and a speaker on the wrist is rude); haptics always on (Setup switch). Same vocabulary as the phone (`04`, section 6.2) mapped to `WKHapticType`:

| Event | Haptic | Notes |
|---|---|---|
| Tick on | `.click` | the lightest, so it never blends with timer cues |
| Tick off | `.directionDown` | "undo" feels different from "do" |
| Timer start | `.start` | |
| Last 3 seconds | `.click` ×3 at 1 s | |
| **Rest finished** | `.notification` | the "go" cue; the one you must never miss |
| **Hard / run phase begins** | `.directionUp`, then `.start` 0.3 s later | rising pattern |
| **Easy / walk phase begins** | `.stop` | falling |
| Whole timer finished | `.success` | |
| Day complete | `.success` | |
| Sync failed after 10 s (phone out of range, queued) | `.retry` once | only once per session; no repeat |
| Error | `.failure` | |

Rules: never more than three different patterns within one rest period; no haptic for the Crown beyond its detents; a pattern that means "act now" (`notification`, `directionUp`) is used for nothing else. Haptic *timing* uses the pure timer's events (`HapticCue` extended with `hardPhase`, `restDone`, `dayComplete`).

## 7. Glanceable sizes

| Role | 41 / 40 mm | 45 / 44 mm | 49 mm Ultra |
|---|---|---|---|
| Item name | 20 | 22 | 24 |
| Dose | 24 | 26 | 28 |
| Weight numeral | 26 | 28 | 30 |
| Timer digits (fixed) | 40 | 44 | 50 |
| Cue / hint | 14 | 15 | 15 |
| Count / caption | 13 | 13 | 14 |
| Primary button height | 56 | 60 | 64 |
| Timer buttons | 48 | 52 | 56 |
| Ring | 92 | 100 | 112 |

Faces: Barlow Condensed for name, dose, digits; Barlow for cues. Minimum text is 13 pt (system minimum is smaller but unreadable at arm's length mid-set). Dynamic Type works through `relativeTo`; at the largest sizes Now shows name + dose + button only.

## 8. Complications and Smart Stack

| Feature | Needs | Free Apple ID / watchOS 9 |
|---|---|---|
| **WidgetKit complications** (`accessoryCircular`, `accessoryCorner`, `accessoryRectangular`, `accessoryInline`) | a widget extension for watchOS (watchOS 9 introduced WidgetKit complications) | Feasible to build and install with a Personal Team (extensions can be signed). **Sharing live data** with the app normally uses an **App Group**; whether a free account can add that capability is **uncertain, verify in Xcode** |
| **Smart Stack** | watchOS **10+** (Smart Stack arrived in watchOS 10) | **Not available on watchOS 9.** Recommendation below |
| **Live Activities on the Watch** | iOS 18 / watchOS 11 mirroring | Not designable here (uncertain) |

**Complications (Iteration 2, if App Groups work):**
- `accessoryCircular`: a `Gauge` ring of done/total for the day, "3/8" inside; accent when incomplete, `success` when complete.
- `accessoryRectangular`: line 1 next item ("Overhead press"), line 2 dose and session ("3 × 6–8, Gym"), a thin progress bar. During a timer: line 1 `Text(timerInterval:)` digits, line 2 the phase. The app calls `WidgetCenter.shared.reloadTimelines` when a timer starts/ends and on each tick.
- `accessoryInline`: "3 of 8, next: Press".
- `accessoryCorner`: progress gauge with "3/8".
- Tap target: opens the Now page.

**If App Groups are unavailable (fallback):** ship a **static complication** that shows the app glyph and "Today" (tap opens the Now page). It is one tap from the watch face to the app and costs nothing; do not build a data-less fake gauge. The timer itself keeps working because it lives inside the app.

**Smart Stack recommendation:** do not raise the minimum to watchOS 10 for this alone. Build the complications with WidgetKit now; on a watchOS 10 watch, the rectangular widget is eligible for the Smart Stack automatically. Add `RelevanceConfiguration` later behind `#available(watchOS 10, *)`.

## 9. Behaviour out of phone range

The Watch app is independent (`WKRunsIndependentlyOfCompanionApp = YES`): it holds its own replica (`WatchReplica`, saved as a file) and a queue of actions.

| Situation | Behaviour |
|---|---|
| Phone out of range, ticking | Applies instantly to the local replica; the tick queues with an action id; **no spinner, no modal**. A 14 pt `iphone.slash` glyph in the top corner with the count appears only when ≥ 1 action is waiting |
| Reconnect | `transferUserInfo` delivers queued actions; the phone applies each once (ids are idempotent: `applyRemote`); the glyph disappears |
| Same item ticked on both | The phone is the source of truth: it replays the Watch's queued actions in timestamp order and the Watch then adopts the phone's snapshot (see 08). Because `toggleTick` toggles, the Watch's Done button on the Now page should send the idempotent `markDone` for the *on* direction and `toggleTick` only to un-tick, so a double-tick cannot cancel out |
| Day rolls over while out of range | The replica carries a window of days (`isInWindow`); outside it the day arrows disable and the page says "Open iPhone to load more days" |
| Plan data older than N days | A subdued "Last synced 3 d ago" line on the Today list (not on Now) |
| Timer | Fully local; the Watch is the timer's source of truth (Phase 1 #6) |
| Phone dies | Nothing changes for the Watch; data syncs later |
| Never synced | Existing "Not synced yet" screen with "Check again" |

No failure is announced with a sound. The only failure haptic is the single `.retry` after 10 s unsynced, once per session.

## 10. Files affected (for 09)

Edit `Watch/TodayList.swift` (page TabView), `Watch/SessionView.swift` (shorter rows), `Watch/ItemRowWatch.swift`, `Watch/TimerView.swift` (Crown, sizes, AOD), `Watch/WatchTheme.swift` (tokens), `Watch/WatchModel.swift` (auto-rest, haptic map, weight action). New: `Watch/NowView.swift`, `Watch/WatchHaptics.swift`, a WidgetKit extension. Core: `WatchItem` gains `lift`, `weightText`, `unit`, and a suggested-weight line (additive).

## Decisions & open questions (the 3 I am least sure about)

1. **No "Felt easy" on the Watch.** Keeping it out holds the interaction budget, but if the user wants to be done with the log before leaving the rack, the Watch is where the hand is. A long-press on the tick opening a "Felt easy" sheet would be a candidate; I excluded it because hidden gestures are poor for a tired user.
2. **Whether the extended runtime session keeps the app frontmost, and whether App Groups work on a free account.** Both decide how good the Watch experience is (complication data, no "return to clock" mid-set). I could not check either here; each has a stated fallback.
3. **Crown ±15 s on the timer.** It is natural but Phase 1 found no evidence competitors do it, and accidental turns when pulling a belt are plausible. I disable it when paused and require a detent; the user may prefer buttons only.
