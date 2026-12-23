import SwiftUI
import EarnTheViewCore
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// Colours and small building blocks, taken from the web app's CSS variables.

extension Color {
    /// 0xRRGGBB.
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
    /// A colour that follows light/dark appearance (the web app's `light-dark()`).
    init(light: UInt32, dark: UInt32) {
        #if os(macOS)
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let h = isDark ? dark : light
            return NSColor(srgbRed: CGFloat((h >> 16) & 0xFF) / 255, green: CGFloat((h >> 8) & 0xFF) / 255, blue: CGFloat(h & 0xFF) / 255, alpha: 1)
        })
        #else
        self.init(uiColor: UIColor { trait in
            let h = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((h >> 16) & 0xFF) / 255, green: CGFloat((h >> 8) & 0xFF) / 255, blue: CGFloat(h & 0xFF) / 255, alpha: 1)
        })
        #endif
    }
}

enum Theme {
    // The old names now point at the design tokens (Colors.swift), so every screen follows the new palette.
    static let bg = Color.etv.background
    static let card = Color.etv.surface
    static let ink = Color.etv.textPrimary
    static let mute = Color.etv.textSecondary
    static let line = Color.etv.separator
    static let tickRing = Color.etv.tickRing
    static let spruce = Color.etv.spruce
    static let sage = Color.etv.sage
    static let accent = Color.etv.accent                          // trail red
    static let on = Color(light: 0x1c392f, dark: 0xa6c1b6)       // --on
    static let onInk = Color(light: 0xffffff, dark: 0x0c1311)    // --onk
    static let green = Color.etv.success
    static let yellow = Color.etv.warning
    static let red = Color.etv.destructive
    static let noteBg = Color(light: 0xf6efe9, dark: 0x2a1d18)
    static let linkBg = Color.etv.accentTint
    static let swapBg = Color(light: 0xeef3f0, dark: 0x18241f)
    static let todayRow = Color(light: 0xfbefe9, dark: 0x2a1b16)
    // Header band
    static let bandText = Color(hex: 0xeef4f1)
    static let bandKicker = Color.etv.bandSecondary
    static let bandBold = Color(hex: 0xffd9cc)
    static let bandButton = Color(hex: 0x244a3e)
    static let bandButtonLine = Color(hex: 0x3d6457)
    static let progressTrack = Color(hex: 0x2c5146)
    static let progressFill = Color(hex: 0xff7a57)
    // Timer bar
    static let timerBg = Color(hex: 0x163128)
    static let timerHard = Color(hex: 0xb5341a)
    // Blocks 1-3 in the 12-week map
    static let block: [Color] = [Color(hex: 0x5f8178), Color(hex: 0x2f5247), Color(hex: 0x173229)]

    static let contentWidth: CGFloat = 860
}

/// Headline font: Barlow Condensed Bold (the web app's), a touch smaller on a phone.
func displayFont(_ size: CGFloat) -> Font {
    let s: CGFloat = !Metrics.isPhone ? size : (size >= 36 ? size * 0.92 : (size >= 24 ? size * 0.95 : size))
    return Fonts.display(s)
}

// MARK: - Inline HTML text

/// Turns a core string with `<b>`, `<i>`, `<a>`, `<br>` and entities into styled text.
func attributed(_ html: String, boldColor: Color? = nil) -> AttributedString {
    var out = AttributedString()
    for run in InlineMarkup.parse(html) {
        var a = AttributedString(run.text)
        var intent: InlinePresentationIntent = []
        if run.bold { intent.insert(.stronglyEmphasized) }
        if run.italic { intent.insert(.emphasized) }
        if !intent.isEmpty { a.inlinePresentationIntent = intent }
        if run.bold, let c = boldColor { a.foregroundColor = c }
        if let l = run.link, let u = URL(string: l) { a.link = u }
        out.append(a)
    }
    return out
}

