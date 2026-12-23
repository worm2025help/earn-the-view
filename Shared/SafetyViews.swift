import SwiftUI
import EarnTheViewCore

// Back care / shin safety presentation (Iteration 4.3). Colour is the third cue: every light carries a glyph and a word.

enum TrafficTone {
    case green, yellow, red

    init(key: String?) {
        switch key {
        case "g": self = .green
        case "y": self = .yellow
        default: self = .red
        }
    }

    var glyph: String {
        switch self {
        case .green: return "checkmark.circle.fill"
        case .yellow: return "exclamationmark.triangle.fill"
        case .red: return "xmark.octagon.fill"
        }
    }
    var word: String {
        switch self {
        case .green: return "Green"
        case .yellow: return "Yellow"
        case .red: return "Red"
        }
    }
    var range: String {
        switch self {
        case .green: return "0–2/10"
        case .yellow: return "3–5/10"
        case .red: return "above 5/10"
        }
    }
    var fill: Color {
        switch self {
        case .green: return Color.etv.success
        case .yellow: return Color.etv.warning
        case .red: return Color.etv.destructive
        }
    }
    var onFill: Color {
        switch self {
        case .green: return Color.etv.onSuccess
        case .yellow: return Color.etv.onWarning
        case .red: return Color.etv.onDestructive
        }
    }
}

/// A traffic-light choice: glyph, word and (for the back check) the range, in a 56 pt tall target. Colour only fills when chosen.
struct TrafficLightButton: View {
    let key: String
    let title: String
    var range: String? = nil
    let on: Bool
    let id: String
    let action: () -> Void

    var body: some View {
        let tone = TrafficTone(key: key)
        Button(action: action) {
            VStack(spacing: Space.xxs) {
                Image(systemName: tone.glyph).font(.system(size: 18, weight: .semibold)).accessibilityHidden(true)
                Text(title).etv(.subhead).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                if let range { Text(range).etv(.caption).multilineTextAlignment(.center) }
            }
            .foregroundColor(on ? tone.onFill : Color.etv.textPrimary)
            .padding(.horizontal, Space.s).padding(.vertical, Space.s)
            .frame(minWidth: 88, minHeight: 56)
            .background(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).fill(on ? tone.fill : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).strokeBorder(on ? tone.fill : Color.etv.tickRing, lineWidth: 2))
            .contentShape(RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(range.map { "\(title), \($0)" } ?? title)
        .accessibilityIdentifier(id)
        .accessibilityValue(on ? "on" : "off")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// One line on the gym / run card: "Back: green", "Back: not checked", "Back: red, stop". Glyph + word + colour.
/// A tap goes to the check it reports on.
@MainActor
struct SafetyChip: View {
    enum Kind { case back, shin }
    @EnvironmentObject var model: AppModel
    let kind: Kind
    let day: Day
    let action: () -> Void

    private static func look(_ key: String?) -> (String, String, Color) {
        switch key {
        case "g": return (TrafficTone.green.glyph, "green", Color.etv.success)
        case "y": return (TrafficTone.yellow.glyph, "yellow", Color.etv.warning)
        case "r": return (TrafficTone.red.glyph, "red, stop", Color.etv.destructive)
        default: return ("questionmark.circle", "not checked", Color.etv.textSecondary)
        }
    }

    var body: some View {
        let doc = model.data.dayDoc(day)
        let key = kind == .back ? doc.backLight : doc.shinLight
        let subject = kind == .back ? "Back" : "Shins"
        let (glyph, word, tint) = Self.look(key)
        Button(action: action) {
            HStack(spacing: Space.xs) {
                Image(systemName: glyph).accessibilityHidden(true)
                Text("\(subject): \(word)").etv(.subhead).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundColor(tint)
            .padding(.horizontal, Space.s).padding(.vertical, Space.xs)
            .background(Capsule().fill(Color.etv.groupedBackground))
            .overlay(Capsule().strokeBorder(tint, lineWidth: 1))
            .frame(minHeight: Tap.minimum)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(kind == .back ? "Goes to the back check" : "Goes to the shin check")
        .accessibilityLabel("\(subject) check: \(word)")
        .accessibilityIdentifier(kind == .back ? "safety-chip-back" : "safety-chip-shin")
    }
}

/// The red-flag card: never collapsed, 2 pt destructive outline, glyph + heading in primary text.
@MainActor
struct RedFlagCard: View {
    let card: PageCard
    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(alignment: .top, spacing: Space.s) {
                Image(systemName: "xmark.octagon.fill").font(.system(size: 24, weight: .semibold))
                    .foregroundColor(Color.etv.destructive).accessibilityHidden(true)
                Text(card.title).etv(.title2).foregroundColor(Color.etv.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
            }
            ForEach(Array(card.blocks.enumerated()), id: \.offset) { _, b in PageBlockView(block: b) }
        }
        .padding(Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.etv.surface)
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.etv.destructive, lineWidth: 2))
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityIdentifier("red-flag-card")
    }
}

/// The Back care page: the red-flag card is always first, then the traffic light, then the rest, in the core's order.
@MainActor
struct BackCareView: View {
    var body: some View {
        let page = Content.backCare
        let cards = page.cards.filter { $0.isRedFlag } + page.cards.filter { !$0.isRedFlag }
        ScrollView {
            VStack(spacing: 0) {
                Band(header: ScreenHeader(kicker: page.kicker, title: page.title, lineHTML: page.lineHTML))
                Column {
                    ForEach(Array(cards.enumerated()), id: \.offset) { _, c in PageCardView(card: c) }
                }
            }
        }
        .background(Theme.bg)
        .screenTitle(page.title)
    }
}
