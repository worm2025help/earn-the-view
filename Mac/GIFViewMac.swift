import SwiftUI
import AppKit
import EarnTheViewCore

/// An animated GIF in an `NSImageView` (AppKit animates GIFs itself).
struct GIFView: NSViewRepresentable {
    let id: String
    var animates = true

    private static var cache: [String: NSImage] = [:]

    static func image(_ id: String) -> NSImage? {
        if let c = cache[id] { return c }
        guard let url = GIFLibrary.url(for: id), let img = NSImage(contentsOf: url) else { return nil }
        cache[id] = img
        return img
    }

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
        v.image = GIFView.image(id)
        v.animates = animates && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }
}