/// A paragraph of core text with inline markup. `boldColor` mimics `.hint b{color:var(--acc)}`.
struct InlineText: View {
    let html: String
    var size: CGFloat = 16
    var color: Color = Theme.ink
    var boldColor: Color? = nil
    var weight: Font.Weight = .regular
    @ScaledMetric private var scaledSize: CGFloat
    init(_ html: String, size: CGFloat = 16, color: Color = Theme.ink, boldColor: Color? = nil, weight: Font.Weight = .regular) {
        self.html = html; self.size = size; self.color = color; self.boldColor = boldColor; self.weight = weight
        _scaledSize = ScaledMetric(wrappedValue: size, relativeTo: .body)
    }
    var body: some View {
        Text(attributed(html.withoutDots, boldColor: boldColor))
            .font(.system(size: scaledSize, weight: weight))
            .foregroundColor(color)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// `.hint`: small, muted, bold parts in the accent colour.
struct Hint: View {
    let html: String
    init(_ html: String) { self.html = html }
    var body: some View { InlineText(html, size: 14, color: Theme.mute, boldColor: Theme.accent) }
}

// MARK: - Containers

/// A white card with a hairline border and a soft shadow.
struct Card<Content: View>: View {
    var hot = false
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content() }
            .padding(Metrics.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card)
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(hot ? Theme.accent : Theme.line, lineWidth: hot ? 2 : 0.75))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 3)
    }
}

/// `.note`: tinted box with an accent bar on the left.
struct Note<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        HStack(spacing: 0) {
            Rectangle().fill(Theme.accent).frame(width: 4)
            VStack(alignment: .leading, spacing: 6) { content() }.padding(12)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.noteBg)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// A drawn mountain ridge: straight-edged peaks across the width, filled down to the bottom edge.
struct RidgeShape: Shape {
    var points: [CGPoint]      // x: 0...1 across, y: 0...1 down (0 = peak height)
    func path(in rect: CGRect) -> Path {
        var p = Path()
        guard let first = points.first else { return p }
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + first.x * rect.width, y: rect.minY + first.y * rect.height))
        for pt in points.dropFirst() { p.addLine(to: CGPoint(x: rect.minX + pt.x * rect.width, y: rect.minY + pt.y * rect.height)) }
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
    static let far = RidgeShape(points: [(0, 0.62), (0.1, 0.4), (0.19, 0.55), (0.31, 0.12), (0.4, 0.45), (0.5, 0.3), (0.63, 0.7), (0.76, 0.2), (0.88, 0.5), (1, 0.3)].map { CGPoint(x: $0.0, y: $0.1) })
    static let near = RidgeShape(points: [(0, 0.8), (0.14, 0.5), (0.26, 0.72), (0.38, 0.35), (0.52, 0.78), (0.66, 0.45), (0.8, 0.8), (0.92, 0.55), (1, 0.7)].map { CGPoint(x: $0.0, y: $0.1) })
}

