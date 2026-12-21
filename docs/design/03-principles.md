# Earn the View: Phase 3, Design principles

Seven principles, each specific to this app: a fixed 12-week plan, a lifter with a sensitive back, a phone in a gym bag or on a rack, a watch on the wrist. Each states the rule, then the tradeoff it settles so later arguments can be decided by pointing here.

**1. The tick is the app.**
Everything on the Today screen either is a tick or helps you decide whether to tick. Lifting a weight, finishing a hold, finishing a run: one tap, always in the same place on the right edge, same size on every row.
*Settles:* completeness vs speed. The weight box, the demo, the cue and the swap are all one step further from the tick than the tick is from your thumb; nothing is removed, but nothing sits between you and a tick.

**2. Same as last time costs nothing.**
The common case is the free case: ticking a lift confirms last session's weight, and a change is one stepped tap (±5 lb or ±2.5 kg), not a keyboard. Typing an exact number exists but is the rare path.
*Settles:* flexibility vs speed in weight entry. We choose a stepper over a keypad because the plan moves in fixed jumps; the cost is that an odd weight takes three taps.

**3. The timer comes to you and never covers what you need next.**
Rest starts itself when the second lift of a pair is ticked. While it runs it is a compact dock plus a Lock Screen and wrist presence, never a panel over the next exercise. Editing a weight never touches it.
*Settles:* visibility vs intrusion. A running timer must be unmissable (digits, haptic at zero) yet leave the next lift visible; that is why it is a 72 pt dock and not a 290 pt sheet.

**4. Fixed order, finite session.**
The user's focus drops after 35-40 minutes. The screen always shows what is next and how much is left in the session, and the finish line is a real moment: the last tick ends the session with one calm summary and a stop signal.
*Settles:* flexibility vs structure. The app never offers "add an exercise" or a free-form log; it is a plan follower, and it earns trust by being finite.

**5. Say it once, say it plain, and keep the rules in sight.**
One fact lives in one place (no 71% bar plus "12 of 17" plus a 9/9 ring). No tracked capitals, no dot-joined meta strings, sentence case, verbs on buttons. Tough-love copy stays as written; "push through pain" never appears; the pain and shin lights and the red-flag card are always one tap away and are visible in the flow of the session, not buried in More.
*Settles:* brevity vs safety. Safety text is allowed to be the longest block on screen, because it is the only text allowed to be.

**6. Built for arm's length, in bad light, dark by default.**
Numerals are the biggest thing on any row (weights, doses, countdowns), body text starts at 17 pt, targets start at 44 pt (56 pt for the tick), and the dark theme is the primary design, not an inversion of the light one. Colour is a second cue: every state also has a shape, a glyph or a word.
*Settles:* density vs legibility. We accept fewer rows per screen, and more scrolling, in exchange for being readable between sets.

**7. One brand, three native bodies.**
Spruce, trail red, the ridge, Barlow: identical everywhere. Containers are native: a tab bar and sheets on iPhone, a crown and a single big button on the Watch, a sidebar, toolbar and keyboard on the Mac. Where Apple's system gives a better answer (Liquid Glass bars, Live Activity chrome, Dynamic Type) we take it and spend the brand on content.
*Settles:* identity vs platform feel. The brand lives in colour, type, the ridge and copy; never in custom navigation or fake system controls.

## How to use these

| If you are debating… | Decide by |
|---|---|
| Adding a field to a row | 1, then 6 (does it delay the tick? is it readable at 17 pt?) |
| A confirmation dialog | 1 and 4 (only for destructive data actions) |
| A new celebratory animation | 4 and 5 (finish line once; no confetti per tick) |
| A smaller font to fit more | 6 |
| A custom control vs a system one | 7 |

## Decisions & open questions (the 3 I am least sure about)

1. **Principle 2's stepper over a keypad.** It fits a plan with 5 lb jumps, but I have not seen the user's actual weight history. If the user uses micro-plates (2.5 lb) or dumbbells in 2.5 lb jumps, the stepper must expose a finer step, and the "rare path" is no longer rare.
2. **Principle 4's "the last tick ends the session".** It solves Phase 1's "forgot to end the session", but the app has no session start/end in the data (only ticks), so "ends" is a UI moment, not a record. If the user wants a duration, that is a new feature (see 09).
3. **Principle 6's dark-by-default.** The brief says dark is "likely" the gym default. I recommend following the system setting and offering an Appearance override; defaulting to dark regardless of the system would be more opinionated than HIG likes. I am not certain which the user prefers.
