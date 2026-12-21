import Foundation

/// The plan engine: a faithful port of the web app's plan logic (`weekOf`, `P`, `runFor`, `plan`, the session
/// builders, swaps, counts). Value type; build one from the saved data and "today" and ask it questions.
public struct PlanEngine: Hashable, Sendable {
    public let config: Config
    public let data: AppData
    public let today: Day

    public init(data: AppData, today: Day) {
        self.data = data
        self.today = today
        self.config = Config(settings: data.settings, today: today)
    }

    // MARK: weeks

    /// `weekOf`: 0 before Week 1, otherwise 1… (not capped).
    public func week(of s: Day) -> Int {
        if s.daysSinceEpoch < config.start.daysSinceEpoch { return 0 }
        return (s.daysSinceEpoch - config.start.monday.daysSinceEpoch) / 7 + 1
    }
    /// `weekMon`: the Monday of plan week `w`.
    public func mondayOfWeek(_ w: Int) -> Day { config.start.monday.adding(days: (w - 1) * 7) }

    /// Hike weekday for the weekend containing `s`: 0 (Sunday) or 6 (Saturday).
    public func hikeWeekday(for s: Day) -> Int {
        let o = config.hikeOverrides[s.monday.iso]
        let h = (o != nil && !o!.isEmpty) ? o! : config.hike
        return h == "sun" ? 0 : 6
    }

    /// `runBack`: how many weeks the run table is held back at week `w`.
    public func runBack(_ w: Int) -> Int {
        let wm = mondayOfWeek(w).iso
        return config.runAdjustments.filter { jsLessOrEqual($0.from, wm) }.reduce(0) { $0 + $1.delta }
    }

    // MARK: units

    var bodyweightLb: Double { config.bodyweightUnit == "kg" ? config.bodyweight / 0.4536 : config.bodyweight }
    /// `W(lb)`: a weight in the user's unit.
    public func weight(_ lb: Double) -> String { config.isKg ? "\(jsNum(jsRound(lb * 0.4536))) kg" : "\(jsNum(lb)) lb" }
    func weightRange(_ x: Double, _ y: Double) -> String {
        config.isKg ? "\(jsNum(jsRound(x * 0.4536)))–\(jsNum(jsRound(y * 0.4536))) kg" : "\(jsNum(x))–\(jsNum(y)) lb"
    }
    /// The smallest plate jump: "2.5 kg" or "5 lb".
    public var progressionStep: String { config.isKg ? "2.5 kg" : "5 lb" }

    // MARK: week parameters

    /// `P(w)`.
    public func params(week w: Int) -> WeekParams {
        let X = min(w, 13)
        let b = X <= 4 ? 1 : X <= 8 ? 2 : 3
        let sched = [4, 8, 12].contains(X)
        let forced = config.easyWeeks.contains(mondayOfWeek(w).iso)
        let easy = sched || forced
        let thu = ThursdayPlan(reps: !easy ? 4 : b == 1 ? 3 : 2, hardSeconds: b == 1 ? 180 : 240, restSeconds: b == 1 ? 120 : 180,
                               machine: Content.blocks[b - 1].machine, note: X == 11 ? "Try 5 × 4 once this week." : "")
        let vests = [0, 20, 20, 20, 20, 25, 25, 25, 20, 30, 30, 30, 25, 30]
        let vest = vests[max(0, X)]
        let vmin = X == 4 ? "30 min" : "30–40 min"
        let vnote = (X >= 9 && X <= 11) ? "\(weight(35)) if \(weight(30)) feels easy" : X == 13 ? weightRange(30, 35) : ""
        let hike: String
        if X <= 3 { hike = "1–2 h, no pack weight" }
        else if X == 4 { hike = "1–2 h, as planned" }
        else if X <= 7 { hike = "1–3 h, with a \(config.isKg ? "4.5–7 kg" : "10–15 lb") daypack (water, layers, snacks)" }
        else if X == 8 { hike = "As planned, with the daypack" }
        else if X <= 11 { hike = "2–3 h with the pack. One back-to-back weekend this block." }
        else if X == 12 { hike = "2–3 h with the pack. Do the Trip-ready check." }
        else { hike = "Keep the pack. Plan a back-to-back “Trip simulation” weekend." }
        return WeekParams(week: w, effectiveWeek: X, block: b, isEasy: easy, isScheduledEasy: sched, isForcedEasy: forced,
                          thursday: thu, vestLb: vest, vestDuration: vmin, vestNote: vnote, hikeText: hike)
    }