/// The short spruce band at the top of every screen except Today (Today has `TodayHeader`): one line of context, the title,
/// the screen's sentence clamped to two lines (tap to read it all), and the ridge along the bottom edge. No sun: on Today the
/// sun is the progress readout, here it would only decorate. `trailing` holds a 44 pt stepper (Week, Check-in).
struct Band<Trailing: View>: View {
    @Environment(\.screenID) private var screenID
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    let header: ScreenHeader
    @ViewBuilder var trailing: () -> Trailing
    @State private var lineOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            // at accessibility sizes the stepper drops under the kicker instead of squeezing it
            (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xs)) : AnyLayout(HStackLayout(alignment: .center, spacing: Space.s))) {
                Text(header.kicker.withoutDots).etv(.subhead)
                    .foregroundColor(Color.etv.bandSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("band-kicker")
                if Trailing.self != EmptyView.self { trailing() }
            }
            .frame(minHeight: Trailing.self != EmptyView.self ? Tap.minimum : nil)
            Text(header.title).etv(.largeTitle).foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("screen-" + screenID)
            if !header.lineHTML.isEmpty {
                Text(attributed(header.lineHTML.withoutDots, boldColor: Theme.bandBold))
                    .etv(.callout)
                    .foregroundColor(Theme.bandText)
                    .lineLimit(lineOpen || typeSize.isAccessibilitySize ? nil : 2)
                    .expandFade(lineOpen)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 560, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture { withAnimation(Motion.resolved(Motion.expand, reduceMotion: reduceMotion)) { lineOpen.toggle() } }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityValue(lineOpen ? "expanded" : "collapsed")
                    .accessibilityHint("Shows the whole sentence")
            }
        }
        .padding(.horizontal, Space.margin).padding(.top, Space.s).padding(.bottom, 40)
        .frame(maxWidth: Theme.contentWidth + 40, alignment: .leading)
        .frame(maxWidth: .infinity)
        .background(alignment: .bottom) {
            ZStack(alignment: .bottom) {
                RidgeShape.far.fill(Color(hex: 0x2b5547)).frame(height: 36)
                RidgeShape.near.fill(Theme.bg).frame(height: 18)
            }
            .accessibilityHidden(true)
        }
        .background(Theme.spruce.ignoresSafeArea(edges: .top))
    }
}
extension Band where Trailing == EmptyView {
    init(header: ScreenHeader) { self.init(header: header, trailing: { EmptyView() }) }
}

extension View {
    /// The system's rounded field border is nearly invisible on the cards (worst in dark): draw the 3:1 control outline.
    func fieldOutline() -> some View {
        #if os(iOS)
        return overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Color.etv.tickRing, lineWidth: 1).allowsHitTesting(false))
        #else
        return self
        #endif
    }
}

/// Previous week, This week, next week in a short band: each at least 44 pt (the old pill had 24 pt arrows).
struct WeekStepper: View {
    let previous: () -> Void
    let current: () -> Void
    let next: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            arrow("chevron.left", TodayText.previousWeek, id: "day-prev", previous)
            Button(action: current) {
                Text(TodayText.thisWeekButton).etv(.subhead).foregroundColor(.white)
                    .padding(.horizontal, Space.s).frame(minHeight: Tap.minimum).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Go to this week")
            .accessibilityIdentifier("day-today")
            arrow("chevron.right", TodayText.nextWeek, id: "day-next", next)
        }
        .fixedSize()
    }

    private func arrow(_ symbol: String, _ label: String, id: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                .frame(width: Tap.minimum, height: Tap.minimum).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

/// Wraps a screen's body in the centred, padded content column.
struct Column<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 16) { content() }
            .frame(maxWidth: Theme.contentWidth, alignment: .leading)
            .padding(Metrics.pagePadding)
            .padding(.top, -6)
            // room for the floating tab bar / timer bar, so the last card can scroll fully clear of them
            .padding(.bottom, Metrics.isPhone ? 72 : 0)
            .frame(maxWidth: .infinity)
    }
}

/// Lays children out left to right, wrapping to new lines (demo pills, swap chips).
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
            if x > 0, x + s.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            x += s.width + spacing; rowH = max(rowH, s.height); maxX = max(maxX, x - spacing)
        }
        return CGSize(width: proposal.width ?? maxX, height: y + rowH)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            if x > bounds.minX, x + s.width > bounds.maxX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing; rowH = max(rowH, s.height)
        }
    }
}

// MARK: - Buttons

