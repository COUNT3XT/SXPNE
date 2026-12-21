import Foundation

enum DealStore: String, Codable, CaseIterable, Identifiable {
    case epic, steam, gog

    var id: String { rawValue }

    var title: String {
        switch self {
        case .epic: return "Epic Games"
        case .steam: return "Steam"
        case .gog: return "GOG"
        }
    }

    var letter: String {
        switch self {
        case .epic: return "E"
        case .steam: return "S"
        case .gog: return "G"
        }
    }
}

struct DealItem: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var store: DealStore
    var imageUrl: String?
    var originalPriceText: String?
    var endsAt: Date? = nil
    var startsAt: Date? = nil
    var isUpcoming: Bool = false
    var url: String
    var appId: Int? = nil
    var description: String? = nil
}

final class DealsService {
    static let shared = DealsService()

    private let ttl: TimeInterval = 600
    private let epicFreeURL = "https://store-site-backend-static-ipv4.ak.epicgames.com/freeGamesPromotions?locale=en-US&country=US&allowCountries=US"
    private let gogFreeURL = "https://catalog.gog.com/v1/catalog?limit=24&order=desc:trending&productType=in:game&price=between:0,0&countryCode=US&locale=en-US&currencyCode=USD"

    func deals(store: DealStore, forceRefresh: Bool = false) async throws -> [DealItem] {
        let key = "deals.\(store.rawValue)"
        if !forceRefresh, let cached = DataCache.shared.load([DealItem].self, forKey: key, ttl: ttl), cached.fresh {
            return cached.value
        }
        do {
            let items: [DealItem]
            switch store {
            case .epic: items = try await epicDeals()
            case .steam: items = try await steamDeals()
            case .gog: items = try await gogDeals()
            }
            if !items.isEmpty { DataCache.shared.store(items, forKey: key) }
            return items
        } catch {
            if let cached = DataCache.shared.load([DealItem].self, forKey: key, ttl: 86_400 * 30) {
                return cached.value
            }
            throw error
        }
    }

    // MARK: - Epic Games: недельные раздачи

    private func epicDeals() async throws -> [DealItem] {
        let root = try await HTTP.shared.getJSON(epicFreeURL)
        let elements = (root as? JObj)?.dict("data")?.dict("Catalog")?.dict("searchStore")?.arrDicts("elements") ?? []
        if elements.isEmpty { throw HTTPError(message: "Epic Games: пустой список раздач") }
        let now = Date()
        var result: [DealItem] = []
        for el in elements {
            guard let title = el.str("title"), let id = el.str("id"), let promo = el.dict("promotions") else { continue }
            let current = promo.arr("promotionalOffers")?.isEmpty == false ? flattenOffers(promo, upcoming: false).first { offer in
                guard let start = parseIso(offer.str("startDate")), let end = parseIso(offer.str("endDate")) else { return false }
                return now >= start && now <= end
            } : nil
            let upcoming = flattenOffers(promo, upcoming: true).first { offer in
                guard let start = parseIso(offer.str("startDate")) else { return false }
                return start > now
            }
            guard let offer = current ?? upcoming else { continue }
            let total = el.dict("price")?.dict("totalPrice")
            let discountPrice = total?.dbl("discountPrice") ?? 0
            if discountPrice > 0 { continue }
            let originalPrice = total?.dbl("originalPrice") ?? 0
            let currency = total?.str("currencyCode") ?? "USD"
            let originalText: String? = originalPrice > 0 ? Money.format(Int((originalPrice * 100.0).rounded()), currency) : nil
            let isUpcoming = current == nil
            let start = parseIso(offer.str("startDate"))
            let end = parseIso(offer.str("endDate"))
            let slug = el.str("productSlug") ?? el.str("urlSlug")
            var url = "https://store.epicgames.com/en-US/free-games"
            if let slug, !slug.isEmpty, !slug.hasPrefix("[") { url = "https://store.epicgames.com/en-US/p/\(slug)" }
            var description = el.str("description")
            if let d = description, d.lowercased() == title.lowercased() { description = nil }
            result.append(DealItem(
                id: "epic:\(id)",
                title: cleanTitle(title),
                store: .epic,
                imageUrl: pickEpicImage(el.arrDicts("keyImages")),
                originalPriceText: originalText,
                endsAt: isUpcoming ? nil : end,
                startsAt: isUpcoming ? start : nil,
                isUpcoming: isUpcoming,
                url: url,
                description: description
            ))
        }
        return result
    }

