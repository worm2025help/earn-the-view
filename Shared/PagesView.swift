import SwiftUI
import EarnTheViewCore

// The static pages: Back care, Why, Videos + Outdoors. All text comes from the core's content.

private func header(_ p: InfoPage) -> ScreenHeader { ScreenHeader(kicker: p.kicker, title: p.title, lineHTML: p.lineHTML) }

@MainActor
struct InfoPageView: View {
    let page: InfoPage
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Band(header: header(page))
                Column {
                    ForEach(Array(page.cards.enumerated()), id: \.offset) { _, c in PageCardView(card: c) }
                }
            }
        }
        .dismissKeyboardOnScroll()
        .background(Theme.bg)
        .screenTitle(page.title)
    }
}

/// A card made of the core's structured blocks (lead / hint / subheading / list / details / lights).
@MainActor
struct PageCardView: View {
    let card: PageCard
    /// Skip blocks that start with this text (used to drop a stale hint).
    var skipHintPrefix: String? = nil

    var body: some View {
        if card.isRedFlag { RedFlagCard(card: card) } else { plainCard }
    }

    private var plainCard: some View {
        Card {
            Text(card.title).font(displayFont(26)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
            ForEach(Array(card.blocks.enumerated()), id: \.offset) { _, b in
                if !(b.kind == "hint" && skipHintPrefix != nil && (b.text ?? "").hasPrefix(skipHintPrefix!)) {
                    PageBlockView(block: b)
                }
            }
        }
    }
}

@MainActor
struct PageBlockView: View {
    let block: PageBlock

    var body: some View {
        switch block.kind {
        case "lead": InlineText(block.text ?? "").padding(.top, 4)
        case "hint": Hint(block.text ?? "")
        case "subheading": Text(InlineMarkup.plainText(block.text ?? "")).font(displayFont(21)).padding(.top, 8).accessibilityAddTraits(.isHeader)
        case "list": bullets(block.items ?? [])
        case "details":
            Details(summary: block.summary ?? TodayText.why) {
                if let t = block.text { InlineText(t, size: 15, color: Theme.mute) }
                if let items = block.items { bullets(items, muted: true) }
            }
        case "lights": lights(block.lights ?? [])
        default: if let t = block.text { InlineText(t) }
        }
    }

    private func bullets(_ items: [PageBullet], muted: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                HStack(alignment: .top, spacing: 8) {
                    Text("•").foregroundColor(muted ? Theme.mute : Theme.ink).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 6) {
                        InlineText(it.html, size: muted ? 15 : 16, color: muted ? Theme.mute : Theme.ink)
                        if !it.videos.isEmpty {
                            let g = GIFLibrary.available(it.videos)
                            if !g.isEmpty {
                                FlowLayout(spacing: 6) { ForEach(g, id: \.self) { GIFThumb(id: $0, width: 78) } }
                            }
                            DemoLinks(ids: it.videos)
                        }
                    }
                }
            }
        }
        .padding(.top, 4)
    }

    /// Glyph + the core's own words ("Green, 0–2/10: ...") + colour. Never the hue alone.
    private func lights(_ ls: [PageLight]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(ls.enumerated()), id: \.offset) { _, l in
                let tone = TrafficTone(key: l.tone)
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: tone.glyph).font(.system(size: 20, weight: .semibold)).foregroundColor(tone.fill)
                        .frame(width: 26).accessibilityHidden(true)
                    InlineText(l.html)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("traffic-light-" + l.tone)
            }
        }
        .padding(.top, 4)
    }
}

// MARK: - Why