    /// `runFor(w)`.
    public func runPrescription(week w: Int) -> RunPrescription {
        let r = max(1, min(13, min(w, 13) - runBack(w)))
        let x = Content.runTable[r - 1]
        if x.reps == 0 {
            let txt: String, tot: String
            if let hi = x.maxMinutes { txt = "\(jsNum(x.minutes))–\(jsNum(hi)) min continuous"; tot = "\(jsNum(x.minutes))–\(jsNum(hi)) min" }
            else { txt = "\(jsNum(x.minutes)) min continuous"; tot = "\(jsNum(x.minutes)) min" }
            return RunPrescription(tableRow: r, text: txt, total: tot,
                                   phases: [Phase(name: "Run, continuous, easy", seconds: Int(x.minutes * 60), kind: "run")], isContinuous: true)
        }
        var ph: [Phase] = []
        for i in 1...x.reps {
            ph.append(Phase(name: "Run \(i) of \(x.reps)", seconds: Int(x.minutes * 60), kind: "run"))
            ph.append(Phase(name: "Walk \(i) of \(x.reps)", seconds: 60, kind: "walk"))
        }
        return RunPrescription(tableRow: r, text: "\(x.reps) × (\(fraction(x.minutes)) min run / 1 min walk)",
                               total: "\(jsNum(Double(x.reps) * (x.minutes + 1))) min", phases: ph, isContinuous: false)
    }

    /// `fm`: 5.5 prints as "5½".
    func fraction(_ x: Double) -> String { x == 5.5 ? "5½" : jsNum(x) }

    /// `ivPh([reps, hard, rest])`.
    public static func intervalPhases(_ spec: [Int]) -> [Phase] {
        let reps = spec[0], hard = spec[1], rest = spec[2]
        var ph: [Phase] = []
        if reps >= 1 {
            for i in 1...reps {
                ph.append(Phase(name: "Hard \(i) of \(reps)", seconds: hard, kind: "hard"))
                if i < reps { ph.append(Phase(name: "Easy \(i) of \(reps - 1)", seconds: rest, kind: "easy")) }
            }
        }
        return ph
    }

    // MARK: plan

    /// `plan(s)`: the morning and evening sessions for a date.
    public func plan(for s: Day) -> DayPlan {
        let w = week(of: s), d = s.weekday
        if w == 0 { return DayPlan(week: 0, isPreStart: true, params: nil, morning: [tenSession()], evening: []) }
        let p = params(week: w)
        var am: [Session] = [], pm: [Session] = []
        let hd = hikeWeekday(for: s)
        if (d == 0 || d == 6) && d == hd { am.append(hikeSession(p)) }
        else {
            am.append(tenSession())
            if d == 1 || d == 3 || d == 5 { am.append(gymSession(p, d)) }
            else if d == 4 { am.append(thursdaySession(p)) }
            else { am.append(runSession(p, d)) }
        }
        if d == 1 || d == 3 { pm.append(vestSession(p)) }
        if d == 2 || d == 5 { pm.append(yogaSession(s, d)) }
        return DayPlan(week: w, isPreStart: false, params: p, morning: am, evening: pm)
    }

    func swapGroup(_ id: String) -> SwapGroup? { Content.swapGroups.first { $0.id == id } }

    private func session(_ id: String, title: String, sub: String, mins: String, line: String? = nil, why: String? = nil, foot: String? = nil,
                         tickAll: Bool = false, swaps: String? = nil, rest: Bool = false, back: Bool = false, shin: Bool = false,
                         pick: Bool = false, items: [PlanItem]) -> Session {
        let g = swaps.flatMap(swapGroup)
        return Session(id: id, title: title, sub: sub, mins: mins, line: line, why: why, foot: foot, tickAll: tickAll,
                       swapGroup: swaps, swapOptions: g?.options, swapWhy: g?.why, hasRestTimer: rest, hasBackCheck: back,
                       hasShinCheck: shin, hasHikePicker: pick, items: items)
    }
    private func item(_ id: String, label: String? = nil, _ name: String, dose: String, cue: String? = nil, why: String? = nil,
                      t: Int? = nil, hold: Bool = false, v: [String]? = nil, lift: String? = nil, ph: [Phase]? = nil,
                      steps: [Step]? = nil, link: String? = nil) -> PlanItem {
        PlanItem(id: id, label: label, name: name, dose: dose, cue: cue, why: why, timerSeconds: t, hold: hold, demos: v,
                 lift: lift, phases: ph, steps: steps, link: link)
    }

