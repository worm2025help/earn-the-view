import Foundation
import ImageIO
import CoreGraphics

/// The frames of an animated GIF and how long each is shown.
/// Reads with ImageIO, so it works on iOS and macOS (the Mac view still lets `NSImageView` animate by itself).
final class DecodedGIF {
    let frames: [CGImage]
    /// Seconds each frame is shown (same count as `frames`).
    let delays: [Double]
    var duration: Double { delays.reduce(0, +) }
    /// Rough memory use in bytes, for the cache.
    var cost: Int { frames.reduce(0) { $0 + $1.bytesPerRow * $1.height } }

    init(frames: [CGImage], delays: [Double]) {
        self.frames = frames
        self.delays = delays
    }

    /// Frame delays are repeated in whole steps of their greatest common divisor so a player that
    /// only knows "frames + total duration" (`UIImage.animatedImage`) still keeps the original timing.
    /// Returns the frame list to hand to it and the total duration. Falls back to the plain frames if the repeat would be huge.
    func uniformTimeline(maxFrames: Int = 400) -> (frames: [CGImage], duration: Double) {
        let centis = delays.map { max(1, Int(($0 * 100).rounded())) }
        func gcd(_ a: Int, _ b: Int) -> Int { b == 0 ? a : gcd(b, a % b) }
        let g = centis.reduce(0) { gcd($0, $1) }
        let total = centis.reduce(0, +)
        guard g > 0, total / g <= maxFrames else { return (frames, duration) }
        var out: [CGImage] = []
        for (i, f) in frames.enumerated() { out.append(contentsOf: Array(repeating: f, count: centis[i] / g)) }
        return (out, Double(total) / 100)
    }
}

enum GIFDecoder {
    /// Decode every frame at its native size. Slow (tens of ms): call it off the main thread.
    static func decode(url: URL) -> DecodedGIF? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let count = CGImageSourceGetCount(source)
        guard count > 0 else { return nil }
        let options = [kCGImageSourceShouldCacheImmediately as String: true] as CFDictionary
        var frames: [CGImage] = []
        var delays: [Double] = []
        for i in 0..<count {
            guard let image = CGImageSourceCreateImageAtIndex(source, i, options) else { continue }
            frames.append(image)
            delays.append(frameDelay(source, index: i))
        }
        return frames.isEmpty ? nil : DecodedGIF(frames: frames, delays: delays)
    }

    /// Only the first frame, scaled so its longer side is at most `maxPixel`. Call it off the main thread.
    static func firstFrame(url: URL, maxPixel: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options = [kCGImageSourceCreateThumbnailFromImageAlways as String: true,
                       kCGImageSourceThumbnailMaxPixelSize as String: maxPixel,
                       kCGImageSourceShouldCacheImmediately as String: true] as [String: Any]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// The frame's delay in seconds; like browsers, treat a missing or tiny delay as 0.1 s.
    static func frameDelay(_ source: CGImageSource, index: Int) -> Double {
        guard let props = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any],
              let gif = props[kCGImagePropertyGIFDictionary as String] as? [String: Any] else { return 0.1 }
        let unclamped = gif[kCGImagePropertyGIFUnclampedDelayTime as String] as? Double
        let clamped = gif[kCGImagePropertyGIFDelayTime as String] as? Double
        let d = unclamped ?? clamped ?? 0.1
        return d < 0.02 ? 0.1 : d
    }
}

/// Decoded GIFs, kept in an `NSCache` (evicts on memory pressure) and decoded off the main thread.
final class GIFCache {
    static let shared = GIFCache()
    private let cache = NSCache<NSString, DecodedGIF>()

    private init() {
        cache.totalCostLimit = 48 * 1024 * 1024
        cache.countLimit = 40
    }

    func cached(_ id: String) -> DecodedGIF? { cache.object(forKey: id as NSString) }

    func load(_ id: String) async -> DecodedGIF? {
        if let hit = cached(id) { return hit }
        guard let url = GIFLibrary.url(for: id) else { return nil }
        let decoded = await Task.detached(priority: .userInitiated) { GIFDecoder.decode(url: url) }.value
        if let d = decoded { cache.setObject(d, forKey: id as NSString, cost: d.cost) }
        return decoded
    }
}

/// First-frame stills. A cache of their own, so a still is never returned where an animation is wanted, or the reverse.
final class GIFStills {
    static let shared = GIFStills()
    private let cache = NSCache<NSString, CGImage>()

    private init() { cache.totalCostLimit = 32 * 1024 * 1024 }

    private func key(_ id: String, _ maxPixel: Int) -> NSString { "\(id)@\(maxPixel)" as NSString }

    func cached(_ id: String, maxPixel: Int) -> CGImage? { cache.object(forKey: key(id, maxPixel)) }

    func load(_ id: String, maxPixel: Int) async -> CGImage? {
        if let hit = cached(id, maxPixel: maxPixel) { return hit }
        guard let url = GIFLibrary.url(for: id) else { return nil }
        let image = await Task.detached(priority: .userInitiated) { GIFDecoder.firstFrame(url: url, maxPixel: maxPixel) }.value
        if let i = image { cache.setObject(i, forKey: key(id, maxPixel), cost: i.bytesPerRow * i.height) }
        return image
    }
}
