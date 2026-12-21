import Foundation

typealias JObj = [String: Any]

extension Dictionary where Key == String, Value == Any {
    func str(_ key: String) -> String? {
        guard let raw = self[key] else { return nil }
        if let s = raw as? String {
            return s.isEmpty ? nil : s
        }
        return nil
    }

    func rawStr(_ key: String) -> String? {
        self[key] as? String
    }

    func dbl(_ key: String) -> Double? {
        guard let raw = self[key] else { return nil }
        if let n = raw as? NSNumber { return n.doubleValue }
        if let s = raw as? String { return Double(s.replacingOccurrences(of: ",", with: ".")) }
        return nil
    }

    func int(_ key: String) -> Int? {
        guard let v = dbl(key) else { return nil }
        return Int(v.rounded())
    }

    func bool(_ key: String) -> Bool? {
        guard let raw = self[key] else { return nil }
        if let b = raw as? Bool { return b }
        if let n = raw as? NSNumber { return n.boolValue }
        if let s = raw as? String { return s == "true" || s == "1" }
        return nil
    }

    func dict(_ key: String) -> JObj? {
        self[key] as? JObj
    }

    func arr(_ key: String) -> [Any]? {
        self[key] as? [Any]
    }

    func arrDicts(_ key: String) -> [JObj] {
        (self[key] as? [Any])?.compactMap { $0 as? JObj } ?? []
    }

    func arrStrings(_ key: String) -> [String] {
        (self[key] as? [Any])?.compactMap { $0 as? String } ?? []
    }
}

func urlEncode(_ value: String) -> String {
    var allowed = CharacterSet.urlQueryAllowed
    allowed.remove(charactersIn: "&+=?#;%")
    return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
}

func firstGroup(in text: String, pattern: String, options: NSRegularExpression.Options = []) -> String? {
    guard let re = try? NSRegularExpression(pattern: pattern, options: options) else { return nil }
    let ns = text as NSString
    guard let match = re.firstMatch(in: text, options: [], range: NSRange(location: 0, length: ns.length)), match.numberOfRanges > 1 else { return nil }
    let range = match.range(at: 1)
    if range.location == NSNotFound { return nil }
    return ns.substring(with: range)
}

func allGroups(in text: String, pattern: String) -> [String] {
    guard let re = try? NSRegularExpression(pattern: pattern, options: []) else { return [] }
    let ns = text as NSString
    let matches = re.matches(in: text, options: [], range: NSRange(location: 0, length: ns.length))
    return matches.compactMap { m in
        guard m.numberOfRanges > 1, m.range(at: 1).location != NSNotFound else { return nil }
        return ns.substring(with: m.range(at: 1))
    }
}

func decodeEntities(_ raw: String) -> String {
    var s = raw
    let map = [
        "&amp;": "&",
        "&lt;": "<",
        "&gt;": ">",
        "&quot;": "\"",
        "&#39;": "'",
        "&apos;": "'",
        "&nbsp;": " ",
        "&mdash;": "—",
        "&ndash;": "–",
        "&laquo;": "«",
        "&raquo;": "»",
        "&#x27;": "'"
    ]
    for (k, v) in map { s = s.replacingOccurrences(of: k, with: v) }
    return s
}

func cleanTitle(_ raw: String) -> String {
    var s = raw
    for ch in ["™", "®", "©"] { s = s.replacingOccurrences(of: ch, with: "") }
    return s.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        .trimmingCharacters(in: .whitespacesAndNewlines)
}

func normalizedTitle(_ raw: String) -> String {
    let lowered = cleanTitle(raw).lowercased()
    let allowed = CharacterSet.alphanumerics
    let scalars = lowered.unicodeScalars.filter { allowed.contains($0) || CharacterSet.whitespaces.contains($0) }
    return String(String.UnicodeScalarView(scalars)).replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        .trimmingCharacters(in: .whitespacesAndNewlines)
}
