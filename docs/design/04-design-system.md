# Earn the View: Phase 4, Design system

Implementable values for iPhone, Apple Watch and Mac. The code in `09-backlog.md` (`Colors.swift`, `Typography.swift`, `Spacing.swift`, `TickControl.swift`) is this document in Swift.

**What changed from today, and why (short):**

| Area | Today | New | Why |
|---|---|---|---|
| Neutrals | Web-CSS greens, light `#f2f5f2` / dark `#0c1311` | Same family, four named surface levels, dark tuned first | Needs a surface ladder (background, grouped, surface, elevated) so elevation reads without shadows |
| Accent | `#c93a1a` light / `#ff6d4a` dark, used for ~8 meanings | Same hues (`#C2381B` / `#FF6D4A`, light slightly darker to pass 4.5:1 on tinted pills) but one meaning: *the primary action, the running timer, links* | Principle 5; audit T9 |
| Status | green / yellow / red lights, no PR colour | success, **glacier blue** for achievement/progression, warning, destructive, plus a glyph per state | Gold/yellow collided with the yellow light; blue separates in all three colour-vision simulations |
| Session colours | none | six, used only as a 3 pt stripe and a glyph | Replaces "set types" from the competitors |
| Type | raw sizes in views | 14 named styles on Dynamic Type, tabular numerals | Audit X1, T16 |
| Components | 14-26 pt radii mixed | 6/10/12/14/16/24 scale, one meaning each | Audit X1 |
| Timer | gradient 26 pt panel | solid dock, 72 pt | Principle 3 |

Everything not listed (ridge, spruce, Barlow, copy tone) is kept.

---

## 1. Colour

Dark is designed first and checked first; light is a faithful twin. Hex is sRGB. Colours in code are `Color(light:dark:)`, so they follow the system or the Appearance override.

### 1.1 Palette

| Token | Dark | Light | Use |
|---|---|---|---|
| `background` | `#0B1210` | `#F4F6F4` | Screen background |
| `grouped` | `#101916` | `#EAEFEC` | Behind cards on grouped screens (Week, Check-in, Setup) |
| `surface` | `#16211D` | `#FFFFFF` | Cards, rows |
| `elevated` | `#1E2B26` | `#FFFFFF` | Timer dock, sheets, steppers, popovers |
| `separator` | `#2E3E37` | `#CBD6D0` | Hairlines and card outlines. 1 pt. Never the only carrier of meaning |
| `textPrimary` | `#EAF1ED` | `#13201B` | Names, doses, numerals |
| `textSecondary` | `#A9BBB3` | `#48594F` | Cues, subtitles, labels beside numerals |
| `textTertiary` | `#8A9E95` | `#5A6D63` | Footnotes, disabled-but-readable, timestamps |
| `accent` | `#FF6D4A` | `#C2381B` | The single primary action; running-timer ring; links |
| `accentPressed` | `#E8573A` | `#A32D14` | Pressed fill of accent buttons |
| `onAccent` | `#1A0B06` | `#FFFFFF` | Label/glyph on an accent fill (dark text in dark mode, white in light) |
| `success` | `#45C47F` | `#1B7443` | Done / completed fill and text |
| `onSuccess` | `#0B1210` | `#FFFFFF` | Check mark on a success fill |
| `pr` | `#7CD1F0` | `#0B6A93` | Achievement / PR / progression moments (`achievement` in code): glacier blue |
| `warning` | `#F29E38` | `#8A5200` | Yellow light, 'check this' (never for decoration) |
| `destructive` | `#FF7A86` | `#B0003A` | Red light, stop, erase data |
| `tickRing` | `#7A8F86` | `#66796F` | Outline of an unticked tick and of an off toggle (3:1) |
| `chartTrend` | `#A6C1B6` | `#1C392F` | The trend line in charts (the interpretation); raw points use `textTertiary`. 8.6:1 dark, 12.5:1 light on `surface` |
| `focusRing` | `#9CC9FF` | `#0A5FD0` | Keyboard focus ring on Mac, Switch Control |

**Session types.** Six, in place of set types. Used as a 3 pt left stripe on the session card, the glyph in its header and the Week row marker. **Never as the only cue**: each is paired with its glyph and the session's title. Values in `SessionKind.color`.

| Token | Dark | Light | Use |
|---|---|---|---|
| `mobility` | `#4DB6AC` | `#0E7C74` | The 10 (teal) |
| `gym` | `#B9A3F5` | `#8A4FD0` | Gym (violet) |
| `run` | `#FF9B6B` | `#B5481A` | Run/walk (clay orange) |
| `intervals` | `#FF6B8E` | `#C2185B` | Thursday intervals (rose) |
| `hike` | `#A3D65C` | `#4E7A12` | Hike (moss) |
| `evening` | `#6C8CF0` | `#1F3FA0` | Vest walk, yoga (dusk blue) |

| Kind | Glyph (SF Symbol) |
|---|---|
| mobility | `figure.cooldown` |
| gym | `dumbbell.fill` |
| run | `figure.run` |
| intervals | `bolt.fill` |
| hike | `mountain.2.fill` |
| evening | `moon.stars.fill` |

*(Symbol names are from SF Symbols 4; I could not verify each on an iOS 16 runtime from here. Check in the simulator and substitute `circle.fill` if one is missing.)*

**Header band (both modes).** The spruce band is a brand element and stays dark in light mode, as today.

| Token | Value (both modes) | Use |
|---|---|---|
| `spruce` | `#1C392F` | Header band (both modes) |
| `bandText` | `#EEF4F1` | Text on the band |
| `bandSecondary` | `#C5D8CF` | Secondary text on the band |
| `sage` | `#A6C1B6` | Sage detail on the band, Watch accents |
| `accentOnBand` | `#FF7A57` | Accent on spruce, the sun |

Light-mode page backgrounds have a very pale spruce cast (`#F4F6F4`), which is the existing `#f2f5f2` nudged 2 steps lighter so that white cards separate by outline and a 1-point soft shadow.

