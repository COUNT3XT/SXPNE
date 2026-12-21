import Foundation

/// Кэш ответов: память + файлы в Caches/sxpne-cache. Хранит последний удачный снимок
/// (fallback при сбое сети) и отдаёт его свежесть по TTL.
final class DataCache {
    static let shared = DataCache()

    struct Cached<T> {
        let value: T
        let fresh: Bool
    }

    private struct MemEntry {
        let data: Data
        let time: Date
    }

    private var mem: [String: MemEntry] = [:]
    private let lock = NSLock()
    private let dir: URL

    private init() {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        dir = base.appendingPathComponent("sxpne-cache", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    private func fileURL(_ key: String) -> URL {
        var name = ""
        for ch in key {
            if ch.isLetter || ch.isNumber || ch == "." || ch == "-" || ch == "_" {
                name.append(ch)
            } else {
                name.append("_")
            }
        }
        if name.count > 120 {
            name = String(name.prefix(80)) + "_" + String(stableId(key))
        }
        return dir.appendingPathComponent(name + ".json")
    }

    func store<T: Encodable>(_ value: T, forKey key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        lock.lock()
        mem[key] = MemEntry(data: data, time: Date())
        lock.unlock()
        try? data.write(to: fileURL(key), options: .atomic)
    }

    func load<T: Decodable>(_ type: T.Type, forKey key: String, ttl: TimeInterval) -> Cached<T>? {
        lock.lock()
        var entry = mem[key]
        lock.unlock()
        if entry == nil {
            let url = fileURL(key)
            if let data = try? Data(contentsOf: url) {
                let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
                let date = (attrs?[.modificationDate] as? Date) ?? Date.distantPast
                entry = MemEntry(data: data, time: date)
            }
        }
        guard let entry else { return nil }
        guard let value = try? JSONDecoder().decode(T.self, from: entry.data) else { return nil }
        return Cached(value: value, fresh: Date().timeIntervalSince(entry.time) <= ttl)
    }

    func remove(_ key: String) {
        lock.lock()
        mem[key] = nil
        lock.unlock()
        try? FileManager.default.removeItem(at: fileURL(key))
    }
}
