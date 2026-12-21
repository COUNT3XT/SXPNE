import Foundation
import SwiftUI

struct FavoriteItem: Codable, Identifiable, Hashable {
    var game: Game
    var targetCents: Int? = nil
    var addedAt: Date = Date()
    var lastNotifiedCents: Int? = nil

    var id: String { game.storageKey }
}

struct PricePoint: Codable, Hashable, Identifiable {
    var date: Date
    var finalCents: Int
    var currency: String

    var id: Double { date.timeIntervalSince1970 }
}

struct Rating: Codable, Hashable {
    var stars: Int
    var note: String
    var updatedAt: Date
}

struct PriceStats {
    let first: Int
    let last: Int
    let min: Int
    let avg: Int
    let count: Int
}

struct AppSettings: Codable {
    var selectedPlatform: GamePlatform = .steam
    var notificationsEnabled: Bool = true
    var budgetInput: String = "1000"
    var lastWhatsNew: String = ""
    var savedQueries: [String: [String]] = [:]
    var catalogFilters: [String: CatalogQuery] = [:]
}

@MainActor
final class AppStore: ObservableObject {
    static let shared = AppStore()

    @Published var favorites: [FavoriteItem] = []
    @Published var ratings: [String: Rating] = [:]
    @Published var history: [String: [PricePoint]] = [:]
    @Published var settings: AppSettings = AppSettings()

    private let dir: URL
    private var loaded = false

    private init() {
        let fm = FileManager.default
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        dir = support.appendingPathComponent("SXPNE", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        load()
    }

    // MARK: - Файлы

    private func url(_ name: String) -> URL { dir.appendingPathComponent(name) }

    private func load() {
        guard !loaded else { return }
        loaded = true
        let decoder = JSONDecoder()
        if let data = try? Data(contentsOf: url("favorites.json")), let list = try? decoder.decode([FavoriteItem].self, from: data) {
            favorites = list
        }
        if let data = try? Data(contentsOf: url("ratings.json")), let map = try? decoder.decode([String: Rating].self, from: data) {
            ratings = map
        }
        if let data = try? Data(contentsOf: url("history.json")), let map = try? decoder.decode([String: [PricePoint]].self, from: data) {
            history = map
        }
        if let data = try? Data(contentsOf: url("settings.json")), let s = try? decoder.decode(AppSettings.self, from: data) {
            settings = s
        }
    }

    private func save<T: Encodable>(_ value: T, _ name: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: url(name), options: .atomic)
    }

    private func saveFavorites() { save(favorites, "favorites.json") }
    private func saveRatings() { save(ratings, "ratings.json") }
    private func saveHistory() { save(history, "history.json") }
    func saveSettings() { save(settings, "settings.json") }

    // MARK: - Избранное

    func isFavorite(_ game: Game) -> Bool {
        favorites.contains { $0.game.storageKey == game.storageKey }
    }

    func favoriteItem(_ game: Game) -> FavoriteItem? {
        favorites.first { $0.game.storageKey == game.storageKey }
    }

    func toggleFavorite(_ game: Game) {
        if isFavorite(game) { removeFavorite(game) } else { addFavorite(game) }
    }

    func addFavorite(_ game: Game, targetCents: Int? = nil) {
        if let idx = favorites.firstIndex(where: { $0.game.storageKey == game.storageKey }) {
            favorites[idx].game = game
            if let targetCents { favorites[idx].targetCents = targetCents }
        } else {
            favorites.insert(FavoriteItem(game: game, targetCents: targetCents, addedAt: Date(), lastNotifiedCents: nil), at: 0)
        }
        recordPrice(game)
        saveFavorites()
    }

    func removeFavorite(_ game: Game) {
        favorites.removeAll { $0.game.storageKey == game.storageKey }
        saveFavorites()
    }

    func favorites(for platform: GamePlatform) -> [FavoriteItem] {
        favorites.filter { $0.game.platform == platform }
    }

    func updateFavoriteGame(_ game: Game) {
        guard let idx = favorites.firstIndex(where: { $0.game.storageKey == game.storageKey }) else { return }
        favorites[idx].game = game
        saveFavorites()
    }

    // MARK: - Целевая цена

    func setTarget(_ game: Game, targetCents: Int?) {
        if let idx = favorites.firstIndex(where: { $0.game.storageKey == game.storageKey }) {
            favorites[idx].targetCents = targetCents
            if targetCents == nil { favorites[idx].lastNotifiedCents = nil }
        } else if targetCents != nil {
            addFavorite(game, targetCents: targetCents)
            return
        }
        saveFavorites()
    }

    func targetText(for game: Game) -> String? {
        guard let item = favoriteItem(game), let target = item.targetCents else { return nil }
        let currency = game.currency ?? game.platform.defaultCurrency
        let amount = Money.format(target, currency)
        let status: String
        if let cents = game.finalPriceCents, cents > 0, !game.regionRestricted {
            status = cents <= target ? "цель достигнута" : "выше цели"
        } else {
            status = "ждём цену"
        }
        return "Цель: \(amount) · \(status)"
    }

