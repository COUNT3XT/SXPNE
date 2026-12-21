import Foundation

/// Единая точка входа к пяти магазинам: каталог, поиск, детали и локальные фильтры.
final class CatalogService {
    static let shared = CatalogService()

    func catalog(platform: GamePlatform, query: CatalogQuery, start: Int, count: Int = 50) async throws -> GamePage {
        switch platform {
        case .steam:
            return try await SteamService.shared.catalog(platform: platform, query: query, start: start, count: count)
        case .xbox:
            return try await XboxService.shared.catalog(query: query, start: start, count: count)
        case .epic:
            return try await EpicService.shared.catalog(query: query, start: start, count: count)
        case .playstation:
            return try await PlayStationService.shared.catalog(query: query, start: start, count: count)
        case .nintendo:
            return try await NintendoService.shared.catalog(query: query, start: start, count: count)
        }
    }

    func search(platform: GamePlatform, term: String) async throws -> [Game] {
        let q = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        switch platform {
        case .steam: return try await SteamService.shared.search(q)
        case .xbox: return try await XboxService.shared.search(q)
        case .epic: return try await EpicService.shared.search(q)
        case .playstation: return try await PlayStationService.shared.search(q)
        case .nintendo: return try await NintendoService.shared.search(q)
        }
    }

    func details(for game: Game) async throws -> Game? {
        switch game.platform {
        case .steam:
            return try await SteamService.shared.details(appId: game.appId)
        case .xbox:
            guard let pid = game.productId else { return nil }
            return try await XboxService.shared.details(productId: pid)
        case .epic:
            guard let ref = game.productId else { return nil }
            return try await EpicService.shared.details(ref: ref)
        case .playstation:
            guard let pid = game.productId else { return nil }
            return try await PlayStationService.shared.details(productId: pid, nameHint: game.name)
        case .nintendo:
            guard let nsuid = game.productId else { return nil }
            return try await NintendoService.shared.details(nsuid: nsuid, nameHint: game.name)
        }
    }

    /// Локальные фильтры (скидка, цена, строка поиска) и сортировка поверх загруженной страницы.
    func filterAndSort(_ games: [Game], query: CatalogQuery, search: String = "") -> [Game] {
        var result = games
        let minDiscount = query.discount.minPercent
        if minDiscount > 0 {
            result = result.filter { $0.hasDiscount && $0.discountPercent >= minDiscount }
        }
        if let maxCents = query.price.maxCents {
            result = result.filter { game in
                guard let cents = game.finalPriceCents else { return false }
                return cents >= 0 && cents <= maxCents
            }
        }
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !q.isEmpty {
            result = result.filter { game in
                if game.name.lowercased().contains(q) { return true }
                if let pid = game.productId, pid.lowercased() == q { return true }
                if game.platform == .steam && String(game.appId) == q { return true }
                return false
            }
        }
        switch query.sort {
        case .discount:
            result.sort { $0.discountPercent > $1.discountPercent }
        case .priceAsc:
            result.sort { ($0.finalPriceCents ?? Int.max) < ($1.finalPriceCents ?? Int.max) }
        case .priceDesc:
            result.sort { ($0.finalPriceCents ?? -1) > ($1.finalPriceCents ?? -1) }
        case .default, .newest:
            break
        }
        return result
    }
}