    // MARK: session builders

    func tenSession() -> Session {
        let P_ = config.longHoldPyramid ? "6, 4, 2" : "5, 3, 1"
        let items = Content.morningExercises.map { e in
            item(e.id, e.name, dose: e.dose.replacingOccurrences(of: "{P}", with: P_), cue: e.cue, why: e.why, t: e.timerSeconds, hold: e.isHold, v: [e.demo])
        }
        return session("ten", title: "The 10", sub: "Same spot, same time, same order", mins: "10–15 min",
            why: "Habits form fastest when the same behaviour follows the same cue in the same place. The 10 is the one session that happens every day, whatever else goes wrong. It’s the floor, not the ceiling.",
            foot: "To progress: add a rep to each hold (6, 4, 2) rather than holding longer. Weekly form check: <a href=\"\(Content.followAlongVideos[0].url)\" target=\"_blank\" rel=\"noopener\">McGill Big 3 follow-along</a>.",
            tickAll: true, items: items)
    }

    func gymSession(_ p: WeekParams, _ d: Int) -> Session {
        let hs = max(1, min(config.hingeStage, 4)), hk = min(hs, 3)
        let L = Content.blocks[p.block - 1].lifts
        let sch = p.isEasy ? "1 × 5" : d == 3 ? "5-3-2" : "2 × 5"
        let hv = d == 1 && !p.isEasy
        let hd = "3 × 6–8, 1–2 reps left"
        let schTxt = p.isEasy ? "1 × 5, no finisher" : d == 3 ? "5-3-2: three sets climbing in weight; the 2 is the heaviest, still crisp" : "2 × 5"
        let hinge = Content.hingeStages[hs - 1]
        let blockName = Content.blocks[p.block - 1].name
        var items: [PlanItem] = []
        items.append(item("wu", "Warm-up", dose: "6 min",
            cue: "3 min easy on the rower or bike, then 5 dowel hinges, 5 goblet squats and 5 push-ups." + (p.effectiveWeek == 1 ? " This week add hinge Stage 0: dowel hinge × 10 and glute bridge × 12. The dowel stays on your head, upper back and tailbone." : ""),
            why: "It raises your temperature first and rehearses the hinge with a dowel before any load touches your back.",
            t: 180, v: ["rower", "dowelhinge", "goblet", "pushup"] + (p.effectiveWeek == 1 ? ["bridge"] : [])))
        items.append(item("a1", label: "A1", hinge.name, dose: sch,
            cue: hinge.cue + (hk == 3 ? " Target ≈ \(weight(jsRound(bodyweightLb / 5) * 5)) × 5." : ""),
            why: "The trap bar keeps the weight close, which cut peak lower-back loading by roughly 10–18% at moderate weights in a biomechanics study. Hinging gradually rebuilds a back that avoiding it leaves weaker.",
            v: hs == 4 ? ["tbdl", "rdl"] : ["tbdl"], lift: "h\(hk)"))
        items.append(item("a2", label: "A2", L.push, dose: hv ? hd : sch, v: L.pushDemos, lift: "b\(p.block)push"))
        var pullCue: [String] = []
        if p.block == 3 { pullCue.append("Weighted pull-ups: the vest, 5 lb at a time. Log the added weight.") }
        if hv && L.pull.hasPrefix("Pull-ups") { pullCue.append("Fewer than 6 with 1–2 left? Use more band help or the lat pulldown.") }
        items.append(item("b1", label: "B1", L.pull, dose: hv ? hd : sch, cue: pullCue.isEmpty ? nil : pullCue.joined(separator: " "), v: L.pullDemos, lift: "b\(p.block)pull"))
        items.append(item("b2", label: "B2", L.squat, dose: hv ? hd : sch, v: L.squatDemos, lift: "b\(p.block)squat"))
        items.append(item("c", label: "C", L.carry, dose: p.isEasy ? "One set" : L.carryDose,
            why: "Carries build grip and posture and train your trunk to resist bending, like a moving plank.", v: L.carryDemos, lift: "b\(p.block)carry"))
        if hs == 4 {
            items.append(item("rdl", "RDL to blocks (Stage 4, optional)", dose: "1 × 8, light dumbbells",
                cue: "Lower only to blocks or just below the knee. Add range over the weeks while pain stays at 0–2/10.", v: ["rdl"]))
        }
        if !p.isEasy {
            items.append(item("fin", "Finisher: " + L.finisher, dose: "2 rounds of 10–12, close to failure", cue: "This is the fun part.",
                why: "Close to failure is where muscle growth responds, small muscles tolerate it well, and you enjoy it.", v: L.finisherDemos))
        }
        items.append(item("cd", "Cooldown", dose: "3 min", cue: "Dead hang 30–45 s, then a couch stretch for 30 s per side.",
            why: "The dead hang trains grip, one of the strongest markers of health. The couch stretch undoes some of the day’s sitting.", t: 45, v: ["hang", "couch"]))
        let step = progressionStep
        return session("gym", title: hv ? "Gym: Heavy Monday" : "Gym: Easy Strength",
            sub: hv ? "Press, pull and squat 3 × 6–8 · deadlift 2 × 5 · Block \(p.block): \(blockName)" : "\(schTxt) · Block \(p.block): \(blockName)",
            mins: hv ? "about 42 min" : "about 36 min",
            line: hv ? "Same five lifts, same order, in pairs with 60–90 s rest. Press, pull and squat: 3 sets of 6–8 with your working weight, each set ending with 1–2 good reps left. When all three sets hit 8, add \(step). The deadlift stays 2 × 5 with 4 or more reps left. Tripwire morning (resting HR up 5+ or under 6 h sleep)? Do it all as 2 × 5, like Friday."
                : "Same five lifts, same order, in pairs with 60–90 s rest. Start at a weight you could lift about 10 times. After two sessions that feel too easy, add \(step). Every set ends with 4 or more good reps left.",
            why: hv ? "Monday is your one heavy lifting day: sets that end 1–2 reps short build muscle as well as strength. Wednesday and Friday stay easy, so lifting never sits hard next to Thursday or the hike."
                : "Strength gains don’t depend on going to failure, and grinding costs recovery, enjoyment and form. The same lifts remove every decision; pairs fit 10 working sets into 22 minutes.",
            swaps: "gym", rest: true, back: true, items: items)
    }

