# Earn the View: Phase 8, Cross-platform: identical, adaptive, and the sync story

## 1. What stays identical

| Layer | Identical everywhere | Where it lives |
|---|---|---|
| **Brand** | Spruce `#1C392F`, trail red (`#C2381B` light / `#FF6D4A` dark), sage `#A6C1B6`, the ridge silhouette, Barlow and Barlow Condensed | `Colors.swift`, `Typography.swift`, `RidgeShape` |
| **Tokens** | Semantic colour names, text-style names, radii names, motion names, the six session kinds with glyphs | `Color.etv`, `ETVTextStyle`, `Radius`, `Motion`, `SessionKind` |
| **Meaning** | Accent = act / live; success = done; achievement = progression; warning / destructive = yellow / red lights; the tick is a rounded square, progress is a circle | 04, section 1.2 |
| **Vocabulary** | "Tick", "Felt easy", "All 3 sets hit 8", "Rest", "Swap", "Nothing resets." (the core's strings; no platform rewrites copy) | `EarnTheViewCore` |
| **Logic** | Plan, tick keys (`<session>:<item>`), lift hints, timers (`SessionTimer`), haptic cues | the core package, shared by all three targets |
| **Interaction grammar** | One tick per item; same weight = zero extra; rest auto-starts after a pair; no hidden gestures for primary actions; undo = tap again | 03 |
| **Haptic vocabulary** | The same cue names on iPhone and Watch (one meaning per pattern) | 04, 6.2; `HapticCue` |
| **Numerals** | Barlow Condensed, tabular, units as separate lowercase captions | 04, 3.3 |

## 2. What adapts

| Aspect | iPhone | Apple Watch | Mac |
|---|---|---|---|
| Navigation | Tab bar (5) + More | Pages: Now, Today; timer takeover | Sidebar (8) + toolbar + menu bar |
| Primary object | The session card with rows | **One** item with a huge button | A row in a dense table; the Now panel |
| Tick size | 44 drawn, 56 hit | 60 pt full-width button | 28 pt, pointer, plus Space |
| Weight entry | Stepper, tap to type | **Crown** in 5 lb steps | Stepper + ⌥↑ / ⌥↓ |
| Timer | Dock + sheet + Live Activity | Full-screen page, Crown ±15 s, haptics | Toolbar capsule + panel + menu bar item |
| Primary feedback | Visual + haptic | **Haptic first**, visual second | Visual + sound |
| Demos | Still thumb, animated sheet | none | Large animated demo in the panel |
| Charts | Small multiples, 96 pt | complications only (gauge) | Large, 2-3 columns, hover callout |
| Typography | `body` 17 | 13-28 by role | `body` 16 |
| Materials | System bars glass on iOS 26 | none | Sidebar material; toolbar solid spruce |
| Colour scheme | System / Dark / Light | Always dark | System / Dark / Light |
| Density | One column, generous | Minimal | Multi-column, tables |
| Safety rules | Status chip + inline checks | Not on the Watch (the phone owns checks) | Same as phone, in the card |

Things that deliberately **do not** adapt: the order of items in a session; the content of cues and rules; what ticks mean; the accent's meaning.

## 3. Sync story

### 3.1 Constraints (free Apple ID)
- **No iCloud / CloudKit**, so no automatic iPhone to Mac sync, and no push-based Live Activity updates.
- **No HealthKit** (the brief), so no shared workout store.
- WatchConnectivity works for iPhone to Watch (no entitlement needed beyond the paired apps).
- 7-day provisioning expiry: installs must be renewed from Xcode (README). Data survives a reinstall-over; deleting the app deletes the data.

### 3.2 Watch ↔ iPhone (live, exists)
The iPhone is the **hub**. `PhoneSync` pushes the whole plan snapshot as `applicationContext` (debounced 1 s), and receives the Watch's queued `ActionRecord`s via `transferUserInfo`, applies each exactly once (`applyRemote`, ids deduplicated) and pushes the new snapshot.

| Event | Flow | User-visible |
|---|---|---|
| Tick on Watch (phone in range) | local apply → `transferUserInfo` → phone applies → phone pushes context | Phone updates within seconds, no UI on the Watch |
| Tick on Watch (phone out of range) | local apply → queue | A small `iphone.slash` + count on the Watch; clears on reconnect |
| Tick on phone | apply → push context | Watch replica updates; if the Watch is displaying that day it refreshes |
| Same item toggled on both while apart | **The phone is the source of truth** (`Sync.swift`): it replays the Watch's queued actions in timestamp order on top of its own state, then sends a fresh snapshot that replaces the Watch's data; the Watch re-applies only actions the phone has not yet acknowledged. Toggles are replayed, so two taps net out | Silent; the final state is shown |
| Timer started on Watch | Watch is owner; sends `{label, phases, startedAt}` as a message | Phone dock shows a "On your Watch" mirror; no phase sync |
| Timer started on phone | Phone is owner; Watch learns via a mirrored notification only | Wrist tap at the end |
| Settings change on phone (units, start date) | pushed with the snapshot | Watch re-renders |

Rules: **one owner per timer**; **ticks are the only two-way data**; the Watch never edits settings; the Watch shows a sync glyph only when something is **waiting** (no "synced ✓" noise); conflicts are resolved silently and deterministically.

### 3.3 Mac ↔ iPhone (manual, by design)
No automatic sync is possible without iCloud or a server. The honest model:

| Action | How | Where in the UI |
|---|---|---|
| Move the phone's data to the Mac | iPhone Setup > Export → Save to Files / AirDrop → Mac Setup > Import (or drag the JSON onto the window) | Setup > Data (both), File > Import (Mac) |
| Move the Mac's data to the phone | Reverse | same |
| Back up | Daily backups on each device; Mac backups are real files | Setup > Data |

Both devices stamp every export with **a source and a time** ("Exported from iPhone, Dec 21, 18:04") and the import dialog states what it will replace, in plain words, with a destructive confirmation ("Replace all data on this Mac"). Never merge silently. The Mac's Setup banner states that its data is separate. A phone-to-Mac **merge** (per-day last-modified) would be a new feature; I do not design it. A simpler option worth considering: the Mac is a **read-only viewer** of the latest imported export, so there is only one place data is edited (the phone), and the Mac cannot diverge.

### 3.4 Also: moving from the web app
Unchanged: paste the localStorage JSON into Setup.

## 4. A minimum-OS decision, once

Everything in Iterations 1-3 compiles and runs on the **current minimums: iOS 16, watchOS 9, macOS 13** (Swift Charts, `NavigationSplitView`, `Table`, `presentationDetents`, `ViewThatFits`, `Menu`, `ActivityKit 16.1` for display-only Live Activities, WidgetKit complications). The features that want newer OS:

| Feature | Needs | Recommendation |
|---|---|---|
| Interactive Live Activity buttons | iOS 17 | `#available(iOS 17, *)` in the widget view |
| `.sensoryFeedback` | iOS 17 | **Do not use**; keep `UIFeedbackGenerator` (works on 16) behind the `Haptics` enum |
| `.onKeyPress`, `.inspector`, `.focusEffectDisabled`, `.pointerStyle` | macOS 14 / 15 | Do not use; the designs avoid them |
| Smart Stack, vertical TabView, `handGestureShortcut` | watchOS 10 / 10.1 | `#available`, optional |
| Liquid Glass (`glassEffect`, `tabBarMinimizeBehavior`) | iOS / macOS / watchOS 26 | Automatic for system bars with the new SDK; no custom glass |
| `#Preview` macro, `@Observable` | Xcode 15, iOS 17 | `#Preview` is fine (compile time only); keep `ObservableObject` |

**One recommendation:** keep **iOS 16 / watchOS 9 / macOS 13** and gate newer features with `#available`. If the user's devices are all current (iOS 17+, watchOS 10+), raising the floor to iOS 17 / watchOS 10 / macOS 14 would simplify Live Activity buttons, the vertical Watch TabView and `.inspector`, but it buys nothing in Iterations 1-3, and it is a one-line change later. The deciding question is only which OS the user's Watch runs, which I do not know.

## Decisions & open questions (the 3 I am least sure about)

1. **Mac as a read-only viewer vs an editor.** Preventing divergence is the safer story on a free account, yet it removes the Mac's ability to plan (changing the start date, easy weeks). I chose "Mac edits, but data is separate and import replaces", which keeps the Mac useful and risks the user editing on both and losing changes on import. Not sure which is wanted.
2. **Watch-owned vs phone-owned timers.** One owner avoids phase-sync bugs, but if the phone starts the timer (the common path with auto-rest on the phone) the Watch gets only a notification. If the user usually trains phone-in-pocket, the Watch should start the rest. It depends on which device the ticking happens on.
3. **Replayed toggles.** The core replays Watch actions in timestamp order and the phone's data wins; I read the header comment and `applyRemote`, not the whole of `Sync.swift`. Because ticks are *toggles*, a tick made on the phone while the Watch's tick on the same item is still queued will cancel it out when replayed (one tick + one tick = off). A `markDone`-style idempotent tick for the Watch's Done button would remove that case; I recommend it but have not verified how often it would occur.