### 1.2 What each colour means, and the rules

1. **`accent` (trail red)** means "act here or this is live". Allowed: the primary button of the screen (max **one** accent-filled button visible at once), the running timer ring and its Pause button, links, the selected tab tint, and the weekly "Today" marker. **Not allowed:** doses, section titles, decorative borders, warnings, bold words in hints (use `textPrimary` bold), "hot card" borders.
2. **`success` (green)** means done. It appears on ticked ticks, a completed session ring, the day-complete summary. It is never used for "good" in a rating (1-5 uses the neutral ramp, see 05 section 6) and never for "go".
3. **`achievement` (glacier blue, code name for the `pr` token)** means progression news: "All 3 sets hit 8, add 5 lb", "Use 100 lb", a PR-style line in the summary, Felt-easy check. It is rare on purpose: at most one blue element per lift row.
4. **`warning`** is the yellow light and "check before you continue" prompts (shin check due, an easy week). Always with a triangle glyph and a word.
5. **`destructive`** is the red light, "Stop", "Replace data", "Reset". Always with a word; destructive actions also go through a confirmation. Red lights are the only place red is used for *body* state, because the user's back and shins are the thing the tone ("never push through pain") protects.
6. **Traffic lights:** green / yellow / red use `success` / `warning` / `destructive` **plus** a glyph (`checkmark.circle.fill`, `exclamationmark.triangle.fill`, `xmark.octagon.fill`) **plus** the word ("Green", "Yellow", "Red") and the number range (0-2/10, 3-5/10, above 5/10). Colour is the third cue, not the first.
7. **Session colours** are decoration with a job (finding today's session type at a glance) and never carry state.
8. **Text colours:** `textPrimary` for anything you act on or read at arm's length; `textSecondary` for supporting copy; `textTertiary` for footnotes only. All three pass 4.5:1 on all four surfaces, so there is no "decorative grey" that fails.
9. **No gradients,** no tinted washes behind cards, no coloured shadows. The one gradient allowed is the ridge fill.
10. **Opacity is not a colour:** do not make secondary text with `.opacity(0.6)`; use `textSecondary`. (The current timer uses `opacity(0.85)`.)

### 1.3 Contrast, computed

Method: WCAG 2.x relative luminance, `(L1+0.05)/(L2+0.05)`, with python (the script is reproduced in the appendix). Required: 4.5:1 for text; 3:1 for large numerals and UI components (glyphs, outlines, stripes). Result: **every listed pair passes in both modes.** I changed these values during computation because they failed: light `textTertiary` `#62756B` (4.22:1 on grouped) became `#5A6D63`; the first PR colour (gold) and first destructive and evening colours were changed after the colour-blindness simulation (Section 1.4).


#### Dark mode

| Foreground | Background | Ratio | Need | Pass |
|---|---|---|---|---|
| textPrimary `#EAF1ED` | background `#0B1210` | 16.52 | 4.5 | yes |
| textPrimary `#EAF1ED` | grouped `#101916` | 15.61 | 4.5 | yes |
| textPrimary `#EAF1ED` | surface `#16211D` | 14.42 | 4.5 | yes |
| textPrimary `#EAF1ED` | elevated `#1E2B26` | 12.81 | 4.5 | yes |
| textSecondary `#A9BBB3` | background `#0B1210` | 9.43 | 4.5 | yes |
| textSecondary `#A9BBB3` | grouped `#101916` | 8.91 | 4.5 | yes |
| textSecondary `#A9BBB3` | surface `#16211D` | 8.23 | 4.5 | yes |
| textSecondary `#A9BBB3` | elevated `#1E2B26` | 7.31 | 4.5 | yes |
| textTertiary `#8A9E95` | background `#0B1210` | 6.68 | 4.5 | yes |
| textTertiary `#8A9E95` | grouped `#101916` | 6.31 | 4.5 | yes |
| textTertiary `#8A9E95` | surface `#16211D` | 5.83 | 4.5 | yes |
| textTertiary `#8A9E95` | elevated `#1E2B26` | 5.18 | 4.5 | yes |
| accent `#FF6D4A` | background `#0B1210` | 6.80 | 4.5 | yes |
| accent `#FF6D4A` | grouped `#101916` | 6.43 | 4.5 | yes |
| accent `#FF6D4A` | surface `#16211D` | 5.94 | 4.5 | yes |
| accent `#FF6D4A` | elevated `#1E2B26` | 5.28 | 4.5 | yes |
| success `#45C47F` | background `#0B1210` | 8.53 | 4.5 | yes |
| success `#45C47F` | grouped `#101916` | 8.06 | 4.5 | yes |
| success `#45C47F` | surface `#16211D` | 7.45 | 4.5 | yes |
| success `#45C47F` | elevated `#1E2B26` | 6.62 | 4.5 | yes |
| pr `#7CD1F0` | background `#0B1210` | 11.04 | 4.5 | yes |
| pr `#7CD1F0` | grouped `#101916` | 10.43 | 4.5 | yes |
| pr `#7CD1F0` | surface `#16211D` | 9.64 | 4.5 | yes |
| pr `#7CD1F0` | elevated `#1E2B26` | 8.56 | 4.5 | yes |
| warning `#F29E38` | background `#0B1210` | 8.77 | 4.5 | yes |
| warning `#F29E38` | grouped `#101916` | 8.29 | 4.5 | yes |
| warning `#F29E38` | surface `#16211D` | 7.66 | 4.5 | yes |
| warning `#F29E38` | elevated `#1E2B26` | 6.81 | 4.5 | yes |
| destructive `#FF7A86` | background `#0B1210` | 7.56 | 4.5 | yes |
| destructive `#FF7A86` | grouped `#101916` | 7.15 | 4.5 | yes |
| destructive `#FF7A86` | surface `#16211D` | 6.60 | 4.5 | yes |
| destructive `#FF7A86` | elevated `#1E2B26` | 5.87 | 4.5 | yes |
| mobility `#4DB6AC` | background `#0B1210` | 7.76 | 3 | yes |
| mobility `#4DB6AC` | surface `#16211D` | 6.78 | 3 | yes |
| mobility `#4DB6AC` | elevated `#1E2B26` | 6.02 | 3 | yes |
| gym `#B9A3F5` | background `#0B1210` | 8.68 | 3 | yes |
| gym `#B9A3F5` | surface `#16211D` | 7.58 | 3 | yes |
| gym `#B9A3F5` | elevated `#1E2B26` | 6.73 | 3 | yes |
| run `#FF9B6B` | background `#0B1210` | 9.16 | 3 | yes |
| run `#FF9B6B` | surface `#16211D` | 8.00 | 3 | yes |
| run `#FF9B6B` | elevated `#1E2B26` | 7.11 | 3 | yes |
| intervals `#FF6B8E` | background `#0B1210` | 6.99 | 3 | yes |
| intervals `#FF6B8E` | surface `#16211D` | 6.10 | 3 | yes |
| intervals `#FF6B8E` | elevated `#1E2B26` | 5.42 | 3 | yes |
| hike `#A3D65C` | background `#0B1210` | 11.13 | 3 | yes |
| hike `#A3D65C` | surface `#16211D` | 9.71 | 3 | yes |
| hike `#A3D65C` | elevated `#1E2B26` | 8.63 | 3 | yes |
| evening `#6C8CF0` | background `#0B1210` | 6.00 | 3 | yes |
| evening `#6C8CF0` | surface `#16211D` | 5.24 | 3 | yes |
| evening `#6C8CF0` | elevated `#1E2B26` | 4.65 | 3 | yes |
| onAccent `#1A0B06` | accent `#FF6D4A` | 6.89 | 4.5 | yes |
| onAccent `#1A0B06` | accentPressed `#E8573A` | 5.35 | 4.5 | yes |
| separator `#2E3E37` | background `#0B1210` | 1.68 | 1 | yes |
| bandText `#EEF4F1` | band `#1C392F` | 11.25 | 4.5 | yes |
| bandSecondary `#C5D8CF` | band `#1C392F` | 8.41 | 4.5 | yes |
| sage `#A6C1B6` | band `#1C392F` | 6.52 | 4.5 | yes |
| accentOnBand `#FF7A57` | band `#1C392F` | 4.88 | 3 | yes |
| onSuccess `#0B1210` | success `#45C47F` | 8.53 | 3 | yes |
| tickRing `#7A8F86` | surface `#16211D` | 4.81 | 3 | yes |
| tickRing `#7A8F86` | background `#0B1210` | 5.50 | 3 | yes |
| focus `#9CC9FF` | background `#0B1210` | 11.02 | 3 | yes |
| focus `#9CC9FF` | surface `#16211D` | 9.62 | 3 | yes |

#### Light mode

| Foreground | Background | Ratio | Need | Pass |
|---|---|---|---|---|
| textPrimary `#13201B` | background `#F4F6F4` | 15.47 | 4.5 | yes |
| textPrimary `#13201B` | grouped `#EAEFEC` | 14.44 | 4.5 | yes |
| textPrimary `#13201B` | surface `#FFFFFF` | 16.80 | 4.5 | yes |
| textPrimary `#13201B` | elevated `#FFFFFF` | 16.80 | 4.5 | yes |
| textSecondary `#48594F` | background `#F4F6F4` | 6.86 | 4.5 | yes |
| textSecondary `#48594F` | grouped `#EAEFEC` | 6.41 | 4.5 | yes |
| textSecondary `#48594F` | surface `#FFFFFF` | 7.45 | 4.5 | yes |
| textSecondary `#48594F` | elevated `#FFFFFF` | 7.45 | 4.5 | yes |
| textTertiary `#5A6D63` | background `#F4F6F4` | 5.09 | 4.5 | yes |
| textTertiary `#5A6D63` | grouped `#EAEFEC` | 4.75 | 4.5 | yes |
| textTertiary `#5A6D63` | surface `#FFFFFF` | 5.52 | 4.5 | yes |
| textTertiary `#5A6D63` | elevated `#FFFFFF` | 5.52 | 4.5 | yes |
| accent `#C2381B` | background `#F4F6F4` | 4.99 | 4.5 | yes |
| accent `#C2381B` | grouped `#EAEFEC` | 4.66 | 4.5 | yes |
| accent `#C2381B` | surface `#FFFFFF` | 5.42 | 4.5 | yes |
| accent `#C2381B` | elevated `#FFFFFF` | 5.42 | 4.5 | yes |
| success `#1B7443` | background `#F4F6F4` | 5.33 | 4.5 | yes |
| success `#1B7443` | grouped `#EAEFEC` | 4.98 | 4.5 | yes |
| success `#1B7443` | surface `#FFFFFF` | 5.79 | 4.5 | yes |
| success `#1B7443` | elevated `#FFFFFF` | 5.79 | 4.5 | yes |
| pr `#0B6A93` | background `#F4F6F4` | 5.53 | 4.5 | yes |
| pr `#0B6A93` | grouped `#EAEFEC` | 5.16 | 4.5 | yes |
| pr `#0B6A93` | surface `#FFFFFF` | 6.00 | 4.5 | yes |
| pr `#0B6A93` | elevated `#FFFFFF` | 6.00 | 4.5 | yes |
| warning `#8A5200` | background `#F4F6F4` | 5.88 | 4.5 | yes |
| warning `#8A5200` | grouped `#EAEFEC` | 5.49 | 4.5 | yes |
| warning `#8A5200` | surface `#FFFFFF` | 6.39 | 4.5 | yes |
| warning `#8A5200` | elevated `#FFFFFF` | 6.39 | 4.5 | yes |
| destructive `#B0003A` | background `#F4F6F4` | 6.65 | 4.5 | yes |
| destructive `#B0003A` | grouped `#EAEFEC` | 6.21 | 4.5 | yes |
| destructive `#B0003A` | surface `#FFFFFF` | 7.22 | 4.5 | yes |
| destructive `#B0003A` | elevated `#FFFFFF` | 7.22 | 4.5 | yes |
| mobility `#0E7C74` | background `#F4F6F4` | 4.65 | 3 | yes |
| mobility `#0E7C74` | surface `#FFFFFF` | 5.06 | 3 | yes |
| mobility `#0E7C74` | elevated `#FFFFFF` | 5.06 | 3 | yes |
| gym `#8A4FD0` | background `#F4F6F4` | 4.70 | 3 | yes |
| gym `#8A4FD0` | surface `#FFFFFF` | 5.11 | 3 | yes |
| gym `#8A4FD0` | elevated `#FFFFFF` | 5.11 | 3 | yes |
| run `#B5481A` | background `#F4F6F4` | 4.95 | 3 | yes |
| run `#B5481A` | surface `#FFFFFF` | 5.38 | 3 | yes |
| run `#B5481A` | elevated `#FFFFFF` | 5.38 | 3 | yes |
| intervals `#C2185B` | background `#F4F6F4` | 5.41 | 3 | yes |
| intervals `#C2185B` | surface `#FFFFFF` | 5.87 | 3 | yes |
| intervals `#C2185B` | elevated `#FFFFFF` | 5.87 | 3 | yes |
| hike `#4E7A12` | background `#F4F6F4` | 4.70 | 3 | yes |
| hike `#4E7A12` | surface `#FFFFFF` | 5.10 | 3 | yes |
| hike `#4E7A12` | elevated `#FFFFFF` | 5.10 | 3 | yes |
| evening `#1F3FA0` | background `#F4F6F4` | 8.49 | 3 | yes |
| evening `#1F3FA0` | surface `#FFFFFF` | 9.22 | 3 | yes |
| evening `#1F3FA0` | elevated `#FFFFFF` | 9.22 | 3 | yes |
| onAccent `#FFFFFF` | accent `#C2381B` | 5.42 | 4.5 | yes |
| onAccent `#FFFFFF` | accentPressed `#A32D14` | 7.14 | 4.5 | yes |
| separator `#CBD6D0` | background `#F4F6F4` | 1.37 | 1 | yes |
| bandText `#EEF4F1` | band `#1C392F` | 11.25 | 4.5 | yes |
| bandSecondary `#C5D8CF` | band `#1C392F` | 8.41 | 4.5 | yes |
| sage `#A6C1B6` | band `#1C392F` | 6.52 | 4.5 | yes |
| accentOnBand `#FF7A57` | band `#1C392F` | 4.88 | 3 | yes |
| onSuccess `#FFFFFF` | success `#1B7443` | 5.79 | 3 | yes |
| tickRing `#66796F` | surface `#FFFFFF` | 4.64 | 3 | yes |
| tickRing `#66796F` | background `#F4F6F4` | 4.27 | 3 | yes |
| focus `#0A5FD0` | background `#F4F6F4` | 5.43 | 3 | yes |
| focus `#0A5FD0` | surface `#FFFFFF` | 5.90 | 3 | yes |

Notes:
- `accentOnBand` is `#FF7A57` on spruce `#1C392F`, 4.88:1 (the sun and the progress fill). The raw dark accent `#FF6D4A` on the band is 4.499:1 (a hair under 4.5), so the band uses the slightly lighter variant.
- Dark accent fill with **dark** label (`onAccent #1A0B06`) is the rule: white on `#FF6D4A` would be 2.79:1 and fail.
- Pairs not in the table are not allowed. In particular: `textSecondary` or `textTertiary` on an accent, success or status fill; session colours as text.

### 1.4 Colour-blindness simulation

Method: Machado, Oliveira and Fernandes (2009) severity-1.0 matrices applied in linear RGB, then ΔE2000 between every pair within the **status** set (accent, success, warning, destructive, achievement) and the **session** set. "Normal" is the baseline. As a rough guide, ΔE2000 below about 5 reads as "easily confused"; below 2, as the same colour. (I applied the simulation matrices from memory of the published values; they are standard, but treat the exact numbers as indicative.)

| Mode | Set | Vision | Closest three pairs (ΔE2000) |
|---|---|---|---|
| dark | status | normal | accent/destructive 14.4; accent/warning 21.6; warning/destructive 32.2 |
| dark | status | deuteranopia | success/destructive 1.8; accent/warning 5.9; accent/destructive 10.6 |
| dark | status | protanopia | success/warning 10.9; accent/warning 12.5; accent/success 14.5 |
| dark | status | tritanopia | accent/destructive 5.4; warning/destructive 7.8; success/pr 8.8 |
| dark | session | normal | gym/evening 15.6; run/intervals 24.8; mobility/hike 28.0 |
| dark | session | deuteranopia | run/hike 3.1; gym/evening 11.9; run/intervals 13.0 |
| dark | session | protanopia | gym/evening 8.2; mobility/intervals 11.1; run/hike 12.2 |
| dark | session | tritanopia | run/intervals 9.3; mobility/evening 11.3; mobility/hike 16.0 |
| light | status | normal | accent/destructive 16.8; accent/warning 19.9; warning/destructive 32.1 |
| light | status | deuteranopia | success/destructive 5.0; accent/warning 6.6; warning/destructive 8.0 |
| light | status | protanopia | accent/warning 2.6; accent/success 8.8; success/warning 10.3 |
| light | status | tritanopia | accent/destructive 5.4; success/pr 6.3; warning/destructive 11.3 |
| light | session | normal | gym/evening 18.5; mobility/hike 24.9; run/intervals 25.5 |
| light | session | deuteranopia | run/hike 3.3; intervals/hike 12.4; run/intervals 14.3 |
| light | session | protanopia | run/hike 8.9; gym/evening 11.8; mobility/intervals 15.5 |
| light | session | tritanopia | run/intervals 2.7; mobility/hike 9.7; mobility/evening 17.3 |

Reading the table, in plain language:
- **Status set, dark mode:** under deuteranopia **success and destructive (red light) become effectively the same colour (ΔE 1.8)**, and accent and warning are close (5.9). That is the classic red/green problem. *Mitigation, already in the rules:* a green light is `checkmark.circle.fill` + "Green" + "0-2/10", a red light is `xmark.octagon.fill` + "Red" + "above 5/10", and a done tick is a **filled square with a check**, not a colour. Nothing needs the hue.
- **Light mode:** accent and warning are close under protanopia (2.6); same mitigation (triangle glyph + word on warnings; accent is never used for a state).
- **Session set:** run and hike are close under deuteranopia (3.1-3.3), intervals and run under light-mode tritanopia (2.7). The session stripe is therefore never the only signal: title and glyph (`figure.run` vs `mountain.2.fill`) differ.
- **Achievement (glacier blue)** stays separate from the other four in every simulation (closest pair 6.3 or more, always vs success under tritanopia).
- Tritanopia and the other cases that look worst are the ones where hue alone is used; the design uses hue alone nowhere.

### 1.5 Colour tokens as a SwiftUI plan

`Colors.swift` adds one namespace, and `Theme` stays until each screen moves over.

```swift
Color.etv.background            // screen
Color.etv.groupedBackground
Color.etv.surface               // card / row
Color.etv.elevatedSurface       // dock, sheet, stepper
Color.etv.separator
Color.etv.textPrimary / .textSecondary / .textTertiary
Color.etv.accent / .accentPressed / .onAccent
Color.etv.success / .onSuccess
Color.etv.achievement           // the "PR" token
Color.etv.warning / .destructive
Color.etv.tickRing / .focusRing / .gifMat / .chartTrend
Color.etv.spruce / .sage / .bandText / .bandSecondary / .accentOnBand
SessionKind(sessionID:).color / .symbol / .name
```

Migration map (old `Theme` → new): `bg` → `background`; `card` → `surface`; `ink` → `textPrimary`; `mute` → `textSecondary`; `line` → `separator`; `tickRing` → `tickRing`; `accent` → `accent`; `green` → `success`; `yellow` → `warning`; `red` → `destructive`; `noteBg`, `linkBg`, `swapBg`, `todayRow` → `groupedBackground` (+ an icon and an outline where a tint was the cue); `timerBg`, `timerHard` → `elevatedSurface` (the hard phase is shown by label, glyph and haptic, plus an accent ring). Platform assets: the Watch (`WT`) re-exports the **dark** values.

---

## 2. Materials vs solid

| Use | Treatment | Why |
|---|---|---|
| Cards, rows, steppers, the timer dock, sheets' content | **Solid** `surface` / `elevatedSurface` | They hold numerals and text that are read in motion; a blur behind digits that change every second harms legibility and costs battery |
| Tab bar, navigation bar, toolbars | **System material** (the system draws it) | Chrome that floats over scrolling content should be the OS's; do not fake it |
| Sheets (weight entry, GIF) | System sheet; solid `elevatedSurface` inside | Standard presentation |
| The spruce header band | **Solid** spruce | Brand block; not translucent |
| Watch | Solid, no material | OLED black is the background; materials are not used |
| Mac | Sidebar uses the system sidebar material; content solid | Standard macOS |

**Liquid Glass (iOS 26 / macOS 26 / watchOS 26), gated by OS:**
- **Do nothing for the system bars.** Building with the iOS 26 SDK gives the tab bar and navigation bar glass automatically on iOS 26 and leaves iOS 16-18 unchanged. This is the cheapest correct adoption.
- **Remove the custom opaque pill behind the day buttons** in the nav bar: `DayStepper` lives inside the band, not the bar, so it is already unaffected.
- **Do not apply `.glassEffect` to content** (cards, rows, the dock). Glass is for floating controls over content; our dock is a status surface with live numerals. If you want it later, gate it: `if #available(iOS 26, *) { dock.glassEffect(.regular, in: RoundedRectangle(cornerRadius: Radius.dock)) } else { dock.background(Color.etv.elevatedSurface) }`, and test contrast on every background the content under it can have. I recommend **not** doing this in the first three iterations.
- The 72 pt bottom padding that clears the floating tab bar should become `safeAreaInset`-based on iOS 26 (the tab bar floats there and can minimise on scroll via `tabBarMinimizeBehavior`, iOS 26 only, gated).
- *Uncertain:* I have not seen the iOS 26 SDK APIs in a build here; names (`glassEffect`, `tabBarMinimizeBehavior`) are from memory of Apple's 2025 releases. Verify against current docs before use.

---

## 3. Typography

### 3.1 Faces and reasoning

| Option | For | Against | Verdict |
|---|---|---|---|
| **Barlow Condensed** (display, numerals) | Already the identity; a highway-signage cut that suits "trail, ridge, effort"; tall figures read from a rack at arm's length; narrow so doses like "3 × 6-8" and weights fit | Condensed at small sizes loses legibility; poor for long text | **Keep for titles and all numerals** (sizes 22 and up, and 24+ for numerals) |
| **Barlow** (text) | Same family, friendly neutral grotesk, true tabular figures (verified `tnum` in the bundled files), semi-bold weights | Slightly wider than SF; custom font does not get SF's optical sizes | **Keep for text at 13-20 pt** |
| SF Pro | Best Dynamic Type behaviour, optical sizing, system-native in alerts, keyboards, navigation, tab labels | Reads as "any app"; erases the identity | **Only where the system draws it** (nav and tab bar labels, alerts, menus, keyboard) |
| SF Pro Rounded | Friendly | Wrong tone for "blunt tough-love"; softness reads as wellness-app | **Rejected** |

Rule: never mix more than the two Barlows on a screen. Fallback when fonts fail to register: `Font.system` at the same size/weight (already the behaviour of `Fonts`).

### 3.2 Scale (iPhone default size, "Large")

Line height is `size × 1.2` natural (Barlow's hhea metrics: ascent 1000, descent 200, lineGap 0, upm 1000) plus the extra `lineSpacing` shown. Sizes scale with Dynamic Type through `relativeTo`.

| Token | Face | Size / leading | Tracking | SwiftUI `relativeTo` | Use |
|---|---|---|---|---|---|
| `largeTitle` | Barlow Condensed Bold | 40 / 42 (spacing −6) | 0 | `.largeTitle` | Screen title in the band ("Today, Monday, December 21") |
| `title1` | Barlow Condensed Bold | 32 / 34 (−4) | 0 | `.title` | Session title |
| `title2` | Barlow Condensed Bold | 26 / 28 (−3) | 0 | `.title2` | Section heads, sheet titles |
| `title3` | Barlow Condensed SemiBold | 22 / 26 | 0 | `.title3` | A1/B1 label, small headings |
| `itemName` | Barlow SemiBold | 20 / 26 (+2) | 0 | `.headline` | Exercise and lift names |
| `dose` | Barlow Condensed SemiBold, tabular | 22 / 26 | +0.2 | `.title3` | "3 × 6-8", "6 min" |
| `body` | Barlow Regular | 17 / 24 (+4) | 0 | `.body` | Reading text, rules |
| `callout` | Barlow Regular | 16 / 22 (+3) | 0 | `.callout` | Cues |
| `subhead` | Barlow Medium | 15 / 20 (+2) | 0 | `.subheadline` | Buttons, secondary labels |
| `footnote` | Barlow Regular | 14 / 19 (+2) | 0 | `.footnote` | Hints, footers |
| `caption` | Barlow Medium | 13 / 17 (+1) | +0.1 | `.caption` | Units next to numerals, counts |
| `numeralM` | Barlow Condensed SemiBold, tabular | 24 / 29 | 0 | `.title2` | Weight value, counts |
| `numeralL` | Barlow Condensed Bold, tabular | 34 / 41 | 0 | `.title` | Day progress count, typed weight |
| `numeralXL` | Barlow Condensed ExtraBold, tabular | 56 / 67 | 0 | `.largeTitle` | Large numerals (Mac session view, day summary) |
| fixed timer digits | Barlow Condensed ExtraBold, tabular | 40 dock, 96 full screen, **not scaled** | 0 | none | Running countdown |

No ALL-CAPS and no tracking above +0.2 anywhere. Captions are sentence case ("Last time", not "LAST TIME"). Units are lowercase ("lb", "kg", "min"). Weights used: Regular, Medium, SemiBold, Bold, ExtraBold (timer digits only). Barlow Condensed has no Regular in the bundle; do not set Condensed below 22 pt.

Platform sizes: **Watch** uses the same names at different sizes (Section 3.4); **Mac** uses the iPhone scale minus 1 pt for `body` and below (16 / 15 / 14 / 13 / 12) because pointer + desktop viewing distance; titles are unchanged.

### 3.3 Numeric style (no jitter)

- Every number that changes (weights, counts, countdown, week numbers in tables) uses a **tabular** face: `.monospacedDigit()` on the Barlow fonts, which works because the bundled TTFs have the `tnum` feature (verified in all four files with fontTools). *Verify once in the simulator that SwiftUI's `monospacedDigit()` maps to `tnum` for these custom fonts; if not, use `Font.custom(...).monospacedDigit()` via UIFontDescriptor feature settings (kNumberSpacingType = monospaced) as the fallback in `ETVFixedNumeral`.*
- **Countdown:** fixed size, tabular, `minimumScaleFactor(0.7)` only for the Watch. Format `m:ss` with no leading zero on minutes; never switch to a different layout at 1:00, 0:59 or 0:09; the container is sized for the widest string ("10:00"). On iPhone the dock reserves `"88:88"` width.
- **Weights:** `95` then `lb` as a separate `caption` text, baseline-aligned, `textSecondary`. A decimal weight shows one decimal (`87.5`); integer weights show none (`plainNumber`). The unit is never part of the numeral string, so the numeral can be set larger than the unit.
- **Sizes per platform for the main numerals:** iPhone weight 24, count 34, dock timer 40, expanded 56 and 96 (landscape or the Live Activity expansions use system sizing). Watch: timer 44 inside the ring on 41/45 mm, 48 on Ultra; Mac: 28 / 40 / 56 / 120 in the big-screen session view.
- **Unit style:** `lb`, `kg`, `min`, `s` lowercase, `caption`, `textSecondary`, one thin space after the number in running text.
- **Ranges and ratios:** use an en dash and a real multiplication sign ("3 × 6–8"), as the core already does; do not add spaces around the dash.

### 3.4 Dynamic Type behaviour

Set the app range to `...DynamicTypeSize.accessibility3` (the current `accessibility2` cap is raised; the layout below is designed to survive it). Fixed-size exceptions are listed explicitly.

| Element | At default | At accessibility sizes |
|---|---|---|
| Titles, names, doses, cues, hints | one or two lines | **Reflow** (wrap); names and doses **never truncate** |
| Cue text in a row | max 3 lines, "Steps, demos, why" expands | No line limit (`typeSize.isAccessibilitySize`) so the user is not forced to expand |
| Session header | glyph, title, ring side by side | Ring moves under the title (`ViewThatFits`) |
| Weight stepper + "Felt easy" | side by side if they fit | **Stack** (stepper first); buttons keep their 44-56 pt targets and the numeral still scales |
| Day stepper in the band | chevrons + "Today" | Label drops to icon-only ("Today" becomes a `calendar` glyph with a label for VoiceOver); targets stay 44 pt |
| Tab bar labels | system | system (iOS shrinks to icons in AX sizes) |
| Dock timer digits | 40 pt | **Fixed** (no scaling); the dock's labels scale and wrap; at AX sizes the dock gains a second line |
| Tick, stepper, timer buttons | 44-56 pt | **Never shrink**; they do not grow either, because their glyphs are already large |
| Tables on the Mac | columns | Mac ignores iPhone AX sizes but honours the Mac's text-size setting where SwiftUI maps it |
| Watch | system sizes | The Watch uses Dynamic Type; the list switches to one-item pages (Section 3 of 06) |

**Truncation** is allowed in exactly three places: the Watch complication, the Live Activity compact leading/trailing regions, and the Mac sidebar items. Everywhere else text wraps.

---

## 4. Spacing, shape, elevation, targets, grids

**Spacing scale (pt, 4-pt grid):** 2, 4, 8, 12, 16, 20, 24, 32, 48. Names in `Space`: `xxs 2, xs 4, s 8, m 12, l 16, xl 20, xxl 24, xxxl 32, huge 48`.

| Rule | iPhone | Mac | Watch |
|---|---|---|---|
| Screen margin | 16 | 20 (content column max 720 on Today; up to 3 columns elsewhere, Section 07) | system safe area (no extra) |
| Card inner padding | 16 | 20 | 8-10 (rows), 0 (full-bleed pages) |
| Row vertical padding | 14 (above and below, 28 between content) | 12 | 6 |
| Gap between cards | 12 | 16 | 4 |
| Gap name→dose | 4 | 4 | 2 |
| Band | top 8 from the safe area, bottom 64 (ridge) | top 12, bottom 64 | none (no band) |

**Radii scale:** `tag 6` (A1/B1 label) · `field 10` (stepper, text field, small pills' squares) · `tick 12` (tick and checkbox squares) · `button 14` (full buttons) · `card 16` (cards, sheets' inner blocks) · `media 12` (GIF thumbnails) · `dock 24` (timer dock) · capsule for chips and pills. Squircle (`.continuous`) everywhere. Today's 20 pt card radius becomes 16 so that the 12-pt thumbnails and 10-pt fields nest correctly (outer radius ≈ inner radius + padding / 2).

**Elevation rules:**
- **Dark:** elevation is lightness, not shadow: `background` < `groupedBackground` < `surface` < `elevatedSurface`. Cards get a 1 pt `separator` outline. No shadows.
- **Light:** cards get the 1 pt `separator` outline and one soft shadow, `y 1, blur 2, black at 6%`. The dock gets `y −1, blur 8, black at 10%` and a top hairline. Never stack shadows.
- Maximum three levels on screen at once (screen, card, popover/dock).

**Tap targets:**

| Control | Drawn | Hit area | Notes |
|---|---|---|---|
| Tick | 44 × 44 | **56 × 56** | Right edge, same x on every row, 4 pt optical overhang into the card padding |
| Weight stepper buttons (− and +) | 48 × 48 | 48 × 48 | Value button 72 × 48 |
| "Felt easy" toggle | 22 pt box + label | full row, min height 44 | |
| Timer dock: Pause | 56 × 56 | 56 × 56 | |
| Timer dock: +15 s, Skip | 44 × 44 | 44 × 44 | 8 pt gap |
| Day stepper chevrons | 16 pt glyph | 44 × 44 | |
| Chips / menu buttons | text height + 2×12 | min height 44 | |
| Rating 1-5 | 48 circle | 48 | 8 pt gaps |
| Watch tick (whole row) | row | min 52 pt tall | |
| Watch timer buttons | 44 high | 44 high | The current 34 is too small |
| Mac controls | native control sizes | native | Pointer targets can be smaller than touch targets, but keep ≥ 28 pt tall for custom controls |

**Grid and margins per platform:** iPhone single column, 16 margins, content width fills the screen (max 560 on large iPhones in landscape: centre it). Mac: a 12-column grid is unnecessary; use `LazyVGrid` with `GridItem(.adaptive(minimum: 340))` and a detail column cap of 1100. Watch: full-width rows, 1 column.

---

## 5. Iconography and imagery

### 5.1 SF Symbols

- Use SF Symbols everywhere; no custom icon set except the app icon and the ridge shape.
- **Weight matches adjacent text** (`semibold` beside `semibold`), `.imageScale(.medium)`; size 22 in headers, 18 in buttons, 16 in dense rows.
- **Rendering:** monochrome by default; `hierarchical` for status glyphs; never multicolour. **Variants:** fill for selected/done (`checkmark.circle.fill`), outline for available.
- **Symbol-only controls must have an accessibility label** and a visible tooltip on Mac (`.help`).
- Table of concepts: done `checkmark`; timer `timer`; pause `pause.fill`; play `play.fill`; skip `forward.end.fill`; add 15 s `goforward.15`; swap `arrow.triangle.swap`; demo photo `camera.fill`; demo illustration `pencil.and.outline`; video `play.rectangle.fill`; why `questionmark.circle`; warning `exclamationmark.triangle.fill`; red light `xmark.octagon.fill`; green light `checkmark.circle.fill`; yellow light `exclamationmark.triangle.fill`; PR/progression `arrow.up.right`; weight up/down `plus` / `minus`.
- Tab bar: Today `sun.max`, Week `calendar`, 12 weeks `map`, Check-in `checklist`, More `ellipsis.circle` (already the case, `NavSection.symbol`).

### 5.2 Exercise GIFs and photos (65 bundled animations)

| Property | Spec |
|---|---|
| **List thumbnail** | 96 × 72 pt (4:3 window), **still first frame** (`GIFView(animates: false)`), aspect-fit inside the window on `gifMat`, never cropped (cropping would cut the body part being demonstrated) |
| **Frame** | `Radius.media` (12), 1 pt `separator` outline, no shadow; dark mode takes 8% off the mat's brightness (`colorMultiply`) so cream mats do not glare |
| **Tag** | A 11 pt glyph in a small spruce capsule at **bottom-right** (`camera.fill` = photo, `pencil.and.outline` = illustration), plus `+n` when the item has more demos. No words on the image; the sheet caption and the VoiceOver label say "photo" or "illustration" |
| **Animation** | In lists: **off** (calmer, less battery, no distraction). In the sheet: on. `Reduce Motion` on: still frame in the sheet too, with a visible "Play" button that plays one loop |
| **Sheet** | `presentationDetents([.medium, .large])`; GIF full width, max 520 on Mac, on `gifMat` with 12 radius; caption as a sentence ("90/90 breathing, illustration"); a bordered button "Watch the demo on YouTube" (≥ 44 pt); Close |
| **Loading** | `gifMat` block with a `photo` glyph in `textTertiary` while the decoder runs (the decoder is async via `GIFCache`); fade in over 150 ms (instant with Reduce Motion) |
| **Error / missing** | Same block with `video.slash` and the demo name; the YouTube link remains |
| **Ratio** | Window is fixed 4:3 in lists even for 1.33 (default), taller portrait assets are fitted inside it; the sheet uses the asset's true `aspectRatio` |

---

## 6. Motion and haptics

### 6.1 Motion

| Event | Duration / curve | Reduce Motion |
|---|---|---|
| **Tick on** | check scales 0.4→1 and fills, `spring(response 0.28, damping 0.72)` ≈ 250 ms; press scale 0.92 with `spring(response 0.25, damping 0.6)` | No animation: state changes instantly. Haptic still plays |
| **Tick off** | same spring in reverse, 200 ms | Instant |
| **Add / expand** (row details, "Read the rules") | `easeOut` 220 ms, height + 150 ms opacity | Instant, opacity only |
| **Timer start** | Dock slides up from the bottom edge, 280 ms `easeOut`; ring starts at 0 | Cross-fade 150 ms |
| **Timer finish** | Ring fills; digits hold "0:00" for 400 ms, dock stays 3 s then collapses (320 ms) | Cross-fade, same timing |
| **Phase change** (hard ↔ easy) | Ring colour swaps over 250 ms `easeInOut`; label cross-fades | Instant |
| **Day change** (‹ ›) | Content cross-slides 28 pt over 280 ms `easeInOut`, direction follows tap; sun on the ridge glides | Cross-fade 150 ms |
| **Sheet present / dismiss** | System (≈ 300-350 ms) | System (the system handles Reduce Motion) |
| **Day complete** | Header sun reaches the right edge, one 600 ms settle; the summary fades up (300 ms). No confetti. | Instant summary |
| **Ring update** (progress) | 400 ms `easeOut` | Instant |

Non-user-triggered motion: **only** the countdown ring and the sun on completion. Looping GIFs are user-triggered (open the sheet).

### 6.2 Haptics

Haptics are the main feedback channel, because the user is not looking. Rules: one pattern per meaning, stronger = more important, never more than 3 distinct patterns in a single rest period. A Setup switch "Haptics" turns all off; Reduce Motion does *not* disable haptics (they are not motion). Silent mode does not mute them.

| Event | iPhone (UIKit) | Apple Watch (`WKHapticType`) | Mac |
|---|---|---|---|
| Tick on | `UIImpactFeedbackGenerator(.medium)` | `.click` | none |
| Tick off | `UIImpactFeedbackGenerator(.soft)` | `.directionDown` | none |
| Weight step ± | `UISelectionFeedbackGenerator.selectionChanged()` | (Crown detents: system) | none |
| "Felt easy" on | impact `.medium`; off: `.soft` | n/a | none |
| Timer start | `UIImpactFeedbackGenerator(.rigid)` | `.start` | system sound `Tink` |
| 3-2-1 countdown | `UISelectionFeedbackGenerator` ×3 at 1 s | `.click` ×3 at 1 s | `Tink` |
| Hard / run phase begins | `UINotificationFeedbackGenerator(.warning)` | `.directionUp` then `.start` 0.3 s later | `Glass` |
| Easy / walk / rest phase begins | impact `.soft` ×2 (80 ms apart) | `.stop` | `Pop` |
| Rest finished ("go") | `UINotificationFeedbackGenerator(.success)` | `.notification` | `Glass` |
| Timer finished (whole interval) | `.success`, then impact `.light` 180 ms later | `.success` | `Glass` |
| Day complete | `.success`, then `.light` 180 ms later | `.success` | `Glass` |
| Pain light = red selected | `UINotificationFeedbackGenerator(.warning)` | n/a | none |
| Sync confirmed from Watch to phone (tick) | none | none (the tick's own haptic is the confirmation); on failure to reach the phone after 10 s: `.retry` once | none |
| Error / refused action | `UINotificationFeedbackGenerator(.error)` | `.failure` | `NSSound.beep()` |

`HapticCue` in the core already maps 440/523/1175/other Hz to `.click/.stop/.notification/.start`; the table above extends it (new cues need `HapticCue` cases `hardPhase`, `restDone`, `dayComplete`, which is a small additive core change listed in 09).

---

## Appendix: the scripts

Palette and contrast check (python 3, no dependencies; the colour-blindness check additionally uses numpy):

```python
def rgb(h): return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def lin(c): return c/12.92 if c<=0.04045 else ((c+0.055)/1.055)**2.4
def lum(h): r,g,b=[lin(x) for x in rgb(h)]; return 0.2126*r+0.7152*g+0.0722*b
def cr(a,b):
    la,lb=sorted((lum(a),lum(b)),reverse=True); return (la+0.05)/(lb+0.05)
# colour-blindness: linear RGB -> Machado 2009 matrix (severity 1.0) -> clip -> XYZ -> Lab -> ΔE2000
```

## Decisions & open questions (the 3 I am least sure about)

1. **Glacier blue for achievement.** It separates well in all simulations, but it is a *new* hue in a spruce-and-red brand and might read "cold" next to a tough-love tone. The alternative (gold) collided with the yellow light. Worth looking at in a real build before committing.
2. **Six session colours.** They add a hue per session type that may be more colour than a deliberately restrained app needs; two pairs are close under colour-blindness. They only earn their keep if the user actually uses "which kind of day is it" to scan the Week screen. I would drop them first if the screens feel busy.
3. **Still thumbnails in lists.** I recommend still frames (calmer, cheaper), but an animated preview is the thing that makes a demo useful at a glance: "is this the movement I think it is". Option: animate only the focused (first unticked) row. I have not tested which the user prefers.