    func runSession(_ p: WeekParams, _ d: Int) -> Session {
        let R = runPrescription(week: p.week)
        let we = d == 0 || d == 6
        let ext = min(p.week, 13) != R.tableRow
        let items = [
            item("wu", "Warm-up", dose: "4 min", cue: "Brisk walk, 10 leg swings per side, 10 ankle rocks.", t: 240, v: ["legswing", "anklerock"]),
            item("rw", R.text, dose: R.total + (R.isContinuous ? "" : " total"), cue: "Cleared park paths, or the gym treadmill at 1% incline when it’s icy.",
                 why: "In 5,205 runners, runs 10–30% longer than their longest in the previous month were linked to a 64% higher rate of overuse injury. The table never lets one session jump much past your recent longest.", ph: R.phases),
            item("sh", "Shins and calves", dose: "7 min",
                 cue: "Straight-knee calf raises 2 × 15 with a 3 s lowering · bent-knee calf raises 2 × 15 · tibialis raises against a wall 2 × 15 · 20 m on your toes, then 20 m on your heels.",
                 why: "It builds the endurance that athletes with shin splints tend to lack, and the slow lowering loads the tissue the way landing does.", v: ["calfraise", "soleus", "tibraise", "toeheel"])]
        return session("run", title: "Run/walk", sub: "Run table week \(R.tableRow)\(ext ? " (held back)" : "")", mins: "about 40 min",
            line: "Talk-test pace: full sentences, roughly 110–145 bpm. Never run on back-to-back days." + (p.effectiveWeek >= 13 ? " From here: no single run more than about 10% longer than your longest in the previous 30 days." : ""),
            why: "Run/walk lets your time on your feet grow while each running bout stays short enough for your shins. Your engine adapts in weeks; your shins take months.",
            swaps: we ? "runw" : "run", shin: true, items: items)
    }

