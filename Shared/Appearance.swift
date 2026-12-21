import SwiftUI
import Foundation
#if os(macOS)
import AppKit
#endif
import EarnTheViewCore

/// The Appearance setting (Setup): follow the system, or force dark or light.
enum AppearanceChoice: String, CaseIterable {
    case system, dark, light
    static let storageKey = "etv.appearance"

    var title: String {
        switch self { case .system: return "System"; case .dark: return "Dark"; case .light: return "Light" }
    }
    var scheme: ColorScheme? {
        switch self { case .system: return nil; case .dark: return .dark; case .light: return .light }
    }
}

extension View {
    /// Applies the saved Appearance choice (and the demo/test override `-ETVAppearance dark|light`).
    func appliesAppearance() -> some View { AppearanceApplier { self } }
}

@MainActor
private struct AppearanceApplier<Inner: View>: View {
    @ViewBuilder var inner: () -> Inner
    @AppStorage(AppearanceChoice.storageKey) private var raw = AppearanceChoice.system.rawValue
    private var scheme: ColorScheme? {
        let forced = UserDefaults.standard.string(forKey: "ETVAppearance").flatMap(AppearanceChoice.init(rawValue:))
        return (forced ?? AppearanceChoice(rawValue: raw) ?? .system).scheme
    }
    var body: some View {
        #if os(macOS)
        // On the Mac the choice is set on the app (NSApp.appearance) instead of `.preferredColorScheme` at the window root,
        // which does not play well with the WindowGroup's window (the UI tests then found no window on relaunch).
        inner()
            .onAppear { Self.applyToApp(scheme) }
            .onChange(of: raw) { _ in Self.applyToApp(scheme) }
        #else
        inner().preferredColorScheme(scheme)
        #endif
    }
    #if os(macOS)
    private static func applyToApp(_ s: ColorScheme?) {
        switch s {
        case .some(.dark): NSApp.appearance = NSAppearance(named: .darkAqua)
        case .some(.light): NSApp.appearance = NSAppearance(named: .aqua)
        default: NSApp.appearance = nil
        }
    }
    #endif
}

/// Setup section: Appearance. Self-contained so it merges cleanly next to other Setup sections.
@MainActor
struct AppearanceCard: View {
    @AppStorage(AppearanceChoice.storageKey) private var raw = AppearanceChoice.system.rawValue

    var body: some View {
        Card {
            Text("Appearance").font(displayFont(26)).accessibilityAddTraits(.isHeader)
            HStack {
                ForEach(AppearanceChoice.allCases, id: \.rawValue) { c in
                    Chip(title: c.title, on: raw == c.rawValue, id: "setup-appearance-" + c.rawValue) { raw = c.rawValue }
                }
            }
            Hint("System follows your device. If you turn on Increase Contrast in the system settings, text, outlines and the red get stronger on their own.")
        }
    }
}

// MARK: - Sideload expiry (best effort)

/// An app signed with a free Apple ID stops opening 7 days after install. The signing profile embedded in the app says when.
/// Only an iPhone/iPad build installed from Xcode has one; the simulator, the Mac and App Store/TestFlight builds do not, so there is nothing to show.
enum SideloadExpiry {
    static var expiryDate: Date? {
        #if os(iOS)
        if UserDefaults.standard.object(forKey: "ETVExpiryDays") != nil {      // demo/test override (launch args arrive as strings)
            let n = UserDefaults.standard.integer(forKey: "ETVExpiryDays")
            return Date().addingTimeInterval(Double(n) * 86_400 + 3_600)
        }
        guard let path = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
              let data = FileManager.default.contents(atPath: path),
              let text = String(data: data, encoding: .isoLatin1),
              let a = text.range(of: "<?xml"), let b = text.range(of: "</plist>", range: a.lowerBound..<text.endIndex)
        else { return nil }
        let xml = String(text[a.lowerBound..<b.upperBound])
        guard let plist = try? PropertyListSerialization.propertyList(from: Data(xml.utf8), options: [], format: nil) as? [String: Any]
        else { return nil }
        return plist["ExpirationDate"] as? Date
        #else
        return nil
        #endif
    }

    /// Whole days left (0 = under a day, negative = already expired). nil when unknown.
    static var daysLeft: Int? {
        guard let d = expiryDate else { return nil }
        return Int((d.timeIntervalSinceNow / 86_400).rounded(.down))
    }

    static func message(daysLeft n: Int) -> String {
        if n < 0 { return "This install has expired. Plug in, press Run in Xcode, and it opens again. Your data is kept." }
        if n == 0 { return "This install expires today. Plug in and press Run in Xcode to renew it for another 7 days." }
        return "This install expires in \(n) day\(n == 1 ? "" : "s"). Plug in and press Run in Xcode to renew it for another 7 days."
    }
}

/// A slim banner at the top of the app, shown only when the sideload has 2 days or less left. Dismiss hides it until the next day.
@MainActor
struct ExpiryBanner: View {
    @AppStorage("etv.expiryDismissedOn") private var dismissedOn = ""
    private var today: String { Day.today().iso }

    var body: some View {
        if let n = SideloadExpiry.daysLeft, n <= 2, dismissedOn != today {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Color.etv.onWarning).accessibilityHidden(true)
                Text(SideloadExpiry.message(daysLeft: n)).font(Fonts.body(14, .semibold)).foregroundColor(Color.etv.onWarning)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { dismissedOn = today } label: {
                    Image(systemName: "xmark").foregroundColor(Color.etv.onWarning).frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("Dismiss until tomorrow")
                .accessibilityIdentifier("expiry-dismiss")
            }
            .padding(.leading, 16).padding(.vertical, 4)
            .background(Color.etv.warning)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("expiry-banner")
        }
    }
}