/// `.chip`: pill; filled when `on`.
struct Chip: View {
    let title: String
    var on = false
    var id: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(Fonts.body(15))
                .padding(.horizontal, 14).padding(.vertical, Metrics.isPhone ? 10 : 8)
                .foregroundColor(on ? Theme.onInk : Theme.ink)
                .background(Capsule().fill(on ? Theme.on : Color.clear))
                .overlay(Capsule().stroke(on ? Theme.on : Theme.tickRing, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id ?? "chip-" + title)
        .accessibilityValue(on ? "on" : "off")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// `.btn`: rounded rectangle; `primary` is the accent colour.
struct ActionButton: View {
    let title: String
    var primary = false
    var small = false
    var disabled = false
    var id: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(Fonts.body(small ? 15 : 16, .semibold))
                .padding(.horizontal, small ? 10 : 14).padding(.vertical, small ? (Metrics.isPhone ? 10 : 6) : (Metrics.isPhone ? 11 : 9))
                .foregroundColor(primary ? Color.etv.onAccent : Theme.ink)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(primary ? Theme.accent : Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(primary ? Theme.accent : Theme.line, lineWidth: 1))
                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id ?? "btn-" + title)
        .disabled(disabled)
        .opacity(disabled ? 0.45 : 1)
    }
}

/// Old call sites (the prep list, the trip markers) keep compiling and get the new control.
struct TickButton: View {
    let on: Bool
    let label: String
    var id: String? = nil
    let action: () -> Void
    var body: some View { TickControl(isOn: on, label: label, identifier: id, action: action) }
}

