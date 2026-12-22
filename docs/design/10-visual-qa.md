# Visual QA: contrast and colour-blindness (backlog 4.10)

Method. Tokens read from `Shared/Colors.swift` (light, dark, Increase Contrast light and dark) plus the fixed colours in `Theme.swift`, `Watch/WatchTheme.swift` and the alpha-blended ones used in views. WCAG 2.x contrast. Required: 4.5:1 for text, 3:1 for large text and meaningful UI (glyphs, outlines, bars). Then the CI screenshots (`[shots]` run) were checked in two ways: text and background pixels sampled with Pillow, and every shot simulated for protanopia, deuteranopia and tritanopia (Machado 2009, severity 1.0, linear RGB) and looked at.

## 1. Contrast

**Token pairs.** 289 pairs (every text, status, session, tick, chart and focus token on every surface it is allowed on, in four modes): no failures. Lowest text-class ratios: light `accent` on `groupedBackground` 4.66, `accent` on `accentTint` 4.67, `textTertiary` on grouped 4.75. Lowest UI-class: `tickRing` on elevated (dark) 4.27, session colours 4.65+. With Increase Contrast every pair is higher.

**Pixel check.** Sampled from the screenshots; all equal the computed values: textSecondary on a light card 7.45 (computed 7.45), textPrimary on a light card 16.80 (16.80), textSecondary on a dark card 8.23 (8.23), accent on a dark card 5.94 (5.94).

**Pairs outside the token tables (composited or fixed colours).**

| Pair | Before | After | Need | Result |
|---|---|---|---|---|
| Safety chip border, `success` at 60% on grouped, light | 2.44 | 4.98 | 3 | failed, fixed (full-strength border) |
| Safety chip border, `warning` at 60% on grouped, light | 2.56 | 5.49 | 3 | failed, fixed |
| Safety chip border, `destructive` at 60%, light | 3.33 | 6.21 | 3 | passed, now stronger |
| Day-stepper button outline `bandButtonLine` on spruce | 1.89 | 1.89 | 3 | below 3:1, left: the button is identified by its fill and its 8.9:1 label, so the outline is decoration |
| Easy-week run bar, `chartTrend` at 55% on surface | 3.26 (light), 3.57 (dark) | same | 3 | pass |
| Band bold text `#FFD9CC`, white on timer-hard fill, timer text, watch greys and greens | 6.0 to 13.9 | same | 4.5 | pass |

## 2. Colour-blindness

Under protanopia and deuteranopia the trail red and the green become the same olive, and in dark mode the accent, warning and success tones converge. Nothing breaks, because each state has a non-colour cue:

| State | Non-colour cue | Verified on |
|---|---|---|
| Done / not done | Filled box with a check versus an empty outline | today, gym |
| Session progress | "3/8", "9/9" in the ring | today, gym |
| Hard / easy phase, rest | Glyph (`bolt.fill`, `figure.walk`, `timer`) and the word "Rest" on phone and Mac; the phase name on the watch | timer, Mac timer, watch (code) |
| Traffic lights | Glyph, the word and the range | back care, gym chip "Back: green" |
| Red-flag card | Heavy outline and the X glyph, heading text | back care |
| Easy weeks / now (12-week map) | Diagonal stripes; red outline plus the word "now"; tick for 80% done | plan |
| Easy / now in the longest-run chart | ", easy" and ", now" in the bar label | trends |
| Session kinds | Glyph and the session title | week |
| Selected tab | Filled glyph and bold label | all |

Weak spot, not changed: under deuteranopia the dark-mode accent and success rings have almost the same luminance, so no ring on any platform should be read by colour alone. The phone and Mac timers carry the meaning with the glyph and label; the watch timer names the phase in words above the countdown (`phaseTitle` in `Watch/TimerView.swift`). The watch demo shot only shows a hold timer, so a run/walk or hard/easy phase was checked in the code, not in a screenshot.

## 3. Changes

`Shared/SafetyViews.swift`: safety chip border uses the full status colour instead of 60% opacity. No token values changed.
