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
        if let hit = GIFCache.shared.cached(id) {
            view.image = GIFView.image(from: hit, animated: animated)
            return
        }
        view.image = nil
        let wanted = id
        c.task = Task { @MainActor [weak view, weak c] in
            let decoded = await GIFCache.shared.load(wanted)
            guard !Task.isCancelled, let view = view, let c = c, c.shownID == wanted, let d = decoded else { return }
            view.image = GIFView.image(from: d, animated: animated)
        }
    }

    static func image(from gif: DecodedGIF, animated: Bool) -> UIImage? {
        guard let first = gif.frames.first else { return nil }
        if !animated || gif.frames.count == 1 { return UIImage(cgImage: first) }
        let line = gif.uniformTimeline()
        let images = line.frames.map { UIImage(cgImage: $0) }
        return UIImage.animatedImage(with: images, duration: line.duration)
    }
}