struct TickPressStyle: ButtonStyle {
    var reduceMotion = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(Motion.resolved(Motion.press, reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

/// Green / yellow / red check buttons (`.lt`).
struct LightButton: View {
    let key: String
    let title: String
    let on: Bool
    var id: String? = nil
    let action: () -> Void
    var fill: Color { key == "g" ? Theme.green : key == "y" ? Theme.yellow : Theme.red }
    var onFill: Color { key == "g" ? Color.etv.onSuccess : key == "y" ? Color.etv.onWarning : Color.etv.onDestructive }
    var body: some View {
        Button(action: action) {
            Text(title).font(Fonts.body(16, .semibold))
                .padding(.horizontal, 14).padding(.vertical, 9)
                .foregroundColor(on ? onFill : Theme.ink)
                .background(RoundedRectangle(cornerRadius: 10).fill(on ? fill : Color.clear))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(on ? fill : Theme.tickRing, lineWidth: 2))
                .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id ?? "light-" + key)
        .accessibilityValue(on ? "on" : "off")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Muted collapsible block (`<details>`), closed by default.
struct Details<Content: View>: View {
    let summary: String
    var id: String? = nil
    @ViewBuilder var content: () -> Content
    @State private var open = false
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button { open.toggle() } label: {
                HStack(spacing: 4) {
                    Image(systemName: open ? "chevron.down" : "chevron.right").font(Fonts.body(11, .bold))
                    Text(summary).font(Fonts.body(15))
                }.foregroundColor(Theme.mute)
                .contentShape(Rectangle())
            }.buttonStyle(.plain)
            .accessibilityIdentifier(id ?? "details-" + summary)
            .accessibilityValue(open ? "expanded" : "collapsed")
            if open { content() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// `‹ Today ›` navigation used in the bands.
struct DayNav: View {
    var previousLabel: String
    var middleTitle: String
    var middleDisabled = false
    var nextLabel: String
    let previous: () -> Void
    let middle: () -> Void
    let next: () -> Void
    var body: some View {
        if Metrics.isPhone {
            HStack(spacing: 10) {
                Button(action: previous) { Image(systemName: "chevron.left").font(.system(size: 15, weight: .semibold)).frame(minWidth: 24, minHeight: 24).contentShape(Rectangle()) }
                    .accessibilityLabel(previousLabel).accessibilityIdentifier("day-prev")
                // viewing today: the centre button reads as "selected" (lighter chip, full-strength text), not washed out
                Button(action: middle) {
                    Text(middleTitle).font(Fonts.body(15, .semibold))
                        .padding(.horizontal, 10).padding(.vertical, 3)
                        .background(Capsule().fill(middleDisabled ? Color.white.opacity(0.2) : Color.clear))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .allowsHitTesting(!middleDisabled)
                .accessibilityIdentifier("day-today")
                Button(action: next) { Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).frame(minWidth: 24, minHeight: 24).contentShape(Rectangle()) }
                    .accessibilityLabel(nextLabel).accessibilityIdentifier("day-next")
            }
            .foregroundColor(.white)
            .buttonStyle(.plain)
            // an opaque spruce pill of our own, so the system's (pale, in light mode) bar glass behind it never reduces contrast
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Capsule().fill(Theme.bandButton))
            .overlay(Capsule().stroke(Theme.bandButtonLine, lineWidth: 1))
        } else {
            HStack(spacing: 6) {
                bandButton("‹", previous).accessibilityLabel(previousLabel).accessibilityIdentifier("day-prev")
                bandButton(middleTitle, middle, selected: middleDisabled).allowsHitTesting(!middleDisabled).accessibilityIdentifier("day-today")
                bandButton("›", next).accessibilityLabel(nextLabel).accessibilityIdentifier("day-next")
            }
        }
    }
    private func bandButton(_ t: String, _ a: @escaping () -> Void, selected: Bool = false) -> some View {
        Button(action: a) {
            Text(t).font(Fonts.body(16, .medium)).foregroundColor(Theme.bandText)
                .frame(minWidth: 28).padding(.horizontal, 12).padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 10).fill(selected ? Theme.bandButtonLine : Theme.bandButton))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? Theme.sage : Theme.bandButtonLine, lineWidth: 1))
                .contentShape(RoundedRectangle(cornerRadius: 10))
        }.buttonStyle(.plain)
    }
}

/// A demo link: the `.vl` pill that opens YouTube.
struct DemoLinks: View {
    let ids: [String]
    var body: some View {
        let refs = ids.compactMap { PlanEngine.demoVideo($0) }
        if !refs.isEmpty {
            FlowLayout(spacing: 6) {
                ForEach(Array(refs.enumerated()), id: \.offset) { _, r in
                    if let url = URL(string: r.url) {
                        Link(destination: url) {
                            HStack(spacing: 6) {
                                Image(systemName: "play.fill").font(Fonts.body(9))
                                Text(refs.count > 1 ? r.shortName : "Watch the demo").font(Fonts.body(15, .semibold))
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            .foregroundColor(Theme.accent)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Capsule().fill(Theme.linkBg))
                        }
                        .help(r.title)
                        .accessibilityLabel("Watch a demo: \(r.shortName) (opens YouTube)")
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Plain text number formatting: 52 → "52", 52.5 → "52.5".
func plainNumber(_ d: Double) -> String { d.isFinite && abs(d) < 1e15 && d == d.rounded() ? String(Int(d)) : String(d) }

/// An Activity-style ring: arc of done/total with the count inside.
struct ProgressRing: View {
    let done: Int
    let total: Int
    var size: CGFloat = 54
    var line: CGFloat = 6
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var fraction: Double { total > 0 ? min(1, Double(done) / Double(total)) : 0 }
    var body: some View {
        ZStack {
            Circle().stroke(Theme.line, lineWidth: line)
            Circle().trim(from: 0, to: fraction)
                .stroke(done >= total && total > 0 ? Theme.green : Theme.accent, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(Motion.resolved(Motion.ring, reduceMotion: reduceMotion), value: fraction)
            Text("\(done)/\(total)").font(Fonts.display(size * 0.32, .semibold)).foregroundColor(Theme.ink)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(done) of \(total) done")
    }
}

extension View {
    /// The screen title (window title on the Mac, small white title in the spruce bar on the iPhone).
    func screenTitle(_ title: String) -> some View { self.navigationTitle(title) }
}

// MARK: - Screen identity (accessibility identifiers for the UI tests)

private struct ScreenIDKey: EnvironmentKey { static let defaultValue = "" }
extension EnvironmentValues {
    /// Which section's screen is showing (`today`, `week` …); the band's title carries it as `screen-<id>` so UI tests can tell screens apart.
    var screenID: String {
        get { self[ScreenIDKey.self] }
        set { self[ScreenIDKey.self] = newValue }
    }
}
