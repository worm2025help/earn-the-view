import SwiftUI
import AppKit
import EarnTheViewCore

/// An animated GIF in an `NSImageView` (AppKit animates GIFs itself).
struct GIFView: NSViewRepresentable {
    let id: String
    var animates = true

    /// The file bytes are cached, not the `NSImage`: an animating image keeps its current frame inside itself,
    /// so two views (a thumbnail and the big view) must not share one.
    private static var cache: [String: Data] = [:]

    private static func image(_ id: String) -> NSImage? {
        if let data = cache[id] { return NSImage(data: data) }
        guard let url = GIFLibrary.url(for: id), let data = try? Data(contentsOf: url) else { return nil }
        cache[id] = data
        return NSImage(data: data)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator { var shownID: String? }

    func makeNSView(context: Context) -> NSImageView {
        let v = NSImageView()
        v.imageScaling = .scaleProportionallyUpOrDown
        v.imageAlignment = .alignCenter
        v.isEditable = false
        v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        v.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        v.setContentHuggingPriority(.defaultLow, for: .horizontal)
        v.setContentHuggingPriority(.defaultLow, for: .vertical)
        return v
    }

    func updateNSView(_ v: NSImageView, context: Context) {
        if context.coordinator.shownID != id {      // a new image on every update would restart the animation
            context.coordinator.shownID = id
            v.image = GIFView.image(id)
        }
        v.animates = animates && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }
}
