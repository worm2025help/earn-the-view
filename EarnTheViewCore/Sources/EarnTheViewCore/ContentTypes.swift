import Foundation

// Value types for the app's static text content. The data itself lives in
// Content.generated.swift (produced by Tools/gen_content.js from the web app).

/// One of the three 4-week training blocks.
public struct TrainingBlock: Hashable, Sendable, Codable {
    public var number: Int
    public var name: String
    public var theme: String
    public var month: String
    /// Thursday interval machine, e.g. "air bike or ski erg".
    public var machine: String
    public var machineDemos: [String]
    public var funThing: String
    public var lifts: BlockLifts
}

/// The five lift slots of a block (plus finisher).
public struct BlockLifts: Hashable, Sendable, Codable {
    public var push: String, pull: String, squat: String, carry: String
    public var carryDose: String, finisher: String
    public var pushDemos: [String], pullDemos: [String], squatDemos: [String], carryDemos: [String], finisherDemos: [String]
}

public struct HingeStageInfo: Hashable, Sendable, Codable { public var name: String, cue: String }
public struct HingeStageRow: Hashable, Sendable, Codable { public var stage: String, when: String, what: String, moveOn: String }

/// A row of the run/walk table. `reps == 0` means one continuous run of `minutes` (to `maxMinutes` if set).
public struct RunTableRow: Hashable, Sendable, Codable {
    public var reps: Int
    public var minutes: Double
    public var maxMinutes: Double?
}

/// One of the nine daily "10" exercises. `dose` contains the `{P}` hold-count placeholder for the Big 3 holds.
public struct MorningExercise: Hashable, Sendable, Codable {
    public var id: String, name: String, dose: String, cue: String, why: String
    public var timerSeconds: Int?
    public var isHold: Bool
    public var demo: String
}

/// A warm-up / cool-down step with its demo ids.
public struct FlowStep: Hashable, Sendable, Codable { public var text: String; public var demos: [String] }

/// A demo video link for an exercise id.
public struct VideoRef: Hashable, Sendable, Codable { public var id: String, url: String, shortName: String, title: String }
public struct YogaVideo: Hashable, Sendable, Codable { public var title: String, url: String }

/// Photo/illustration metadata for an exercise animation (the GIFs live outside this package).
public struct ExerciseMedia: Hashable, Sendable, Codable { public var id: String, isIllustration: Bool, aspectRatio: Double }
public struct DemoGroup: Hashable, Sendable, Codable { public var title: String, ids: [String] }

public struct TrafficLight: Hashable, Sendable, Codable { public var key: String, name: String, text: String }
public struct CheckInQuestion: Hashable, Sendable, Codable { public var key: String, name: String, action: String }
/// `type`: "s" seconds, "reps", "sel" toe-touch select, "yn" yes/no.
public struct BenchmarkDef: Hashable, Sendable, Codable { public var key: String, name: String, type: String, tip: String }
public struct PrepItem: Hashable, Sendable, Codable { public var text: String, why: String }
public struct Rule: Hashable, Sendable, Codable { public var title: String, text: String, chapter: Int }
public struct Excuse: Hashable, Sendable, Codable { public var quote: String, reply: String }
public struct Chapter: Hashable, Sendable, Codable { public var number: Int, title: String, bullets: [String] }
public struct FollowAlongVideo: Hashable, Sendable, Codable { public var label: String, description: String, url: String }

/// One alternative offered for a session ("Bad weather", "Busy", …).
public struct SwapOption: Hashable, Sendable, Codable {
    public var key: String
    public var label: String
    public var text: String
    /// true: the normal card stays and `text` is just a note; false: `text` replaces the card.
    public var keepsSession: Bool
    /// `[reps, hardSeconds, restSeconds]` for interval swaps.
    public var intervals: [Int]?
    public var demos: [String]?
}
public struct SwapGroup: Hashable, Sendable, Codable { public var id: String, why: String, options: [SwapOption] }

/// A structured piece of an info page (Back care, Guide). `kind` is one of
/// "lead", "hint", "subheading" (use `text`), "list" (use `items`),
/// "details" (use `summary` + `text`) or "lights" (use `lights`).
public struct PageBlock: Hashable, Sendable, Codable {
    public var kind: String
    public var text: String?
    public var summary: String?
    public var items: [PageBullet]?
    public var lights: [PageLight]?
}
public struct PageBullet: Hashable, Sendable, Codable { public var html: String, videos: [String] }
public struct PageLight: Hashable, Sendable, Codable { public var tone: String, html: String }
public struct PageCard: Hashable, Sendable, Codable { public var title: String, isRedFlag: Bool, blocks: [PageBlock] }
public struct InfoPage: Hashable, Sendable, Codable { public var kicker: String, title: String, lineHTML: String, cards: [PageCard] }

/// Every piece of static content in one Codable value (used for export and for parity checks).
public struct ContentBundle: Hashable, Sendable, Codable {
    public var blocks: [TrainingBlock], hingeStages: [HingeStageInfo], hingeRoadmap: [HingeStageRow]
    public var runTable: [RunTableRow], longestRunMinutes: [Double], morningExercises: [MorningExercise]
    public var preHikeFlow: [FlowStep], postHikeFlow: [FlowStep], videos: [VideoRef], yogaVideos: [YogaVideo]
    public var swapLabels: [String: String], swapGroups: [SwapGroup], backLights: [TrafficLight], shinLights: [TrafficLight]
    public var checkInQuestions: [CheckInQuestion], benchmarks: [BenchmarkDef], tripMarkers: [String], prepItems: [PrepItem]
    public var rules: [Rule], excuses: [Excuse], chapters: [Chapter], followAlongVideos: [FollowAlongVideo]
    public var exerciseMedia: [ExerciseMedia], demoGroups: [DemoGroup], backCare: InfoPage, guide: InfoPage, extraCards: [PageCard]

    /// The bundle built from `Content`.
    public static let current = ContentBundle(
        blocks: Content.blocks, hingeStages: Content.hingeStages, hingeRoadmap: Content.hingeRoadmap,
        runTable: Content.runTable, longestRunMinutes: Content.longestRunMinutes, morningExercises: Content.morningExercises,
        preHikeFlow: Content.preHikeFlow, postHikeFlow: Content.postHikeFlow, videos: Content.videos, yogaVideos: Content.yogaVideos,
        swapLabels: Content.swapLabels, swapGroups: Content.swapGroups, backLights: Content.backLights, shinLights: Content.shinLights,
        checkInQuestions: Content.checkInQuestions, benchmarks: Content.benchmarks, tripMarkers: Content.tripMarkers, prepItems: Content.prepItems,
        rules: Content.rules, excuses: Content.excuses, chapters: Content.chapters, followAlongVideos: Content.followAlongVideos,
        exerciseMedia: Content.exerciseMedia, demoGroups: Content.demoGroups, backCare: Content.backCare, guide: Content.guide, extraCards: Content.extraCards)
}
