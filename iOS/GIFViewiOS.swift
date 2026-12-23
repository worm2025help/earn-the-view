import SwiftUI
import UIKit
import EarnTheViewCore

/// An animated GIF in a `UIImageView`: frames come from `GIFCache` (ImageIO), shown with `UIImage.animatedImage`.
struct GIFView: UIViewRepresentable {
    let id: String
    var animates = true

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var shownID: String?
        var shownAnimated: Bool?
        var task: Task<Void, Never>?
        deinit { task?.cancel() }
    }

    func makeUIView(context: Context) -> UIImageView {
        let v = UIImageView()
        v.contentMode = .scaleAspectFit
        v.clipsToBounds = true
        v.isAccessibilityElement = false      // the button around it carries the label
        v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        v.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        v.setContentHuggingPriority(.defaultLow, for: .horizontal)
        v.setContentHuggingPriority(.defaultLow, for: .vertical)
        return v
    }

    func updateUIView(_ view: UIImageView, context: Context) {
        let animated = animates && !UIAccessibility.isReduceMotionEnabled
        let c = context.coordinator
        if c.shownID == id && c.shownAnimated == animated { return }
        c.task?.cancel()
        c.shownID = id
        c.shownAnimated = animated
        if let hit = GIFView.cachedImage(id, animated: animated) {
            view.image = hit
            return
        }
        view.image = nil
        let wanted = id
        c.task = Task { @MainActor [weak view, weak c] in
            let image = await GIFView.loadImage(wanted, animated: animated)
            guard !Task.isCancelled, let view = view, let c = c, c.shownID == wanted else { return }
            view.image = image
        }
    }

    /// Longer side of a still (Reduce Motion): enough for the big view; a smaller GIF stays at its own size.
    private static let stillPixels = 1600

    private static func cachedImage(_ id: String, animated: Bool) -> UIImage? {
        if animated { return GIFCache.shared.cached(id).flatMap { image(from: $0) } }
        return GIFStills.shared.cached(id, maxPixel: stillPixels).map { UIImage(cgImage: $0) }
    }

    /// A still decodes the first frame only, never the whole animation.
    private static func loadImage(_ id: String, animated: Bool) async -> UIImage? {
        if animated { return await GIFCache.shared.load(id).flatMap { image(from: $0) } }
        return await GIFStills.shared.load(id, maxPixel: stillPixels).map { UIImage(cgImage: $0) }
    }

    private static func image(from gif: DecodedGIF) -> UIImage? {
        guard let first = gif.frames.first else { return nil }
        if gif.frames.count == 1 { return UIImage(cgImage: first) }
        let line = gif.uniformTimeline()
        let images = line.frames.map { UIImage(cgImage: $0) }
        return UIImage.animatedImage(with: images, duration: line.duration)
    }
}
