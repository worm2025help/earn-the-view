import XCTest
import Foundation
@testable import EarnTheViewCore

enum Golden {
    static var dir: URL {
        Bundle.module.resourceURL!.appendingPathComponent("Golden")
    }
    static func load(_ name: String) throws -> JSONValue {
        let data = try Data(contentsOf: dir.appendingPathComponent(name))
        return try JSONDecoder().decode(JSONValue.self, from: data)
    }
    static func files(prefix: String) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasPrefix(prefix) && $0.hasSuffix(".json") }.sorted()
    }
}

/// Encode any Codable to a JSONValue (through real JSON text, like the app would persist it).
func jv<T: Encodable>(_ x: T) throws -> JSONValue {
    let d = try JSONEncoder().encode(x)
    return try JSONDecoder().decode(JSONValue.self, from: d)
}

/// Deep diff: returns up to `limit` human-readable differences ("path: expected X, got Y").
func diff(_ expected: JSONValue?, _ actual: JSONValue?, path: String = "$", limit: Int = 6) -> [String] {
    var out: [String] = []
    func short(_ v: JSONValue?) -> String {
        guard let v = v else { return "<absent>" }
        let s = (try? String(decoding: JSONEncoder().encode(v), as: UTF8.self)) ?? "?"
        return s.count > 160 ? String(s.prefix(160)) + "…" : s
    }
    func go(_ e: JSONValue?, _ a: JSONValue?, _ p: String) {
        if out.count >= limit { return }
        switch (e, a) {
        case (.object(let eo)?, .object(let ao)?):
            for k in Set(eo.keys).union(ao.keys).sorted() { go(eo[k], ao[k], p + "." + k) }
        case (.array(let ea)?, .array(let aa)?):
            if ea.count != aa.count { out.append("\(p): array length expected \(ea.count), got \(aa.count)") }
            for i in 0..<min(ea.count, aa.count) { go(ea[i], aa[i], p + "[\(i)]") }
        default:
            if e != a { out.append("\(p): expected \(short(e)), got \(short(a))") }
        }
    }
    go(expected, actual, path)
    return out
}

func assertSame(_ expected: JSONValue?, _ actual: JSONValue?, _ context: @autoclosure () -> String, file: StaticString = #filePath, line: UInt = #line) {
    let d = diff(expected, actual)
    if !d.isEmpty { XCTFail("\(context())\n  " + d.joined(separator: "\n  "), file: file, line: line) }
}

func appData(from state: JSONValue?) -> AppData { AppData(documents: state?.objectValue ?? [:]) }

/// Tally printed at the end of the run.
final class Tally: @unchecked Sendable {
    static let shared = Tally()
    private let lock = NSLock()
    private var counts: [String: Int] = [:]
    func add(_ key: String, _ n: Int = 1) { lock.lock(); counts[key, default: 0] += n; lock.unlock() }
    func get(_ key: String) -> Int { lock.lock(); defer { lock.unlock() }; return counts[key] ?? 0 }
    var summary: String { lock.lock(); defer { lock.unlock() }; return counts.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ", ") }
}
