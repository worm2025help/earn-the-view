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
        Card(hot: card.isRedFlag) {
            Text(card.title).font(displayFont(26)).fixedSize(horizontal: false, vertical: true)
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
        case "subheading": Text(InlineMarkup.plainText(block.text ?? "")).font(displayFont(21)).padding(.top, 8)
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
                    Text("•").foregroundColor(muted ? Theme.mute : Theme.ink)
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

    private func lights(_ ls: [PageLight]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(ls.enumerated()), id: \.offset) { _, l in
                HStack(alignment: .top, spacing: 10) {
                    Circle().fill(l.tone == "g" ? Theme.green : l.tone == "y" ? Theme.yellow : Theme.red).frame(width: 14, height: 14).padding(.top, 4)
                    InlineText(l.html)
                }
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
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 12, alignment: .top)], alignment: .leading, spacing: 12) {
                        ForEach(Array(Content.rules.enumerated()), id: \.offset) { i, r in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(i + 1). \(r.title)").font(displayFont(21))
                                InlineText(r.text, size: 14)
                                Text("Chapter \(r.chapter)").font(Fonts.body(14)).foregroundColor(Theme.mute)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                            .background(Theme.card)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    Card {
                        Text(ScreenText.excuseTitle).font(displayFont(26))
                        InlineText(ScreenText.excuseLead)
                        VStack(spacing: 0) {
                            ForEach(Array(Content.excuses.enumerated()), id: \.offset) { i, e in
                                if i > 0 { Divider() }
                                let layout = Metrics.isPhone ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
                                layout {
                                    InlineText(e.quote, size: 16, weight: .semibold).frame(maxWidth: Metrics.isPhone ? CGFloat.infinity : 260, alignment: .leading)
                                    InlineText(e.reply)
                                }
                                .padding(.vertical, 8)
                            }
                        }
                    }
                    ForEach(Array(Content.extraCards.prefix(1).enumerated()), id: \.offset) { _, c in PageCardView(card: c) }
                    Card {
                        Text(ScreenText.bottomLineTitle).font(displayFont(26))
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

// MARK: - Videos + Outdoors

@MainActor
struct GuideView: View {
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
        .dismissKeyboardOnScroll()
        .background(Theme.bg)
        .screenTitle(page.title)
    }

    private var demosCard: some View {
        Card {
            Text(ScreenText.demosTitle).font(displayFont(26))
            InlineText(ScreenText.demosLead)
            ForEach(Array(Content.demoGroups.enumerated()), id: \.offset) { _, g in
                Text(g.title).font(displayFont(21)).padding(.top, 10)
                VStack(spacing: 0) {
                    ForEach(Array(g.ids.enumerated()), id: \.offset) { i, id in
                        if i > 0 { Divider() }
                        HStack(alignment: .top, spacing: 12) {
                            if GIFLibrary.has(id) { GIFThumb(id: id, width: 110) } else { Color.clear.frame(width: 110, height: 1) }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(PlanEngine.demoName(id)).font(Fonts.body(17, .semibold))
                                DemoLinks(ids: [id])
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
            Hint(ScreenText.demosCredit)
            Hint(ScreenText.demosFollowAlong)
        }
    }

    private var followAlongCard: some View {
        Card {
            Text(ScreenText.followAlongTitle).font(displayFont(26))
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
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
        }
    }
}
