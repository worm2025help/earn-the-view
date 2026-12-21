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
}
