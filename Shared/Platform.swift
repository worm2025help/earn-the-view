import Foundation
import SwiftUI
import UniformTypeIdentifiers
import EarnTheViewCore
#if os(macOS)
import AppKit
#else
import UIKit
import AudioToolbox
#endif

/// The few things that differ by platform: sounds and haptics, keep-awake, keyboard, clipboard, saving a file.
enum Platform {

    @MainActor
    static func play(_ events: [TimerEvent]) {
        for e in events {
            if case .beep(let frequency, _, let count) = e { beep(frequency: frequency, count: count) }
        }
    }

    /// The web app beeps at different pitches; we map them to system sounds (Mac) or system sounds plus haptics (iPhone).
    @MainActor
    static func beep(frequency: Double, count: Int) {
        let name: String
        switch frequency {
        case 1100...: name = "Glass"      // all done
        case 900..<1100: name = "Tink"    // hard / run starts
        case 600..<900: name = "Pop"      // hold starts
        case 480..<600: name = "Pop"      // easy / walk starts
        default: name = "Tink"            // 3-2-1 countdown
        }
        #if os(macOS)
        for i in 0..<max(1, count) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28 * Double(i)) {
                // `copy()` so a sound that is still playing can be played again.
                (NSSound(named: NSSound.Name(name))?.copy() as? NSSound)?.play()
            }
        }
        #else
        // System sound ids (public AudioToolbox ids): 1057 Tink, 1104 key-press "Tock", 1013 a longer chime.
        let soundID: SystemSoundID
        switch name {
        case "Glass": soundID = 1013
        case "Pop": soundID = 1104
        default: soundID = 1057
        }
        Task { @MainActor in
            for i in 0..<max(1, count) {
                if i > 0 { try? await Task.sleep(nanoseconds: 280_000_000) }
                AudioServicesPlaySystemSound(soundID)
                haptic(frequency: frequency)
            }
        }
        #endif
    }

    #if os(iOS)
    /// All done = success buzz; hard / run starts = warning buzz; everything else = a light tap.
    @MainActor
    private static func haptic(frequency: Double) {
        guard Haptics.enabled else { return }
        switch frequency {
        case 1100...:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case 900..<1100:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        default:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
    #endif

    /// A light tap when something is ticked (iPhone).
    @MainActor
    static func tap() {
        #if os(iOS)
        guard Haptics.enabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }

    /// A VoiceOver announcement (iPhone and Mac; nothing when VoiceOver is off).
    @MainActor
    static func announce(_ text: String) {
        #if os(iOS)
        guard UIAccessibility.isVoiceOverRunning else { return }
        UIAccessibility.post(notification: .announcement, argument: text)
        #elseif os(macOS)
        guard NSWorkspace.shared.isVoiceOverEnabled else { return }
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
        #endif
    }

    /// Keep the screen on while a timer runs (iPhone); the Mac needs nothing.
    @MainActor
    static func setKeepAwake(_ on: Bool) {
        #if os(iOS)
        if UIApplication.shared.isIdleTimerDisabled != on { UIApplication.shared.isIdleTimerDisabled = on }
        #endif
    }

    /// Close the keyboard (the "Done" button above it).
    @MainActor
    static func dismissKeyboard() {
        #if os(iOS)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        #endif
    }

    static func copyToClipboard(_ s: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(s, forType: .string)
        #else
        UIPasteboard.general.string = s
        #endif
    }

    static func clipboardString() -> String? {
        #if os(macOS)
        return NSPasteboard.general.string(forType: .string)
        #else
        return UIPasteboard.general.string
        #endif
    }
}

/// The exported data as a file for `fileExporter` (Files on iPhone, a save panel on the Mac).
struct TextFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .plainText] }
    var text: String

    init(text: String) { self.text = text }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents, let s = String(data: data, encoding: .utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        text = s
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
