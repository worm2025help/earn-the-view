# Earn the View: Phase 7, Mac

Target macOS 13 (README). APIs newer than 13 are marked and gated. On a free Apple ID the Mac app's data is **separate** from the phone's (no iCloud), which shapes its role.

## 1. The Mac's role

| Job | Why the Mac is better | Screens |
|---|---|---|
| **Plan** | A wide display shows 12 weeks as a real table; keyboard and trackpad make editing start date, hike day, hinge stage and runs easy | 12 weeks, Week, Setup |
| **Review** | Charts at a size where trends are readable; benchmarks side by side | Check-in |
| **Session on a big screen** | A MacBook on a bench or a monitor next to a rower or bike: huge numerals and keyboard-driven ticking, without touching the phone | Session window |
| **Back up and move data** | Real files, drag and drop, daily backups already in `~/Library/Application Support/EarnTheView/` | Setup, File menu |

It is **not** the logging device. Phase 1's scope applies: the phone and Watch log; the Mac reads and plans. The Today screen still works fully (so nothing is blocked if the user only has the Mac) and is designed for the keyboard.

## 2. Window layout

`NavigationSplitView` (macOS 13) in three columns where space allows, two otherwise.

```
┌──────────────────────────────────────────────────────────────────────────────┐
│ ● ● ●  ⊞                 ‹  Mon, Dec 21  Today  ›           ⏱ 1:12   ⬇  ⤢   │ unified toolbar (spruce)
├────────────┬───────────────────────────────────┬─────────────────────────────┤
│ Earn       │ Today                              │ Now                          │
│ the View   │ ┌──────────────────────────────┐  │  A1  Overhead press          │
│            │ │ ◉ Gym: Heavy Monday     3/8  │  │  3 × 6–8        ┌──────────┐│
│ ☀ Today    │ │ ▌ Warm-up              ✓     │  │                 │  big GIF ││
│ ▭ Week     │ │ ▌ A1 Overhead press   ▫ 95 + │  │                 │  480 × 360││
│ ▥ 12 weeks │ │ ▌ A2 Row                ▫    │  │                 └──────────┘│
│ ☑ Check-in │ │ …                             │  │  Press up, ribs down…       │
│ ⛨ Back care│ └──────────────────────────────┘  │  1 2 3 steps                │
│ ? Why      │ ┌──────────────────────────────┐  │  [Watch on YouTube]         │
│ ▶ Videos   │ │ ◉ The 10          9/9        │  │  ── Rest ───────────────    │
│ ⚙ Setup    │ └──────────────────────────────┘  │  ◔ 1:12  [Pause][+15][Skip] │
└────────────┴───────────────────────────────────┴─────────────────────────────┘
  sidebar 210      content min 420, ideal 560          detail (the "Now" panel) min 320
```

