# Earn the View: Phase 1, Competitive Teardown

Date written: 2026-12-20. Reference apps: **Hevy**, **Strong**, **MacroFactor** (nutrition app) and **MacroFactor Workouts** (separate app, launched Jan 2026).

## 0. Read this first: evidence quality

- `WebFetch` was blocked in this session (hosts such as `www.hevyapp.com`, `apps.apple.com` did not resolve). I could not open any page directly. Everything sourced below comes from **`WebSearch` result summaries** (snippets of official pages, App Store listings, help centres, blogs). No screenshots were seen, and Reddit/YouTube pages were not indexed or reachable.
- Tags used throughout:
  - **[S#]** = supported by a search snippet from source #, see Sources.
  - **(uncertain)** = from my prior knowledge of the apps, or a single weak or conflicting source. Treat as a hypothesis to verify in the live app.
  - **(approx.)** = my estimate. I did not measure anything, so every hex value, row height and radius below is from memory of the apps, not from pixels. Re-measure from screenshots before using any of them as a spec.
- Quotes from users are paraphrased from search summaries, not verbatim from threads I read.
- Sections 1.x on visual language, typography and density are therefore the **weakest** in this document. The logging-loop, rest-timer, set-type and data sections are better supported for MacroFactor Workouts (official help) and Hevy (Live Activity page) than for Strong.

---

## 1. Hevy

### 1.1 Visual language
- Dark-first, with a light mode available (uncertain). Near-black background (approx. `#0B0B0D`), slightly lifted card surface (approx. `#1A1B1F`), blue primary accent (approx. `#2D7BF7`) (uncertain, from memory). Colour for meaning: blue for completed set and primary actions, a gold/amber for PR (uncertain), red for destructive. Muscle diagram highlights trained areas in blue [S11].
- Icon style: simple line/glyph icons in a standard tab bar (uncertain). Flat, rounded cards with modest radii (approx. 12 to 16 pt), very little shadow (uncertain).
- Hevy's own October 2026 update lists a "refreshed design" as coming [S12], so details above may already be stale.

### 1.2 Typography
- System-like sans (SF Pro on iOS) (uncertain). Large bold workout title, small grey column headers (SET / PREVIOUS / KG / REPS) above the set table, bold numerals in inputs (uncertain). No source on monospaced digits.

### 1.3 Layout and density
- Workout screen is an exercise-by-exercise **vertical list of set tables** [S4 catalogues "workout editor with set tables and rest timer modals"]. Each set row has columns: set number/type, previous performance, weight, reps, check box (uncertain; consistent with the Live Activity page showing "previous performance on that set" [S9]). Row height approx. 44 to 48 pt (uncertain). Several sets for several exercises visible on one screen.
- July 2026 update: "many small changes" to mid-workout logging and exercise navigation, reworked navigation natively, refined flows and animations [S1]. October 2026: a **new keyboard** that makes logging sets easier, rolling out over following weeks [S2].
- Planned: single vs double weights logging, i.e. per-side vs total for dumbbells [S1].

### 1.4 Core logging loop
| Step | Taps (approx., from memory unless tagged) |
|---|---|
| Start from routine | 1 to 2 (open routine, Start) |
| Log a set with previous values pre-filled | **1** (tick the check). Previous values are shown beside the inputs [S9] |
| Change weight | tap field, keyboard (custom keyboard since Oct 2026 [S2]), type, next: about 2 to 3 |
| Mark done | tap check; this triggers the rest timer [S9] |
| Add set | 1 ("+ Add Set") (uncertain) |
| Set types | Warm-up, Normal, Drop, Failure, via tapping the set number (uncertain) [S10 unofficial mirror lists Warmup/Normal/Drop/Failure and Supersets] |
| Supersets | Supported [S10] |
| Swap exercise | Replace via exercise menu: about 2 to 3 taps (uncertain) |
| Finish | Finish, confirm, summary: about 2 to 3 (uncertain) |

### 1.5 Rest timer
- Starts when a set is marked complete [S9]. Per-exercise customisable automatic timers [S10]. Appears in the **Live Activity** (Lock Screen); adjustable in **15 s steps**, skippable, and **sets can be marked complete from the widget** with the phone locked or in another app [S9]. Live Activity also shows current exercise, next set, and previous performance on that set [S9]. One third-party page claims Hevy has no Live Activity [S13], which conflicts with Hevy's own page; I trust the official page [S9].
- Dynamic Island: not confirmed from an official source [S10 mirror only] (uncertain).

### 1.6 Feedback and delight
- Live PR notification during a session [S11]. Shareable cards: single workout (duration, volume, sets), a single PR or exercise, monthly summary with calendar, consistency, PRs, muscle distribution [S11]. Share to Instagram Stories [S11 and Meta case study]. Streak counts **consecutive weeks** with at least one session, not days [S11].

### 1.7 Data and progress
- Muscle-distribution chart and sets-per-muscle per week [S11]. Per-exercise charts (volume, estimated 1RM, best set) (uncertain). Details of axes and smoothing not verified.

### 1.8 Apple Watch
- Routines sync to the watch, live sync of the workout with the phone, set tracking, complications [S5]. Digital Crown input and on-watch rest timer: **not confirmed** [S5]. Hevy's own comparison page says both Hevy and Strong vibrate on rest end (vendor marketing) [S3].

### 1.9 Mac / iPad / web
- Web app for planning and analytics (uncertain). iPad support (uncertain). Android and Wear OS apps exist; Wear OS logs sets from the watch [S6].

### 1.10 Praise and complaints
- Praise: App Store reviewers call it "incredibly easy to use", "effortless" tracking, attractive and user-friendly [S12 snippet]; third-party summaries cite social features and breadth of tracking [S12]. Product head says the team reads Reddit and in-app feedback and that updates "came directly from you" [S1, S2].
- Complaints: I found **no** verified Hevy UI complaint threads. Widely reported, from memory (uncertain): pushy Pro upsell, social feed noise, free-routine cap, notes UX.

---

## 2. Strong

### 2.1 Visual language
- Minimal, utilitarian. Dark and light mode (uncertain). Mostly black/white/grey with a blue accent (uncertain, approx. `#2F80ED`), and few decorative elements. Reviewers describe it as "bare-bones but functional, no flashy extras" [S7].
- Flat, tight table rows, standard iOS list styling (uncertain).

### 2.2 Typography
- System font, small column headers, numeric inputs in table cells (uncertain). No source on tabular figures.

### 2.3 Layout and density
- Table-per-exercise, many sets visible at once; very dense (uncertain). Users call the UI "simple and easy to use" [S7].

### 2.4 Core logging loop
| Step | Notes |
|---|---|
| Start | Pick template, Start (1 to 2 taps) (uncertain) |
| Log set | Enter weight and reps then tick; previous column pre-fills (uncertain) |
| Set tags | Warm-up, failure, drop [S7 listing] |
| Supersets / grouped exercises | Supported [S7 listing] |
| Finish | Finish button; users sometimes forget to end sessions, inflating logged duration [S7 reviews] |

### 2.5 Rest timer
- Auto countdown timer after a set [S7 listing]. Hevy's comparison claims Strong allows a custom rest time **per set** [S3, vendor claim, bias]. Release notes mention fixing Live Activity not ending on workout completion, so Live Activities exist; their rest-timer content is not confirmed [S7].

### 2.6 Feedback and delight
- Restrained. PR tracking praised by users ("PR and history tracking is brilliant") [S8]. Share/celebration details not verified (uncertain).

### 2.7 Data and progress
- Graphs for Volume and 1RM progression [S8]. Advanced statistics for PRs, 1RM, total weight lifted; tier boundary unclear [S8].

### 2.8 Apple Watch
- Standalone watch app, can log with or without phone [S8]; one review: adding an exercise on the Watch creates only one set at a time; another: sync unreliable, handoff between phone and watch not possible [S7]. Brace-AI (June 2026) calls the watch app mature [S14].

### 2.9 Mac / iPad / web
- Not confirmed (uncertain) [S8].

### 2.10 Praise and complaints
- Praise: simple, works across devices, dependable logbook for experienced lifters (rated 4.2/5 by one June 2026 review) [S7, S14].
- Complaints: Watch sync and handoff; battery drain mid-workout; free tier caps custom routines at 3; Pro seen as pricey for basic function ($4.99/mo or $29.99/yr [S8]); limited exercise library; forgotten end-of-session [S7].

---

## 3. MacroFactor (nutrition app) and MacroFactor Workouts

### 3.1 Visual language
- No source in my searches gave palette values. From memory (uncertain): nutrition app is light-and-dark, purple-led accent (the help doc names the trend line "deep purple" [S15]), calm and spacious. Developer says a revamped food logger came with "a new, improved design system for the entire app" and a "new bold, modern dashboard" [S16]; some users call recent changes unprofessional [S16 analytics aggregator] (single source, uncertain).
- Workouts app: separate app, launched Jan 2026 [S17]. Its look is not verified.

### 3.2 Typography
- Not verified. (uncertain: large numerals for headline figures, small captions.)

### 3.3 Layout and density
- Not verified for Workouts. Third-party review: the terminology (RIR, periodisation) and level of detail may overwhelm complete beginners [S17 teardown].

### 3.4 Core logging loop (Workouts), best-sourced of the three
- Enter weight and reps for each set, **tap a checkmark** to complete; an accidental log can be unchecked [S18]. Setting at *More > Feature Settings > Workouts* controls whether the rest timer starts automatically [S18].
- Set types: standard (default); **drop** (D, one set with multiple weight/rep entries grouped); **myo** (M); **failure** (F, logged as RIR 0) [S19]. RIR scale 0 to 6+, "best estimate" [S19]. Multiple gym profiles; rule-based (not generative AI) progression [S17]. Apple Health write-back announced as next major release [S17].
- Tap counts (approx.): log a pre-filled set = 1 tap; edit weight = tap field + type + done (about 3).

### 3.5 Rest timer
- Starts after completing a set [S18]. Shown on the right; tapping adds or subtracts **10 s**; restart at presets in 15 s steps up to 3 min [S18]. Sound now works on silent or while music plays [S18]. Complaint: editing a logged set's weight or reps resets the rest timer [S18, one App Store review].
- A Live Activity was added in a release; content not described [S18]. Apple Watch: reviewer says beta testing rolling out to start workouts, record lifts, manage rest from the wrist [S18] (uncertain, single third-party report).

### 3.6 Feedback and delight
- PRs and achievements highlighted [S19]. Little else verified. Brand tone is understated (uncertain).

### 3.7 Data and progress (benchmark: the nutrition app)
- **Scale weight** is drawn as a **pale line**; **weight trend** is a darker (deep purple) line produced by the algorithm [S15]. The trend is a moving average that weights recent weigh-ins more, is resilient to gaps, and uses imputation for missed weigh-ins [S15]. Recommends daily or at least 3 weigh-ins/week [S15]. Trend feeds the expenditure estimate with calorie intake [S15]. V3 expenditure algorithm detects real trends 1 to 5 days sooner than V2 while being more stable [S15].
- Design principle worth stealing: raw data stays visible but de-emphasised; the interpretation is the hero line. Axes, label format and range selectors: **not verified** (uncertain).
- Workouts: charts for volume and progress per muscle; PRs; training volume [S17, S19]. e1RM or strength-trend charts: **no source found**.

### 3.8 Apple Watch
- See 3.5 (beta, single source).

### 3.9 Mac / iPad / web
- Not verified. The nutrition app has had a web/dashboard presence (uncertain).

### 3.10 Praise and complaints
- Praise: switched from Fitbod and "don't regret it" [S17]; rest timer works well [S18].
- Complaints: cannot edit a logged set without resetting rest timer; stuck/lost workout sessions (user reports) [S18]; clean look but "difficult to navigate to do something simple" (nutrition app, one review) [S16]; a 2026 competitor blog says it feels "designed for 2021 workflows" [S16] (competitor, biased). Subscription only: $11.99/mo, $71.99/yr, no free tier [S17].

---

## 4. Comparison table

| Dimension | Hevy | Strong | MacroFactor Workouts |
|---|---|---|---|
| Default look | Dark-first, blue accent (uncertain) | Minimal, utilitarian [S7] | Calm, purple-led brand (uncertain) |
| Density | High, set tables [S4] | Very high (uncertain) | Medium (uncertain) |
| Log a pre-filled set | 1 tap | 1 tap (uncertain) | 1 tap [S18] |
| Edit weight | Custom keyboard (Oct 2026) [S2] | Numeric field (uncertain) | Field + done; edit resets timer [S18] |
| Set types | Warm-up, drop, failure [S10] | Warm-up, drop, failure [S7] | Standard, drop, myo, failure + RIR [S19] |
| Supersets | Yes [S10] | Yes [S7] | Not verified |
| Rest timer start | Auto on set done [S9] | Auto [S7] | Auto, can disable [S18] |
| Timer adjust | 15 s steps [S9] | Per-set custom (vendor claim) [S3] | +/-10 s, presets to 3 min [S18] |
| Live Activity | Yes, can complete set from it [S9] | Exists, content unverified [S7] | Added, content unverified [S18] |
| Watch | Sync, routines, complications [S5] | Standalone, sync complaints [S7, S8] | Beta reported [S18] |
| PR moment | Live PR notice, shareables [S11] | Praised tracking, restrained [S8] | PRs highlighted [S19] |
| Streak | Weekly [S11] | Not verified | Not verified |
| Charts | Muscle distribution etc. [S11] | Volume, 1RM [S8] | Volume/muscle, PRs [S19]; benchmark trend chart in nutrition app [S15] |
| Price | Free + Pro (uncertain) | Free (3 routines) / $4.99 mo [S8] | $11.99/mo, no free tier [S17] |
| Main UI complaint | None verified | Watch sync, battery [S7] | Edit resets timer, lost sessions [S18] |

---

## 5. Steal this (10 patterns, in principle)

1. **Previous value shown beside the current input** [S9] so a set is "same as last time, tick" with zero typing.
2. **One-tap completion that doubles as the timer trigger** [S9, S18].
3. **Rest timer reachable without opening the app**: Lock Screen control that adjusts (15 s steps) and completes the next item [S9].
4. **Timer with preset and +/- nudges** (10 to 15 s) instead of a free-form picker [S18].
5. **Undo for accidental completion** (tap again to uncheck) [S18].
6. **Raw vs trend, two-layer chart**: pale raw points, strong smoothed line, tolerant of gaps [S15].
7. **Weekly streak** that forgives a missed day [S11].
8. **Shareable summary card** with few numbers (duration, volume, sets) [S11].
9. **Progressive disclosure of advanced concepts** (RIR, drop/myo sets hidden behind a tap) [S19, S17 teardown].
10. **Custom numeric keyboard** that keeps hands moving between fields [S2].

## 6. Avoid this (10 complaints)

1. Editing a logged value resets or disturbs the rest timer [S18].
2. Lost or "stuck" sessions [S18].
3. Forgetting to end a session, inflating duration [S7].
4. Watch and phone sync unreliability, no handoff [S7, S8].
5. Watch adding one set at a time (slow setup) [S7].
6. Battery drain during a workout [S7].
7. Paywalling basics (routine caps) [S7, S8].
8. Clean but hard to navigate for simple tasks [S16].
9. Jargon overload (RIR, periodisation) for newcomers [S17].
10. Redesigns that remove familiar paths (the pattern in MyFitnessPal's April 2026 backlash over its Diary tab [S20]; not a lifting app, but a relevant warning).

---

## 7. Implications for Earn the View

Earn the View is a fixed 12-week plan follower, so most of these apps' complexity (set tables, set types, 1RM charts) does not apply. Translations:

1. **Tick = the single primary interaction.** Every item (the 10, each lift, run/walk, hike) gets one large tick target; completing is 1 tap, and un-ticking is one tap too [S18]. Sizes: at least 44 pt hit area, ideally 56 pt for the main tick so a sweaty thumb works.
2. **"Previous value" becomes "working weight, shown once".** Each lift shows its single working weight beside the lift name, not a column of per-set inputs. Tap to change (one stepper in 5 lb increments).
3. **Easy-progression toggle replaces e1RM logic.** The "Felt easy" or "All 3 sets hit 8" toggle is one tap and surfaces a +5 lb hint at the next session. Present the hint as a calm line of text, never a pop-up (cf. avoid #9, #10).
4. **Rest timer follows Hevy/MacroFactor mechanics**: auto-start the 90 s rest when the first of a pair is ticked, and offer +/-15 s nudges (Hevy's 15 s step [S9]) rather than a picker. Editing a lift's weight must never touch a running timer (avoid #1).
5. **Lock Screen / Dynamic Island Live Activity** for the active session: current item, timer, and a "next" line, with a tick control, as Hevy lets you complete a set from the widget [S9]. For a distracted user this reduces phone-opening, which is the usual derailment. Needs verification that a Live Activity button is feasible on iOS 16.x (README targets iOS 16+; interactive Live Activity needs iOS 17, uncertain), so this is an **iOS version decision**.
6. **Watch: ticks and timers only.** Strong's complaints show the cost of making a Watch do setup work [S7]. Keep the Watch to: today's list, tick, start timer, haptic at end. Make the Watch the source of truth for the timer so the phone locking cannot kill it (avoid #4, #6). Sync should be last-write-wins per tick with a visible "synced" state (uncertain on implementation).
7. **Weekly, forgiving streak** (Hevy [S11]) fits a 12-week plan: show "week 4 of 12, 3 of 5 sessions done" instead of a daily streak that punishes a miss.
8. **Two-layer progress chart** (pale raw, bold trend [S15]) applies to the working weight per lift over 12 weeks, and to adherence. Only plot where the data exists: one point per session per lift. Show gaps as gaps; do not interpolate visually (MacroFactor imputes internally but I could not verify it draws imputed points).
9. **Session length is the headline.** None of the three apps shows "40 minutes budget"; Earn the View should show remaining planned minutes, not elapsed time, and auto-end the session when everything is ticked, solving the forgotten-finish problem [S7].
10. **Calm completion moment.** Hevy and Strong lean on PRs and sharing [S11]; for this user, a short summary (items done, time, one hint) is enough. Skip social sharing for now.
11. **Progressive disclosure for the GIF demos**: collapse the demo behind the lift row (one tap to expand) so the list stays scannable, mirroring how the apps hide RIR and set types [S19].
12. **Mac role**: plan overview, 12-week map and charts, per the existing sidebar window; logging stays on iPhone/Watch.

### Would need a new feature (flagged, not assumed)
- Per-set weight/reps logging and set types (warm-up, drop, failure, RIR) as in all three apps [S7, S10, S19].
- True 1RM/e1RM charts or per-set PR detection (Strong, Hevy [S8, S11]).
- Supersets as a logged structure beyond the existing "pairs" display.
- Sharing cards and Instagram Stories export [S11].
- Apple Health write-back of sessions (MacroFactor flags it as its next release [S17]).
- Live Activity with an interactive tick, if the iOS minimum stays 16.
- Muscle-distribution charts [S11].

---

## 8. Decisions & open questions (conclusions I am least sure about)

1. **Visual specifics (colours, radii, row heights, type) for all three apps are from memory, not measured.** Treat the "visual language" and "typography" rows as hypotheses. The structural findings (loop, timer, set types) are better supported, but still mostly from help text and listings. Recommend capturing 10 to 15 screenshots per app and re-measuring before Phase 2 sets numeric tokens.

   *Iteration 4 follow-up (4.10):* not done. Measuring the competitors' colours, radii and row heights needs their apps installed and running, which the build environment for this project does not have, so no numbers are given. The figures above stay hypotheses; the app's own tokens are measured in `10-visual-qa.md`.
2. **Whether Digital Crown input and an on-watch timer exist in Hevy/Strong/MacroFactor.** I found no confirmation either way. My Watch recommendation (ticks and timers only, Watch owns the timer) rests on Strong's reported sync problems [S7, S8], which are user reviews of unknown date.
3. **Whether MacroFactor Workouts' data visualisation matches the nutrition app's trend-line quality.** I found strong evidence for the nutrition trend (pale raw, bold trend, gap-resilient [S15]) but none for axes, labels or any strength-trend chart in Workouts. Applying the two-layer idea to a per-lift working-weight chart is my extrapolation.

---

## Sources

Fetched pages: none (WebFetch blocked). All entries are search-result summaries; dates are given where the snippet stated them.

- [S1] Hevy community update, July 2026: https://www.hevyapp.com/community-updates/july-26/
- [S2] Hevy community update, October 2026: https://www.hevyapp.com/community-updates/october-26/
- [S3] Hevy vs Strong (vendor marketing, biased): https://www.hevyapp.com/compare/strong/
- [S4] Screens Design catalogue of Hevy: https://screensdesign.com/apps/hevy-workout-tracker-gym-log/?vs=212387
- [S5] Hevy App Store listing (Watch, complications): https://apps.apple.com/il/app/id1458862350
- [S6] Android Authority Hevy review (Wear OS): https://cellphoneplans.androidauthority.com/CellPhones/Guides/hevy-app-review
- [S7] Strong App Store listing and reviews: https://apps.apple.com/app/strong/id464254577
- [S8] Strong App Store (other regional pages: 1RM and volume graphs, pricing): https://apps.apple.com/il/app/id464254577 and https://apps.apple.com/KR/app/id464254577
- [S9] Hevy Live Activity page (dated about 400 days old per the search tool): https://www.hevyapp.com/features/live-activity/
- [S10] Hevy iOS mirror listing (unofficial; set types, per-exercise rest): https://hevy-weight-lifting-tracker-ios.soft112.com/
- [S11] Hevy features: https://www.hevyapp.com/features/shareable/ , https://www.hevyapp.com/features/gym-progress/ , https://developers.facebook.com/success-stories/hevy/
- [S12] Hevy App Store reviews / OnClarity summary: https://www.onclarity.com/leaderboard/insight/hevy
- [S13] Arvo comparison (competitor, conflicts with S9): https://arvo.guru/apple-watch-app
- [S14] Brace-AI Strong review, June 2026: https://brace-ai.pages.dev/reviews/strong/ ; iTechGuides, Sept 2026: https://www.itechguides.com/products/strong/
- [S15] MacroFactor help: weight trend: https://help.macrofactorapp.com/dashboard/weight_trend/ and https://help.macrofactorapp.com/en/articles/278-weight-trend ; V3 algorithm: https://macrofactor.com/expenditure-v3/
- [S16] MacroFactor design-system and review commentary: https://screensdesign.com/apps/macrofactor-macro-tracker/?av=4287&id=47&vt=1 ; https://www.onclarity.com/leaderboard/insight/strongerbyscience ; https://nutrola.app/en/blog/is-macrofactor-still-good-2026 (competitor blog)
- [S17] MacroFactor Workouts launch and teardown: https://macrofactor.com/mm-jan-2026/ , https://macrofactor.com/workouts/ , https://apps.apple.com/us/app/6737156524 , https://screensdesign.com/showcase/macrofactor-workouts-tracker
- [S18] MacroFactor help, How to log a workout: https://help.macrofactorapp.com/en/articles/310-how-to-log-a-workout ; Feastgood review: https://feastgood.com/marofactor-workouts-review/ ; App Store reviews: https://apps.apple.com/us/app/macrofactor-workouts-tracker/id6737156524
- [S19] MacroFactor help, set types and RIR: https://help.macrofactorapp.com/en/articles/317-logging-different-types-of-sets and https://help.macrofactorapp.com/en/articles/385-what-is-rir-and-how-should-i-use-it-during-training
- [S20] MyFitnessPal redesign complaints, April 2026 (context only): https://piunikaweb.com/2026/04/24/myfitnesspal-new-update-complaints/

Count: 20 numbered source groups, about 33 distinct URLs, all from search summaries only.
