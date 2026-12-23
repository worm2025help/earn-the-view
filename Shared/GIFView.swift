import SwiftUI
import EarnTheViewCore

// `GIFView(id:animates:)` (the animated image itself) is platform code: `Mac/GIFViewMac.swift` (NSImageView)
// and `iOS/GIFViewiOS.swift` (UIImageView fed by `GIFDecoder`). Both have the same initialiser.

/// Where the bundled exercise animations live: `gifs/<id>.gif` (a folder reference in the app target).
enum GIFLibrary {
    static func url(for id: String) -> URL? {
        Bundle.main.url(forResource: id, withExtension: "gif", subdirectory: "gifs")
    }
    /// Read from the bundle once: `has` is asked repeatedly from view bodies.
    private static let bundled = Set((Bundle.main.urls(forResourcesWithExtension: "gif", subdirectory: "gifs") ?? [])
        .map { $0.deletingPathExtension().lastPathComponent })
    static func has(_ id: String) -> Bool { bundled.contains(id) }
    /// Demo ids of an item (unique, in order) that have an animation.
    static func available(_ ids: [String]) -> [String] {
        var seen = Set<String>()
        return ids.filter { seen.insert($0).inserted && has($0) }
    }
    /// First demo (in the Videos list) with a bundled animation; used by the `-ETVSheet gif` screenshot argument.
    static var firstAvailable: String? { Content.demoGroups.flatMap { $0.ids }.first(where: has) }
    static func aspect(_ id: String) -> CGFloat {
        CGFloat(PlanEngine.exerciseMedia(id)?.aspectRatio ?? 1.333)
    }
    static func caption(_ id: String) -> String {
        let kind = (PlanEngine.exerciseMedia(id)?.isIllustration ?? false) ? "illustration" : "photo"
        return "\(PlanEngine.demoName(id)), \(kind)"
    }
}

/// A clickable thumbnail (about 120 pt wide) that opens the big view in a sheet.
struct GIFThumb: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.stillThumbnails) var still
    let id: String
    var width: CGFloat = 120
    var body: some View {
        Button { model.enlarged = GIFRef(id: id) } label: {
            ZStack(alignment: .bottomLeading) {
                picture
                    .frame(width: width, height: width / GIFLibrary.aspect(id))
                    .background(Color.etv.gifMat)
                Text((PlanEngine.exerciseMedia(id)?.isIllustration ?? false) ? "Illustration" : "Photo")
                    .etv(.caption)
                    .foregroundColor(.white)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(Theme.spruce.opacity(0.92)))
                    .padding(5)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.black.opacity(0.08), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.12), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Enlarge demonstration: \(PlanEngine.demoName(id))")
        .accessibilityValue((PlanEngine.exerciseMedia(id)?.isIllustration ?? false) ? "illustration" : "photo")
        .accessibilityHint("Opens a larger view")
        .help("Click to enlarge")
    }

    @ViewBuilder
    private var picture: some View {
        if still { GIFStill(id: id, side: max(width, width / GIFLibrary.aspect(id))) } else { GIFView(id: id) }
    }
}

extension EnvironmentValues {
    /// Thumbnails below a view that sets this show the first frame only (long lists; the big view still animates).
    var stillThumbnails: Bool {
        get { self[StillThumbnailsKey.self] }
        set { self[StillThumbnailsKey.self] = newValue }
    }
}

private struct StillThumbnailsKey: EnvironmentKey { static let defaultValue = false }

/// The first frame of a demo, decoded off the main thread at about the size it is shown.
@MainActor
private struct GIFStill: View {
    let id: String
    /// Longer side in points.
    let side: CGFloat
    @Environment(\.displayScale) private var scale
    @State private var loaded: (id: String, image: CGImage)?

    var body: some View {
        let pixels = Int((side * scale).rounded(.up))
        // a reused row can hold the previous demo's image for a moment: only show it if it is this demo's
        let image = GIFStills.shared.cached(id, maxPixel: pixels) ?? (loaded?.id == id ? loaded?.image : nil)
        ZStack {
            Color.clear
            if let shown = image { Image(decorative: shown, scale: scale).resizable().scaledToFit() }
        }
        .task(id: "\(id)@\(pixels)") {
            if let first = await GIFStills.shared.load(id, maxPixel: pixels) { loaded = (id: id, image: first) }
        }
    }
}

struct GIFRef: Identifiable, Hashable { let id: String }

/// The big view.
struct GIFSheet: View {
    @Environment(\.dismiss) private var dismiss
    let id: String
    var body: some View {
        VStack(spacing: 12) {
            GIFView(id: id)
                .accessibilityHidden(true)      // the caption below names it
                .aspectRatio(GIFLibrary.aspect(id), contentMode: .fit)
                .frame(maxWidth: Metrics.isPhone ? CGFloat.infinity : 520)
                .background(Color.etv.gifMat)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(GIFLibrary.caption(id)).font(Fonts.body(16, .semibold)).accessibilityAddTraits(.isHeader)
            HStack {
                if let v = PlanEngine.demoVideo(id), let u = URL(string: v.url) {
                    Link("Watch the demo on YouTube", destination: u)
                }
                Spacer()
                Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
            }
        }
        .padding(20)
        .frame(maxWidth: Metrics.isPhone ? CGFloat.infinity : 560)
        .frame(maxHeight: Metrics.isPhone ? CGFloat.infinity : nil, alignment: .top)
        .halfHeightSheet()
    }
}

/// A row of thumbnails for a list of demo ids (for item rows, swap blocks, the Videos page).
struct GIFColumn: View {
    let ids: [String]
    var width: CGFloat = 120
    var body: some View {
        VStack(spacing: 6) {
            ForEach(ids, id: \.self) { GIFThumb(id: $0, width: width) }
        }
        .frame(width: width)
    }
}