**Size classes** (read the window's width with `GeometryReader`, not the device):

| Window width | Layout |
|---|---|
| < 1000 pt (the 900 pt minimum) | Sidebar + one content column; the Now panel is hidden and a row's details expand inline (iPhone behaviour, 20 pt margins, 720 max) |
| 1000-1400 | Sidebar + content + **Now panel** (inspector-style): the selected or next row's large animated demo, cue, steps and the timer |
| > 1400 | Same three columns; content cards go **2-up** on Week and Check-in; 12 weeks shows the table and the map side by side |

The Now panel is built with a third `NavigationSplitView` column (macOS 13 ✔). `.inspector(isPresented:)` is **macOS 14**, so do not use it; if the minimum is later raised, swap it in (`#available(macOS 14, *)`).

## 3. Screens on the Mac

### Today
Same data as the phone, denser: row height 52 pt (not 90+), because the demo, cue and steps move to the Now panel. Row = tick 28 pt (a pointer target, still ≥ 28), name, dose, weight stepper (compact, 28 pt tall), Felt-easy checkbox, and a 22 pt timer button. Selection follows the keyboard (↑/↓) and defines what the Now panel shows. The header band stays (the identity) but at 160 pt, with the ridge. Safety checks stay in the card.

### Week
A **`Table`** (macOS 12+): columns Day, Morning, Evening, Done, with the whole row selectable (double-click = open that day in Today). Today's row bold with a "Today" tag. A right column shows the week's cards (hike day, notes, easy-week toggle) at > 1400 pt.

### 12 weeks
Two panes: **left**, the plan map as a table (this is where the Mac earns its keep): `Table` with Week, Block, Longest run, Thursday intervals (reps × hard / rest), Vest weight, Hike notes, Status (done / now / easy), taken from `WeekParams` and `runFor` (one row per week, 12 rows, sortable by column header, current row highlighted and scrolled into view). **Right**, the 12-square map and the run chart (Swift Charts is macOS 13 ✔).

### Check-in
Ratings form on the left (360 pt), the **trend small-multiples grid** on the right (2 or 3 columns of 280 pt cards), benchmarks table beneath (`Table`, editable cells with a pop-up menu for each benchmark as it is now).

### Back care, Why, Videos
Reading column 640 pt centred; Videos is a `List` with `.searchable` in the toolbar and a ⌘F shortcut; outdoor places with links.

### Setup
A Mac **Settings** scene (`Settings { }`, ⌘,) holds the preferences (units, hike day, haptics n/a, auto-rest n/a, sounds, appearance). The data section (import, export, backups, "Show backups in Finder") stays under the sidebar item "Setup" and in the File menu. Banner: "This Mac's data is separate from your iPhone's. Use Export and Import to move it." (Free-account constraint, see 08.)

## 4. Session window (big-screen view)

`Window("Session", id: "session")` (macOS 13 `Window` scene; open with `openWindow(id:)` from the toolbar button or ⌥⌘S). Meant to be full-screened.

```
┌───────────────────────────────────────────────────────────────────────────────┐
│  Gym: Heavy Monday                                   3 of 8       ☀ ridge      │
│                                                                                │
│   A1                                          ┌────────────────────────┐       │
│   Overhead press         72 pt                │      animated demo     │       │
│   3 × 6–8                84 pt                │       520 × 390        │       │
│   95 lb   [−] [+]        56 pt                └────────────────────────┘       │
│   Press up, ribs down…   22 pt                                                 │
│                                                                                │
│   Next: A2 Chest-supported row                      ◔  1:12  Rest            │
│                                                   [Pause] [+15] [Skip]         │
│   [Space] Done     [←→] Item     [R] Rest     [D] Demo                        │
└───────────────────────────────────────────────────────────────────────────────┘
```
- Names 72 pt, dose 84 pt, weight 56 pt, timer digits 120 pt (fixed, tabular). Barlow Condensed throughout; background `background`; no card chrome.
- **Keyboard-first**: Space = tick the current item and advance (also starts the rest when A2/B2); ← / → = previous / next item; ↑ / ↓ = weight ± 5; E = Felt easy; R = rest; D = open the demo big; Esc = leave full screen. The key hints at the bottom are visible text, not tooltips.
- Cursor hides after 3 s of inactivity in full screen. The sun on the ridge tracks progress as on the phone.
- Dimming: at 35 min elapsed since the first tick (the focus window) the header shows a quiet "35 min in. Wrap up the main lifts." line (needs only the first tick's time, which the core does not store: this is the **session timer** feature in 09's new-feature list; omit if not built).

## 5. Toolbar and menus

**Toolbar** (spruce unified toolbar, existing style): leading: sidebar toggle (system), centre: **date control group** `‹  Mon, Dec 21  Today  ›` (segmented, 3 items, all ≥ 28 pt, with tooltips), trailing: **timer capsule** when a timer runs (digits + phase, click = focus the Now panel), "Session window" button, an export `Menu`, and search where relevant.

**Menu bar** (SwiftUI `.commands`):

| Menu | Items (shortcut) |
|---|---|
| **App** | About, Settings… (⌘,), Hide, Quit |
| **File** | Export Data… (⇧⌘E), Import Data… (⇧⌘I), Show Backups in Finder |
| **Edit** | system (Undo, Cut, Copy, Paste, Find ⌘F on Videos) |
| **View** | Show/Hide Sidebar (⌃⌘S), Today (⌘1), Week (⌘2), 12 Weeks (⌘3), Check-in (⌘4), Back Care (⌘5), Why (⌘6), Videos (⌘7), Setup (⌘8), Session Window (⌥⌘S) |
| **Plan** | Go to Today (⌘T), Previous Day (⌘[), Next Day (⌘]), Previous Week (⌥⌘[), Next Week (⌥⌘]), Easy Week (⌥⌘E) |
| **Session** | Tick Next Item (Space, when no text field has focus), Tick Selected (Return), Weight +5 (⌥↑), Weight −5 (⌥↓), Felt Easy (⌘E), Start Rest (⌘R), Pause or Resume Timer (⇧⌘P), Add 15 s (⇧⌘=), Skip (⇧⌘→), Stop Timer (⌘.) |
| **Window** | system, Session |
| **Help** | Safety rules (opens Back care), Keyboard shortcuts |

Shortcuts avoid system collisions (⌘H, ⌘M, ⌘Q, ⌘W, ⌘Space are untouched). Space must yield to text fields and buttons (`onKeyPress` is macOS 14; on 13 use a hidden `Button` with `.keyboardShortcut(.space, modifiers: [])` in a focused container, tested with the notes field).

**Dock and menu bar:** the Dock tile badge shows "3/8"; an optional `MenuBarExtra` (macOS 13 ✔) shows the rest countdown (`⏱ 1:12`) with Pause, Skip, Stop, so the timer is visible when the app is behind another window (that is the Mac equivalent of a Live Activity).

## 6. Pointer, hover and focus

| Control | Hover | Focus (keyboard) | Press |
|---|---|---|---|
| Row | background `surface` → `elevatedSurface` at 60%, 120 ms | 2 pt `focusRing` outline, `Radius.field`, 2 pt offset | none |
| Tick | ring turns `accent`, a faint check at 35% appears (affords the action), cursor pointing hand | focus ring around the square | scale 0.94 |
| Stepper − / + | fill `elevatedSurface` → `separator` | ring | scale 0.96 |
| Link / demo pill | underline, pointing hand | ring | none |
| Sidebar item | system | system | system |
| Toolbar button | system | system | system |

- Every custom control needs `.focusable()` (macOS 12+) so Tab and arrows reach it under Full Keyboard Access, and draws its own ring from a `@FocusState`. (`.focusEffectDisabled` is macOS 14; do not rely on it.)
- Tooltips (`.help`) on all icon-only controls, including shortcut names ("Tick next item (Space)").
- **Increase Contrast** (`@Environment(\.colorSchemeContrast)`): separators go to `textTertiary` at 60%, outlines to 2 pt; **Reduce Motion**, **Reduce Transparency** are honoured (sidebar and toolbar are system).
- Right-click on a row: context menu (Tick, Un-tick, Weight…, Felt easy, Show demo, Copy summary). Drag to reorder is not offered (the plan order is fixed).

## 7. How the system scales up

| Dimension | Phone | Mac |
|---|---|---|
| Row | tick 44 (56 hit), 2-4 lines, thumb 96 × 72 | tick 28, one line (+ cue on hover or in the Now panel), no thumb, large demo in the panel |
| Type | `body` 17 | `body` 16 (scale minus 1 pt below titles), titles unchanged |
| Margins | 16 | 20, content max 720 in one column; multi-column grids use `GridItem(.adaptive(minimum: 340))` |
| Tables | day blocks | `Table` with sortable columns (Week, 12 weeks, benchmarks) |
| Charts | 96 pt high small multiples | 160 pt high, 2-3 columns, a hover callout (`chartOverlay`) |
| Timer | dock 72 pt | toolbar capsule + Now panel timer + optional menu bar extra |
| Input | touch | keyboard first (Space, ⌥↑↓) and pointer |

## 8. States

| State | Mac behaviour |
|---|---|
| Pre-start | Today shows the same "Before Week 1" card; 12 weeks table shows dates from the start date once set; Setup banner |
| Normal / long | Table scrolls; Now panel follows selection |
| Empty selection | Now panel: "Select an item to see the demo" |
| Narrow window | Panel hides (Section 2) |
| Error | alert sheet attached to the window (existing "Heads up") |
| Offline | No dependency; YouTube links open in the default browser |
| Data separate from phone | Setup banner; no sync claims anywhere |

## 9. Accessibility

VoiceOver: rows are `accessibilityElement(children: .combine)` with custom actions "Tick", "Weight up", "Weight down", "Felt easy", "Show demo" (rotor Actions); tables use native `Table` semantics; charts use descriptors; the Session window announces item changes ("Next: A2, Chest-supported row"). Keyboard: all actions reachable through menus with listed shortcuts (menus are the accessibility fallback for every shortcut).

## 10. SwiftUI structure and files

```
MacRootView
├─ NavigationSplitView(sidebar, content, detail)   (replaces the two-column version)
│  ├─ Sidebar (existing; wordmark restyled: no tracked caps)
│  ├─ content: SectionView(section)                (Today = MacTodayView, a denser TodayView)
│  └─ detail: NowPanel(selection)                  (hidden < 1000 pt)
├─ .toolbar { DateControlGroup, TimerCapsule, SessionWindowButton, ExportMenu }
└─ .commands { PlanCommands, SessionCommands, ViewCommands }
SessionWindowScene: Window("Session", id: "session") { BigSessionView() }
Settings { PreferencesView() }
MenuBarExtra { … } label: { Text(timerText) }
```
Files: edit `Mac/MacRootView.swift`, `Shared/App.swift` (scenes, commands), `Shared/WeekView.swift`, `Shared/PlanView.swift`, `Shared/CheckInView.swift`; new `Mac/NowPanel.swift`, `Mac/MacCommands.swift`, `Mac/BigSessionView.swift`, `Mac/PlanTable.swift`.

## Decisions & open questions (the 3 I am least sure about)

1. **A Now panel as a third column.** It makes the Mac distinctly different from the phone and uses the space, but it also means Today has two selection models (keyboard focus and mouse). If it feels heavy, fall back to inline expansion and keep the second column for Week/Check-in only.
2. **The Session window (big-screen view).** I am extrapolating from the brief: I do not know if the user ever trains next to a Mac. If not, drop it (largest piece of Mac work for a speculative use) and keep the plan/review role.
3. **Space as "tick next".** Fast, but a stray Space during text entry or when a different control has focus could tick the wrong item; one-tap undo mitigates. A modified shortcut (⌘Return) is safer at the price of speed.
