import SwiftUI
import CoreText

/// Barlow (body) and Barlow Condensed (headlines), bundled in `Fonts/` (SIL Open Font License, see `Fonts/OFL.txt`).
/// Registered once at launch; if anything goes wrong every helper falls back to the system font.
enum Fonts {
    /// Touch this once at launch (`_ = Fonts.registered`).
    static let registered: Bool = registerAll()

    private static func registerAll() -> Bool {
        var urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: "Fonts") ?? []
        if urls.isEmpty { urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] }
        var ok = !urls.isEmpty
        for u in urls {
            var err: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(u as CFURL, .process, &err) {
                // "already registered" counts as fine; anything else leaves the system font in charge.
                let code = err.map { CFErrorGetCode($0.takeRetainedValue()) } ?? 0
                if code != 105 { ok = false }
            }
        }
        return ok
    }

    static func has(_ postScriptName: String) -> Bool {
        guard registered else { return false }
        let f = CTFontCreateWithName(postScriptName as CFString, 12, nil)
        return (CTFontCopyPostScriptName(f) as String) == postScriptName
    }

    /// Body text in Barlow.
    static func body(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name: String
        if weight == .bold || weight == .heavy || weight == .black { name = "Barlow-Bold" }
        else if weight == .semibold { name = "Barlow-SemiBold" }
        else if weight == .medium { name = "Barlow-Medium" }
        else { name = "Barlow-Regular" }
        guard has(name) else { return .system(size: size, weight: weight) }
        return .custom(name, size: size, relativeTo: .body)
    }

    /// Headlines in Barlow Condensed.
    static func display(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        let name = (weight == .heavy || weight == .black) ? "BarlowCondensed-ExtraBold" : (weight == .semibold ? "BarlowCondensed-SemiBold" : "BarlowCondensed-Bold")
        guard has(name) else { return .system(size: size, weight: weight) }
        return .custom(name, size: size, relativeTo: .title)
    }

    /// Fixed-size (does not scale with Dynamic Type): big timer digits.
    static func digits(_ size: CGFloat) -> Font {
        guard has("BarlowCondensed-ExtraBold") else { return .system(size: size, weight: .bold).monospacedDigit() }
        return Font.custom("BarlowCondensed-ExtraBold", fixedSize: size).monospacedDigit()
    }
}