    func thursdaySession(_ p: WeekParams) -> Session {
        let t = p.thursday
        let blk = Content.blocks[p.block - 1]
        let sp = [t.reps, t.hardSeconds, t.restSeconds]
        let wuTail = p.block == 2 ? ", then 3 × 3 broad jumps, landing quietly." : p.block == 3 ? ", then 2 × 4 lateral bounds per side." : "."
        let items = [
            item("wu", "Warm-up", dose: "8 min", cue: "5 min easy on the \(t.machine), then 3 × 10 two-hand kettlebell swings" + wuTail,
                 why: "Swings rehearse a fast hinge with no impact. The jumps and bounds add a small, carefully dosed amount of power work.", t: 300,
                 v: blk.machineDemos + ["kbswing"] + (p.block == 2 ? ["broadjump"] : p.block == 3 ? ["latbound"] : [])),
            item("iv", "\(t.reps) × \(t.hardSeconds / 60) min hard, \(t.restSeconds / 60) min easy between", dose: t.machine, cue: t.note,
                 v: blk.machineDemos, ph: PlanEngine.intervalPhases(sp)),
            item("cd", "Cooldown", dose: "3 min", cue: "Easy, then 1 minute of nasal breathing.", t: 180)]
        return session("thu", title: "Intervals: the hard day", sub: "Block \(p.block) · \(t.machine)", mins: "about 30–36 min",
            line: "Hard means a few words at a time: RPE 8–9, roughly 158–177 bpm. Never move this session next to the hike day.",
            why: "Four hard intervals of about four minutes raised VO2 max by 7.2% in eight weeks in the Norwegian study, while easy and threshold training didn’t. One hard cardio day a week is enough; the rest of your cardio stays easy.",
            foot: "Tripwire: resting heart rate 5+ bpm above normal two mornings in a row, or under 6 hours’ sleep? Use “Easy instead”.",
            swaps: "thu", items: items)
    }

    func hikeSession(_ p: WeekParams) -> Session {
        let items = [
            item("pre", "Pre-hike flow", dose: "6–8 min", why: "A warm-up raises muscle temperature, rehearses the movements and brings your heart rate up gradually, which matters most when you step out of a warm car into the cold. The slow start is the step people skip.",
                 steps: Content.preHikeFlow.map { Step(text: $0.text, demos: $0.demos) }),
            item("hk", "The hike", dose: p.hikeText, cue: "Microspikes on packed or icy trails; poles help. Start a little cold. Water, snacks and a headlamp on short days."),
            item("post", "After the hike", dose: "5 min", why: "It marks the end of the hike and targets what tightens on a long walk: calves, hip flexors and lower back.",
                 steps: Content.postHikeFlow.map { Step(text: $0.text, demos: $0.demos) })]
        return session("hike", title: "Hike day", sub: "With a partner", mins: "1–3 h",
            why: "The hike is your most specific training for the trip: hours on your feet, uphill and downhill, on uneven ground. Descents count: one bout of downhill work protects your legs from soreness for weeks.",
            swaps: "hike", pick: true, items: items)
    }

    func vestSession(_ p: WeekParams) -> Session {
        let pct = jsNum(jsRound(Double(p.vestLb) / bodyweightLb * 100))
        let it = item("vw", "Vest walk, \(weight(Double(p.vestLb)))", dose: p.vestDuration + (p.vestNote.isEmpty ? "" : " · \(p.vestNote)"),
            cue: "You wear the vest; she doesn’t. Stand tall and take short steps.",
            why: "Walking is your main back treatment: in the WalkBack trial, a progressive walking program nearly doubled the time to the next flare-up. The vest (about \(pct)% of your bodyweight) turns her conversational pace into training for you, without the impact of running.")
        return session("vest", title: "Vest walk with a partner", sub: "\(weight(Double(p.vestLb))) · \(p.vestDuration)", mins: p.vestDuration, swaps: "vest", items: [it])
    }

    func yogaSession(_ s: Day, _ d: Int) -> Session {
        let key = "yoga:yg"
        let done = data.documents.keys.filter { k in
            k.hasPrefix("d") && jsLess(String(k.dropFirst()), s.iso) && (data.documents[k]?["t"]?[key]?.isTruthy ?? false)
        }.count
        let v = Content.yogaVideos[done % 4]
        let it = item("yg", v.title, dose: "15–20 min, follow along", why: "Mobility and time together with no decisions: the next video on the list, every time.", link: v.url)
        return session("yoga", title: d == 5 ? "Yoga video, or an easy walk" : "Yoga video together", sub: "Video \(done % 4 + 1) of 4 on the list",
                       mins: "15–20 min", swaps: d == 5 ? "yogaf" : "yoga", items: [it])
    }
}
