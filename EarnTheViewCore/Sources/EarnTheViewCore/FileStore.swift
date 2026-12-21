import Foundation

public enum FileStoreError: Error, Equatable, CustomStringConvertible {
    case notJSON
    case notAnObject
    case empty
    case io(String)

    public var description: String {
        switch self {
        case .notJSON: return "That isn’t valid JSON. Copy the whole text, from the first { to the last }."
        case .notAnObject: return "That JSON isn’t the saved-data object (it should start with {)."
        case .empty: return "That data is empty, so nothing was imported."
        case .io(let m): return m
        }
    }
}

/// Saves and loads `AppData` as the web app's `etv-v1` JSON inside a directory.
/// Writes are atomic (temp file + replace) and the first save of each day also copies the previous file
/// into `Backups/etv-v1-YYYY-MM-DD.json` (the last `keepBackups` are kept).
public struct FileStore {
    public static let fileName = "etv-v1.json"
    public let directory: URL
    public var keepBackups: Int

    public init(directory: URL, keepBackups: Int = 14) {
        self.directory = directory
        self.keepBackups = keepBackups
    }

    public var fileURL: URL { directory.appendingPathComponent(FileStore.fileName) }
    public var backupDirectory: URL { directory.appendingPathComponent("Backups", isDirectory: true) }

    /// The default location: `<Application Support>/EarnTheView`.
    public static func defaultDirectory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return base.appendingPathComponent("EarnTheView", isDirectory: true)
    }

    /// Load; a missing file gives empty data. A file that exists but is corrupt throws, so the caller doesn't overwrite it.
    public func load() throws -> AppData {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return AppData() }
        let text: String
        do { text = try String(contentsOf: fileURL, encoding: .utf8) } catch { throw FileStoreError.io("Couldn’t read the saved data: \(error.localizedDescription)") }
        return try FileStore.validate(text)
    }

    /// Save atomically, making the day's backup first.
    public func save(_ data: AppData, today: Day = Day.today(), now: Date = Date()) throws {
        let fm = FileManager.default
        do {
            try fm.createDirectory(at: directory, withIntermediateDirectories: true)
            try backUpIfNeeded(today: today)
            try Data(data.jsonString().utf8).write(to: fileURL, options: .atomic)
        } catch let e as FileStoreError { throw e }
        catch { throw FileStoreError.io("Couldn’t save: \(error.localizedDescription)") }
    }

    /// Copy the current file to today's backup, unless today's backup exists already (so it holds the day's first state).
    func backUpIfNeeded(today: Day) throws {
        let fm = FileManager.default
        guard fm.fileExists(atPath: fileURL.path) else { return }
        try fm.createDirectory(at: backupDirectory, withIntermediateDirectories: true)
        let target = backupDirectory.appendingPathComponent("etv-v1-\(today.iso).json")
        if !fm.fileExists(atPath: target.path) { try fm.copyItem(at: fileURL, to: target) }
        let all = ((try? fm.contentsOfDirectory(atPath: backupDirectory.path)) ?? [])
            .filter { $0.hasPrefix("etv-v1-") && $0.hasSuffix(".json") }.sorted()
        if all.count > keepBackups {
            for old in all.prefix(all.count - keepBackups) { try? fm.removeItem(at: backupDirectory.appendingPathComponent(old)) }
        }
    }

    /// Copy the current file to `Backups/etv-v1-<day>-<label>.json` (overwriting an older one with the same name).
    @discardableResult
    public func snapshot(label: String, today: Day) -> URL? {
        let fm = FileManager.default
        guard fm.fileExists(atPath: fileURL.path) else { return nil }
        do {
            try fm.createDirectory(at: backupDirectory, withIntermediateDirectories: true)
            let target = backupDirectory.appendingPathComponent("etv-v1-\(today.iso)-\(label).json")
            if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
            try fm.copyItem(at: fileURL, to: target)
            return target
        } catch { return nil }
    }

    public func backupFiles() -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: backupDirectory.path)) ?? []).sorted()
    }

    // MARK: import / export

    /// Parse and check imported text. Accepts the JSON object from `localStorage['etv-v1']`.
    public static func validate(_ text: String) throws -> AppData {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // Safari's copy() can wrap the value in quotes when it was double-encoded.
        let value: JSONValue
        do { value = try JSONValue(jsonString: trimmed) } catch { throw FileStoreError.notJSON }
        var obj = value
        if case .string(let inner) = value, let again = try? JSONValue(jsonString: inner) { obj = again }
        guard let docs = obj.objectValue else { throw FileStoreError.notAnObject }
        if docs.isEmpty { throw FileStoreError.empty }
        return AppData(documents: docs)
    }

    /// Replace everything with imported text (after it validates), saving it. Returns the new data.
    public func importReplacing(_ text: String, today: Day = Day.today()) throws -> AppData {
        let data = try FileStore.validate(text)
        try save(data, today: today)
        return data
    }

    /// The whole data as the web app's JSON text.
    public func exportString(_ data: AppData) -> String { data.jsonString() }
}