    private func flattenOffers(_ promo: JObj, upcoming: Bool) -> [JObj] {
        let groups = promo.arrDicts(upcoming ? "upcomingPromotionalOffers" : "promotionalOffers")
        var out: [JObj] = []
        for group in groups {
            out.append(contentsOf: group.arrDicts("promotionalOffers"))
        }
        return out
    }

    private func pickEpicImage(_ images: [JObj]) -> String? {
        let order = ["OfferImageWide", "DieselStoreFrontWide", "Thumbnail", "OfferImageTall"]
        var raw: String?
        for type in order {
            if let u = images.first(where: { $0.str("type") == type })?.str("url") { raw = u; break }
        }
        if raw == nil { raw = images.first?.str("url") }
        guard let raw else { return nil }
        let full = raw.hasPrefix("//") ? "https:" + raw : raw
        let base = full.components(separatedBy: "?").first ?? full
        if !base.contains("epicgames.com") { return full }
        if base.contains("/spt-assets/") { return base + "?resize=1&w=640&h=360" }
        return base + "?w=640&h=360&resize=1&auto=webp"
    }

    // MARK: - Steam: бесплатные предложения

    private func steamDeals() async throws -> [DealItem] {
        do {
            let games = try await SteamService.shared.freePromos()
            return games.map { game in
                DealItem(
                    id: "steam:\(game.appId)",
                    title: game.name,
                    store: .steam,
                    imageUrl: game.headerImage,
                    originalPriceText: game.hasDiscount ? game.originalPriceText : nil,
                    endsAt: nil,
                    startsAt: nil,
                    isUpcoming: false,
                    url: "https://store.steampowered.com/app/\(game.appId)/",
                    appId: game.appId
                )
            }
        } catch {
            throw HTTPError(message: "Steam: \(error.localizedDescription)")
        }
    }

    // MARK: - GOG: бесплатные игры каталога

    private func gogDeals() async throws -> [DealItem] {
        let root = try await HTTP.shared.getJSON(gogFreeURL)
        let products = (root as? JObj)?.arrDicts("products") ?? []
        if products.isEmpty { throw HTTPError(message: "GOG: пустой список бесплатных игр") }
        var result: [DealItem] = []
        for product in products {
            guard let title = product.str("title"), let slug = product.str("slug") else { continue }
            let lowSlug = slug.lowercased()
            let lowTitle = title.lowercased()
            if lowSlug.contains("demo") || lowTitle.contains("demo") || lowSlug.contains("soundtrack") || lowTitle.contains("soundtrack") { continue }
            let price = product.dict("price")
            let baseMoney = price?.dict("baseMoney")
            let finalMoney = price?.dict("finalMoney")
            let base = baseMoney?.str("amount").flatMap { Double($0) }
            let final = finalMoney?.str("amount").flatMap { Double($0) }
            var originalText: String?
            if let base, let final, base > final, final == 0 {
                originalText = Money.format(Int((base * 100.0).rounded()), baseMoney?.str("currency") ?? "USD")
            }
            result.append(DealItem(
                id: "gog:\(slug)",
                title: cleanTitle(title),
                store: .gog,
                imageUrl: product.str("coverHorizontal") ?? product.str("coverVertical"),
                originalPriceText: originalText,
                url: product.str("storeLink") ?? "https://www.gog.com/en/game/\(slug)"
            ))
        }
        return Array(result.prefix(30))
    }

    func sortDeals(_ items: [DealItem]) -> [DealItem] {
        items.sorted { a, b in
            if a.isUpcoming != b.isUpcoming { return !a.isUpcoming }
            let da = a.isUpcoming ? (a.startsAt ?? Date.distantFuture) : (a.endsAt ?? Date.distantFuture)
            let db = b.isUpcoming ? (b.startsAt ?? Date.distantFuture) : (b.endsAt ?? Date.distantFuture)
            if da != db { return da < db }
            return a.title.lowercased() < b.title.lowercased()
        }
    }

    private func parseIso(_ raw: String?) -> Date? {
        guard let raw, !raw.isEmpty else { return nil }
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = withFraction.date(from: raw) { return d }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: raw)
    }
}
