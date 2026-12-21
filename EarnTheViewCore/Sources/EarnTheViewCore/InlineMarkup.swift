import Foundation

/// One styled piece of text produced by `InlineMarkup.parse`.
public struct InlineRun: Hashable, Sendable {
    public var text: String
    public var bold: Bool
    public var italic: Bool
    /// Link target when the run sits inside `<a href="…">`.
    public var link: String?
    public init(text: String, bold: Bool = false, italic: Bool = false, link: String? = nil) {
        self.text = text; self.bold = bold; self.italic = italic; self.link = link
    }
}

/// Parser for the limited inline HTML the web app's strings use:
/// `<b>`/`<strong>`, `<i>`/`<em>`, `<a href>`, `<br>`, and entities (`&amp;`, `&nbsp;`, `&rsquo;`, numeric…).
/// Any other tag is dropped (its text is kept), so a view never shows raw markup.
public enum InlineMarkup {

    public static func parse(_ html: String) -> [InlineRun] {
        var st = State()
        let chars = Array(html)
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if c == "<", isTagStart(chars, i), let close = chars[i...].firstIndex(of: ">") {
                st.tag(String(chars[(i + 1)..<close]))
                i = close + 1
            } else if c == "&", let semi = chars[i...].prefix(12).firstIndex(of: ";"), let ch = decodeEntity(String(chars[(i + 1)..<semi])) {
                st.buf += ch
                i = semi + 1
            } else {
                st.buf.append(c)
                i += 1
            }
        }
        st.flush()
        return st.runs
    }

    private struct State {
        var runs: [InlineRun] = []
        var buf = ""
        var bold = 0, italic = 0
        var links: [String?] = []

        mutating func flush() {
            guard !buf.isEmpty else { return }
            let link: String? = links.last ?? nil
            let r = InlineRun(text: buf, bold: bold > 0, italic: italic > 0, link: link)
            if let last = runs.last, last.bold == r.bold, last.italic == r.italic, last.link == r.link {
                runs[runs.count - 1].text += r.text
            } else { runs.append(r) }
            buf = ""
        }

        mutating func tag(_ inner: String) {
            var s = inner.trimmingCharacters(in: .whitespaces)
            let closing = s.hasPrefix("/")
            if closing { s.removeFirst() }
            if s.hasSuffix("/") { s.removeLast() }
            let name = String(s.prefix { !$0.isWhitespace }).lowercased()
            switch name {
            case "b", "strong":
                flush(); bold = max(0, bold + (closing ? -1 : 1))
            case "i", "em":
                flush(); italic = max(0, italic + (closing ? -1 : 1))
            case "br":
                buf += "\n"
            case "a":
                flush()
                if closing { if !links.isEmpty { links.removeLast() } }
                else { links.append(InlineMarkup.attribute("href", in: s)) }
            default:
                break   // unknown tags vanish; their text stays
            }
        }
    }

    /// The text with all markup removed (for accessibility labels, search and tests).
    public static func plainText(_ html: String) -> String { parse(html).map(\.text).joined() }

    // MARK: internals

    private static func isTagStart(_ c: [Character], _ i: Int) -> Bool {
        guard i + 1 < c.count else { return false }
        let n = c[i + 1]
        return n.isLetter || n == "/"
    }

    /// Value of `name="…"` / `name='…'` inside a tag body.
    private static func attribute(_ name: String, in tag: String) -> String? {
        let lower = tag.lowercased()
        guard let r = lower.range(of: name + "=") else { return nil }
        let after = tag[r.upperBound...]
        guard let q = after.first, q == "\"" || q == "'" else {
            return String(after.prefix { !$0.isWhitespace }).nilIfEmpty
        }
        let rest = after.dropFirst()
        guard let end = rest.firstIndex(of: q) else { return nil }
        return decodeEntities(String(rest[rest.startIndex..<end]))
    }

    private static func decodeEntities(_ s: String) -> String {
        var out = ""
        let c = Array(s); var i = 0
        while i < c.count {
            if c[i] == "&", let semi = c[i...].prefix(12).firstIndex(of: ";"), let ch = decodeEntity(String(c[(i + 1)..<semi])) {
                out += ch; i = semi + 1
            } else { out.append(c[i]); i += 1 }
        }
        return out
    }

    private static let named: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{00A0}",
        "rsquo": "\u{2019}", "lsquo": "\u{2018}", "ldquo": "\u{201C}", "rdquo": "\u{201D}",
        "ndash": "\u{2013}", "mdash": "\u{2014}", "hellip": "\u{2026}", "times": "\u{00D7}",
        "rarr": "\u{2192}", "larr": "\u{2190}", "middot": "\u{00B7}", "deg": "\u{00B0}", "bull": "\u{2022}"
    ]

    private static func decodeEntity(_ body: String) -> String? {
        if body.hasPrefix("#") {
            let digits = body.dropFirst()
            let value: UInt32?
            if digits.hasPrefix("x") || digits.hasPrefix("X") { value = UInt32(digits.dropFirst(), radix: 16) }
            else { value = UInt32(digits, radix: 10) }
            guard let v = value, let u = Unicode.Scalar(v) else { return nil }
            return String(Character(u))
        }
        return named[body]
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
