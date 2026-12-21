import Foundation

func jsonObject(_ data: Data) -> [String: Any]? {
    var d = data
    if d.count >= 3 {
        let bytes = [UInt8](d.prefix(3))
        if bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF {
            d = d.dropFirst(3)
        }
    }
    return (try? JSONSerialization.jsonObject(with: d, options: [])) as? [String: Any]
}

extension Dictionary where Key == String, Value == Any {
    func obj(_ key: String) -> [String: Any]? { self[key] as? [String: Any] }
    func str(_ key: String) -> String? {
        if let s = self[key] as? String { return s }
        if let n = self[key] as? NSNumber { return n.stringValue }
        return nil
    }
    func dbl(_ key: String) -> Double? {
        if let n = self[key] as? NSNumber { return n.doubleValue }
        if let s = self[key] as? String { return Double(s) }
        return nil
    }
    func int(_ key: String) -> Int? {
        if let n = self[key] as? NSNumber { return n.intValue }
        if let s = self[key] as? String { return Int(s) }
        return nil
    }
    func bool(_ key: String) -> Bool {
        if let n = self[key] as? NSNumber { return n.boolValue }
        if let s = self[key] as? String { return s == "true" || s == "1" }
        return false
    }
    func arr(_ key: String) -> [[String: Any]] {
        guard let raw = self[key] as? [Any] else { return [] }
        return raw.compactMap { $0 as? [String: Any] }
    }
}

private let queryAllowed: CharacterSet = {
    var c = CharacterSet.urlQueryAllowed
    c.remove(charactersIn: "&+=")
    return c
}()

func enc(_ s: String) -> String {
    return s.addingPercentEncoding(withAllowedCharacters: queryAllowed) ?? s
}

func firstGroup(_ text: String, _ pattern: String) -> String? {
    guard let re = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return nil }
    let ns = text as NSString
    guard let m = re.firstMatch(in: text, options: [], range: NSRange(location: 0, length: ns.length)), m.numberOfRanges > 1 else { return nil }
    return ns.substring(with: m.range(at: 1))
}

func decodeEntities(_ s: String) -> String {
    var t = s
    t = t.replacingOccurrences(of: "&amp;", with: "&")
    t = t.replacingOccurrences(of: "&lt;", with: "<")
    t = t.replacingOccurrences(of: "&gt;", with: ">")
    t = t.replacingOccurrences(of: "&quot;", with: "\"")
    t = t.replacingOccurrences(of: "&#39;", with: "'")
    t = t.replacingOccurrences(of: "&nbsp;", with: " ")
    return t
}

func stripHTML(_ s: String) -> String {
    let noTags = s.replacingOccurrences(of: "<br>", with: "\n")
        .replacingOccurrences(of: "<br/>", with: "\n")
        .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
    return decodeEntities(noTags)
}

func parsePrice(_ s: String) -> Double? {
    let cleaned = s.replacingOccurrences(of: "\u{00A0}", with: " ")
        .replacingOccurrences(of: "\u{202F}", with: " ")
    var t = String(cleaned.filter { $0.isNumber || $0 == "," || $0 == "." })
    if t.isEmpty { return nil }
    if t.contains(",") && t.contains(".") {
        t = t.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
    } else if t.contains(",") {
        t = t.replacingOccurrences(of: ",", with: ".")
    }
    let dots = t.components(separatedBy: ".").count - 1
    if dots > 1 { t = t.replacingOccurrences(of: ".", with: "") }
    return Double(t)
}

func detectCurrency(_ s: String) -> String {
    if s.contains("руб") || s.contains("₽") { return "RUB" }
    if s.contains("₸") || s.contains("тг") { return "KZT" }
    if s.contains("₴") || s.contains("грн") { return "UAH" }
    if s.contains("$") { return "USD" }
    if s.contains("€") { return "EUR" }
    return "RUB"
}

enum DiskCache {
    static let dir: URL = {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let d = base.appendingPathComponent("sxpne-api-cache", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }()

    static func hashKey(_ s: String) -> String {
        var hash: UInt64 = 1469598103934665603
        for b in s.utf8 {
            hash ^= UInt64(b)
            hash = hash &* 1099511628211
        }
        return String(hash, radix: 16)
    }

    static func read(_ key: String, ttl: TimeInterval) -> Data? {
        let f = dir.appendingPathComponent(hashKey(key))
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: f.path),
              let date = attrs[.modificationDate] as? Date else { return nil }
        if Date().timeIntervalSince(date) > ttl { return nil }
        return try? Data(contentsOf: f)
    }

    static func write(_ key: String, data: Data) {
        try? data.write(to: dir.appendingPathComponent(hashKey(key)), options: .atomic)
    }

    static func clear() {
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }
}

final class Http {
    static let shared = Http()
    private let session: URLSession
    private let mem = NSCache<NSString, NSData>()

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 12
        cfg.timeoutIntervalForResource = 22
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        cfg.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1",
            "Accept-Language": "ru-RU,ru;q=0.9,en;q=0.8"
        ]
        session = URLSession(configuration: cfg)
    }

    func get(_ url: String, ttl: TimeInterval = 300, force: Bool = false) async throws -> Data {
        let k = "GET " + url
        if !force {
            if let d = mem.object(forKey: k as NSString) { return d as Data }
            if let d = DiskCache.read(k, ttl: ttl) {
                mem.setObject(d as NSData, forKey: k as NSString)
                return d
            }
        }
        guard let u = URL(string: url) else { throw URLError(.badURL) }
        let (data, resp) = try await session.data(from: u)
        guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        mem.setObject(data as NSData, forKey: k as NSString)
        DiskCache.write(k, data: data)
        return data
    }

    func post(_ url: String, body: Data, headers: [String: String] = [:], ttl: TimeInterval = 300, force: Bool = false) async throws -> Data {
        let k = "POST " + url + "|" + DiskCache.hashKey(body.base64EncodedString())
        if !force {
            if let d = mem.object(forKey: k as NSString) { return d as Data }
            if let d = DiskCache.read(k, ttl: ttl) {
                mem.setObject(d as NSData, forKey: k as NSString)
                return d
            }
        }
        guard let u = URL(string: url) else { throw URLError(.badURL) }
        var req = URLRequest(url: u)
        req.httpMethod = "POST"
        req.httpBody = body
        for (hk, hv) in headers { req.setValue(hv, forHTTPHeaderField: hk) }
        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        mem.setObject(data as NSData, forKey: k as NSString)
        DiskCache.write(k, data: data)
        return data
    }
}