    func checkTarget(index: Int) {
        guard favorites.indices.contains(index) else { return }
        let item = favorites[index]
        guard let target = item.targetCents else { return }
        let game = item.game
        guard let cents = game.finalPriceCents, cents > 0, !game.regionRestricted else { return }
        if cents <= target {
            if settings.notificationsEnabled && item.lastNotifiedCents != cents {
                NotificationService.notifyTargetReached(game: game, targetCents: target)
                favorites[index].lastNotifiedCents = cents
                saveFavorites()
            }
        } else if item.lastNotifiedCents != nil {
            favorites[index].lastNotifiedCents = nil
            saveFavorites()
        }
    }

    // MARK: - История цен

    func recordPrice(_ game: Game) {
        guard let cents = game.finalPriceCents, cents > 0, !game.regionRestricted else { return }
        let key = game.storageKey
        let currency = game.currency ?? game.platform.defaultCurrency
        var points = history[key] ?? []
        let now = Date()
        if let last = points.last {
            if last.finalCents == cents && last.currency == currency {
                if now.timeIntervalSince(last.date) < 12 * 3600 { return }
            }
        }
        points.append(PricePoint(date: now, finalCents: cents, currency: currency))
        if points.count > 240 { points = Array(points.suffix(240)) }
        history[key] = points
        saveHistory()
    }

    func history(for game: Game) -> [PricePoint] {
        let currency = game.currency ?? game.platform.defaultCurrency
        return (history[game.storageKey] ?? []).filter { $0.currency == currency }
    }

    func stats(for game: Game) -> PriceStats? {
        let points = history(for: game)
        guard let first = points.first, let last = points.last, !points.isEmpty else { return nil }
        let values = points.map { $0.finalCents }
        let total = values.reduce(0, +)
        return PriceStats(first: first.finalCents, last: last.finalCents, min: values.min() ?? last.finalCents, avg: total / values.count, count: points.count)
    }

    /// Текущая цена равна историческому минимуму по накопленной истории в валюте игры.
    func isHistoricalLow(_ game: Game) -> Bool {
        guard let cents = game.finalPriceCents, cents > 0, !game.regionRestricted, !game.isFree else { return false }
        let points = history(for: game)
        guard points.count >= 2 else { return false }
        guard let minValue = points.map({ $0.finalCents }).min() else { return false }
        return cents <= minValue
    }

    // MARK: - Рейтинг

    func rating(for game: Game) -> Rating? {
        ratings[game.storageKey]
    }

    func saveRating(_ game: Game, stars: Int, note: String) {
        ratings[game.storageKey] = Rating(stars: max(1, min(5, stars)), note: String(note.prefix(500)), updatedAt: Date())
        saveRatings()
    }

    func removeRating(_ game: Game) {
        ratings.removeValue(forKey: game.storageKey)
        saveRatings()
    }

    // MARK: - Недавние запросы

    func recentQueries(for platform: GamePlatform) -> [String] {
        settings.savedQueries[platform.rawValue] ?? []
    }

    func addSearchQuery(_ query: String, platform: GamePlatform) {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard q.count >= 2 else { return }
        var list = settings.savedQueries[platform.rawValue] ?? []
        list.removeAll { $0.lowercased() == q.lowercased() }
        list.insert(q, at: 0)
        settings.savedQueries[platform.rawValue] = Array(list.prefix(12))
        saveSettings()
    }

    func clearSearchQueries(for platform: GamePlatform) {
        settings.savedQueries[platform.rawValue] = []
        saveSettings()
    }

    // MARK: - Фильтры каталога

    func savedQuery(platform: GamePlatform, mode: CatalogMode) -> CatalogQuery? {
        settings.catalogFilters["\(platform.rawValue)|\(mode.rawValue)"]
    }

    func saveQuery(_ query: CatalogQuery, platform: GamePlatform) {
        settings.catalogFilters["\(platform.rawValue)|\(query.mode.rawValue)"] = query
        saveSettings()
    }

    // MARK: - Обновление избранного

    func refreshFavoritesPrices() async {
        let snapshot = Array(favorites.prefix(20))
        guard !snapshot.isEmpty else { return }
        var updated: [String: Game] = [:]
        await withTaskGroup(of: (String, Game?).self) { group in
            for fav in snapshot {
                let key = fav.game.storageKey
                let game = fav.game
                group.addTask { (key, try? await CatalogService.shared.details(for: game)) }
            }
            for await (key, game) in group {
                if let game { updated[key] = game }
            }
        }
        for fav in snapshot {
            guard let fresh = updated[fav.game.storageKey] else { continue }
            guard let idx = favorites.firstIndex(where: { $0.game.storageKey == fav.game.storageKey }) else { continue }
            var merged = fav.game
            merged.priceText = fresh.priceText
            merged.originalPriceText = fresh.originalPriceText
            merged.finalPriceCents = fresh.finalPriceCents
            merged.discountPercent = fresh.discountPercent
            merged.currency = fresh.currency
            merged.isFree = fresh.isFree
            merged.available = fresh.available
            merged.regionRestricted = fresh.regionRestricted
            merged.convertedPriceText = fresh.convertedPriceText
            favorites[idx].game = merged
            recordPrice(merged)
            checkTarget(index: idx)
        }
        saveFavorites()
    }
}
