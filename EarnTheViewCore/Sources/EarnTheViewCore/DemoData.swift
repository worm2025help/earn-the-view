import Foundation

/// Sample data for screenshots and previews (`-ETVDemo YES`). Never touches a store: it is built in memory.
public enum DemoData {
    /// Plan starts on `start` (default Monday 2026-12-21); two weeks of lift history, a few ticks today, a check-in.
    public static func make(today: Day, start: Day? = nil) -> AppData {
        let start = start ?? today.monday
        var d = AppData()
        d.apply(.setStart(start), today: today)
        d.apply(.setBodyweight(82), today: today)
        // History the Monday before: a lift log that earns the "add 5 lb" hint.
        // Two easy sessions in a row on the press earns "add 5 lb"; the others just show "Last time".
        for back in [14, 7] {
            let prev = start.adding(days: -back)
            for (lift, w) in [("b1push", 45.0), ("b1pull", 80.0), ("b1squat", 35.0), ("h1", 95.0)] {
                d.apply(.setLiftWeight(lift: lift, weight: w, day: prev), today: today)
                if lift == "b1push" { d.apply(.toggleLiftEasy(lift: lift, day: prev), today: today) }
            }
        }
        d.apply(.setLiftWeight(lift: "b1push", weight: 45, day: today), today: today)
        // Ticks today (warm-up, hinge, press) and the daily ten-minute session.
        for k in ["gym:wu", "gym:a1", "gym:a2"] { d.apply(.toggleTick(key: k, day: today), today: today) }
        d.apply(.toggleAll(sessionId: "ten", day: today), today: today)
        d.apply(.setBackLight("g", day: today), today: today)
        // This week's check-in ratings.
        for (i, q) in Content.checkInQuestions.enumerated() {
            d.apply(.rate(question: q.key, value: [4, 3, 4, 5, 3][i % 5], viewing: today), today: today)
        }
        return d
    }

    /// Ticks whatever is still open in today's morning sessions, so the day-complete card shows (`-ETVDayDone`).
    public static func completingDay(_ data: AppData, today: Day) -> AppData {
        var d = data
        for s in PlanEngine(data: d, today: today).plan(for: today).morning {
            for it in s.items where !d.dayDoc(today).isTicked(s.id + ":" + it.id) {
                d.apply(.toggleTick(key: s.id + ":" + it.id, day: today), today: today)
            }
        }
        return d
    }

    /// `make`, plus a plan that started `start` and has run until `today`: weekly check-ins (with one missed week) and
    /// Monday lift logs, so the check-in charts and the 12-week map have something to draw (`-ETVStart`).
    public static func withHistory(today: Day, start: Day) -> AppData {
        var d = make(today: today, start: start)
        let e = PlanEngine(data: d, today: today)
        let last = e.week(of: today)
        guard last >= 2 else { return d }
        let ratings: [String: [Int]] = ["en": [3, 4, 3, 2, 3, 4, 4, 5, 4, 4, 5, 5], "sl": [3, 3, 2, 2, 3, 3, 4, 4, 3, 4, 4, 4],
                                        "bk": [3, 3, 4, 4, 4, 3, 4, 4, 5, 4, 5, 5], "mo": [4, 4, 5, 4, 4, 5, 5, 4, 5, 5, 5, 5],
                                        "hk": [4, 3, 4, 4, 3, 4, 4, 4, 5, 4, 4, 5], "lf": [3, 3, 3, 4, 4, 4, 4, 5, 4, 5, 5, 5]]
        for w in 1..<min(last, 13) where w != 6 {             // week 6 was skipped: the charts show the gap
            let mon = e.mondayOfWeek(w)
            for q in Content.checkInQuestions { if let v = ratings[q.key]?[w - 1] { d.apply(.rate(question: q.key, value: v, viewing: mon), today: today) } }
            let b = e.params(week: w).block
            let base: [String: Double] = ["push": 45, "pull": 80, "squat": 35, "carry": 40]
            for (lift, w0) in base {
                let weight = w0 + 5 * Double((w - 1) / 2) - (b > 1 ? 10 : 0)
                d.apply(.setLiftWeight(lift: "b\(b)\(lift)", weight: weight, day: mon), today: today)
            }
            d.apply(.setLiftWeight(lift: "h1", weight: 95 + 10 * Double(min(w, 6) - 1), day: mon), today: today)
            for i in 0..<7 where i != 3 {                     // most of each week ticked, Thursdays missed
                let day = mon.adding(days: i)
                let pl = e.plan(for: day)
                for s in pl.morning + pl.evening { for it in s.items { d.apply(.toggleTick(key: s.id + ":" + it.id, day: day), today: today) } }
            }
        }
        return d
    }
}