@MainActor
struct WhyView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Band(header: PlanEngine.whyHeader)
                Column {
                    VStack(spacing: 0) {
                        ForEach(Array(Content.rules.enumerated()), id: \.offset) { i, r in
                            if i > 0 { Rectangle().fill(Color.etv.separator).frame(height: 1) }
                            RuleRow(number: i + 1, rule: r)
                        }
                    }
                    .background(Color.etv.surface)
                    .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.etv.separator, lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    Card {
                        Text(ScreenText.excuseTitle).font(displayFont(26)).accessibilityAddTraits(.isHeader)
                        InlineText(ScreenText.excuseLead)
                        VStack(spacing: 0) {
                            ForEach(Array(Content.excuses.enumerated()), id: \.offset) { i, e in
                                if i > 0 { Divider() }
                                let layout = Metrics.isPhone ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
                                layout {
                                    InlineText(e.quote, size: 16, weight: .semibold).frame(maxWidth: Metrics.isPhone ? CGFloat.infinity : 260, alignment: .leading)
                                    InlineText(e.reply)
                                }
                                .accessibilityElement(children: .combine)
                                .padding(.vertical, 8)
                            }
                        }
                    }
                    ForEach(Array(Content.extraCards.prefix(1).enumerated()), id: \.offset) { _, c in PageCardView(card: c) }
                    Card {
                        Text(ScreenText.bottomLineTitle).font(displayFont(26)).accessibilityAddTraits(.isHeader)
                        ForEach(Content.chapters, id: \.number) { ch in
                            Details(summary: "\(ch.number). \(ch.title)") {
                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(Array(ch.bullets.enumerated()), id: \.offset) { _, b in
                                        HStack(alignment: .top, spacing: 8) {
                                            Text("•").foregroundColor(Theme.mute)
                                            Text(b).font(Fonts.body(15)).foregroundColor(Theme.mute).fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .dismissKeyboardOnScroll()
        .background(Theme.bg)
        .screenTitle(NavSection.why.title)
    }
}

/// One rule of the Why page: the whole row is the button, collapsed by default.
@MainActor
struct RuleRow: View {
    let number: Int
    let rule: Rule
    @State private var open = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Button {
                withAnimation(Motion.resolved(Motion.expand, reduceMotion: reduceMotion)) { open.toggle() }
            } label: {
                HStack(alignment: .center, spacing: Space.m) {
                    Text("\(number). \(rule.title)").etv(.title3).foregroundColor(Color.etv.textPrimary)
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Space.s)
                    Image(systemName: open ? "chevron.down" : "chevron.right").font(.system(size: 13, weight: .bold))
                        .foregroundColor(Color.etv.textSecondary).accessibilityHidden(true)
                }
                .frame(minHeight: Tap.minimum)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Why rule \(number), \(rule.title)")
            .accessibilityValue(open ? "expanded" : "collapsed")
            .accessibilityIdentifier("why-rule-\(number)")
            if open {
                VStack(alignment: .leading, spacing: Space.s) {
                    InlineText(rule.text, size: 16)
                    Text("Chapter \(rule.chapter)").etv(.footnote).foregroundColor(Color.etv.textSecondary)
                        .padding(.bottom, Space.xs)
                }
                .expandFade(true)
            }
        }
        .padding(.horizontal, Space.l).padding(.vertical, Space.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Videos + Outdoors

@MainActor
struct GuideView: View {
    @EnvironmentObject var model: AppModel
    @State private var query = ""
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let page = Content.guide
        ScrollView {
            VStack(spacing: 0) {
                Band(header: header(page))
                Column {
                    demosCard
                    ForEach(Array(page.cards.enumerated()), id: \.offset) { i, c in
                        PageCardView(card: c)
                        if i == 1 { followAlongCard }      // the web app puts the follow-along list after "Kit"
                    }
                }
            }
        }
        .environment(\.stillThumbnails, true)     // about 65 demos: animating them all stalls the screen
        .dismissKeyboardOnScroll()
        .background(Theme.bg)
        .screenTitle(page.title)
    }

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Groups reduced to the demos whose name (or group title) contains the search text.
    private var filteredGroups: [(title: String, ids: [String])] {
        guard !trimmed.isEmpty else { return Content.demoGroups.map { (title: $0.title, ids: $0.ids) } }
        return Content.demoGroups.compactMap { g in
            let groupHit = g.title.localizedCaseInsensitiveContains(trimmed)
            let ids = g.ids.filter { groupHit || PlanEngine.demoName($0).localizedCaseInsensitiveContains(trimmed) }
            return ids.isEmpty ? nil : (title: g.title, ids: ids)
        }
    }

    private var searchField: some View {
        HStack(spacing: Space.s) {
            Image(systemName: "magnifyingglass").foregroundColor(Color.etv.textSecondary).accessibilityHidden(true)
            TextField("Search demos", text: $query)
                .etv(.body)
                .disableAutocorrection(true)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .accessibilityIdentifier("videos-search")
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundColor(Color.etv.textSecondary)
                        .frame(width: Tap.minimum, height: Tap.minimum).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
                .accessibilityIdentifier("videos-search-clear")
            }
        }
        .padding(.horizontal, Space.m)
        .frame(minHeight: Tap.minimum)
        .background(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).fill(Color.etv.groupedBackground))
    }

    private func demoRow(_ id: String) -> some View {
        let name = PlanEngine.demoName(id)
        return (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s)) : AnyLayout(HStackLayout(alignment: .top, spacing: Space.m))) {
            if GIFLibrary.has(id) { GIFThumb(id: id, width: 96) } else if !typeSize.isAccessibilitySize { Color.clear.frame(width: 96, height: 1) }
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(name).etv(.itemName).foregroundColor(Color.etv.textPrimary).fixedSize(horizontal: false, vertical: true)
                if let ref = PlanEngine.demoVideo(id), let url = URL(string: ref.url) {
                    Link(destination: url) {
                        Label("Watch on YouTube", systemImage: "play.rectangle.fill").etv(.subhead)
                            .foregroundColor(Color.etv.accent).frame(minHeight: Tap.minimum, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Watch \(name) on YouTube")
                }
                if GIFLibrary.has(id) {
                    Button { model.enlarged = GIFRef(id: id) } label: {
                        Label("Show animation", systemImage: "camera.fill").etv(.subhead)
                            .foregroundColor(Color.etv.accent).frame(minHeight: Tap.minimum, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Show \(name) animation")
                    .accessibilityIdentifier("demo-animation-" + id)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Space.s)
    }

    private var demosCard: some View {
        Card {
            Text(ScreenText.demosTitle).font(displayFont(26)).accessibilityAddTraits(.isHeader)
            InlineText(ScreenText.demosLead)
            searchField
            let groups = filteredGroups
            if groups.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text("No demo matches “\(trimmed)”.").etv(.itemName).foregroundColor(Color.etv.textPrimary)
                    Button("Clear search") { query = "" }
                        .buttonStyle(.bordered).frame(minHeight: Tap.minimum)
                        .accessibilityIdentifier("videos-no-match-clear")
                }
                .padding(.vertical, Space.s)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("videos-no-match")
            }
            // lazy, so only the rows near the screen are built (same spacing as the card's own stack)
            LazyVStack(alignment: .leading, spacing: 10) {
                ForEach(Array(groups.enumerated()), id: \.offset) { _, g in
                    Text(g.title).font(displayFont(21)).padding(.top, 10).accessibilityAddTraits(.isHeader)
                    LazyVStack(spacing: 0) {
                        ForEach(Array(g.ids.enumerated()), id: \.offset) { i, id in
                            if i > 0 { Rectangle().fill(Color.etv.separator).frame(height: 1) }
                            demoRow(id)
                        }
                    }
                }
            }
            Hint(ScreenText.demosCredit)
            Hint(ScreenText.demosFollowAlong)
        }
    }

    private var followAlongCard: some View {
        Card {
            Text(ScreenText.followAlongTitle).font(displayFont(26)).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(Content.followAlongVideos.enumerated()), id: \.offset) { i, v in
                    if i > 0 { Divider() }
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(v.label).font(Fonts.body(17, .semibold))
                            InlineText(v.description, size: 15)
                        }
                        Spacer()
                        if let u = URL(string: v.url) {
                            Link("Open", destination: u).font(Fonts.body(15, .semibold))
                                .accessibilityLabel("Open \(v.label)")
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
        }
    }
}
