// usage: swift Tools/winid.swift <owner name>   prints the id of the biggest normal window of that app (on screen or not)
import CoreGraphics
import Foundation
let owner = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "EarnTheView"
let list = (CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]]) ?? []
var best: (Int, Double)? = nil
for w in list where (w[kCGWindowOwnerName as String] as? String) == owner && (w[kCGWindowLayer as String] as? Int ?? 0) == 0 {
    let b = w[kCGWindowBounds as String] as? [String: Double] ?? [:]
    let area = (b["Width"] ?? 0) * (b["Height"] ?? 0)
    if area > 40000, let id = w[kCGWindowNumber as String] as? Int, area > (best?.1 ?? 0) { best = (id, area) }
}
if let b = best { print(b.0) }
