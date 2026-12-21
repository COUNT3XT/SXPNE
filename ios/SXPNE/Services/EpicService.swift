import Foundation

final class EpicService {
    static let shared = EpicService()

    private let ttl: TimeInterval = 300
    private let graphqlURL = "https://store.epicgames.com/graphql"
    private let storeBase = "https://store.epicgames.com/ru"
    private let categoryGames = "games/edition/base"
    private let maxPage = 40
    private let lockPriceThreshold = 9_999_900.0

    private let searchStoreQuery = """
    query searchStore($country: String!, $locale: String, $onSale: Boolean, $comingSoon: Boolean, $freeGame: Boolean, $tag: String, $count: Int, $start: Int, $sortBy: String, $sortDir: String, $category: String, $keywords: String) {
      Catalog {
        searchStore(country: $country, locale: $locale, onSale: $onSale, comingSoon: $comingSoon, freeGame: $freeGame, tag: $tag, count: $count, start: $start, sortBy: $sortBy, sortDir: $sortDir, category: $category, keywords: $keywords) {
          paging { total }
          elements {
            id namespace title description productSlug urlSlug offerType
            price(country: $country) { totalPrice { discountPrice originalPrice currencyCode } }
            keyImages { type url }
            tags { name groupName }
            seller { name }
            publisherDisplayName developerDisplayName
            releaseDate effectiveDate
          }
        }
      }
    }
    """

    private let offerQuery = """
    query catalogOffer($namespace: String!, $offerId: String!, $locale: String, $country: String!) {
      Catalog {
        catalogOffer(namespace: $namespace, id: $offerId, locale: $locale) {
          id namespace title description longDescription productSlug urlSlug offerType
          releaseDate effectiveDate publisherDisplayName developerDisplayName
          seller { name }
          tags { id name groupName }
          keyImages { type url }
          price(country: $country) { totalPrice { discountPrice originalPrice currencyCode } }
        }
      }
    }
    """

    // MARK: - Каталог

    func catalog(query: CatalogQuery, start: Int, count: Int = 40) async throws -> GamePage {
        let perPage = min(max(count, 1), maxPage)
        let genreDeals = query.genreId == "deals"
        let deals = genreDeals || query.mode == .specials
        let cacheKey = "epic.catalog.\(query.mode.rawValue)|\(genreDeals)|\(query.onlyFree)|\(query.genreId)|\(start)|\(perPage)"
        if let cached = DataCache.shared.load(GamePage.self, forKey: cacheKey, ttl: ttl), cached.fresh {
            var page = cached.value
            page.fromCache = false
            return page
        }
        var variables: JObj = [
            "country": "RU",
            "locale": "ru-RU",
            "count": perPage,
            "start": start,
            "category": categoryGames
        ]
        if deals {
            variables["onSale"] = true
            variables["comingSoon"] = false
            variables["sortBy"] = "lastModifiedDate"
            variables["sortDir"] = "DESC"
        } else {
            variables["comingSoon"] = false
            variables["sortBy"] = "releaseDate"
            variables["sortDir"] = "DESC"
        }
        if query.onlyFree { variables["freeGame"] = true }
        if !query.genreId.isEmpty, !genreDeals { variables["tag"] = query.genreId }

        do {
            let data = try await runSearch(variables)
            let total = data.dict("paging")?.int("total") ?? 0
            var games: [Game] = []
            for el in data.arrDicts("elements") {
                let type = el.str("offerType") ?? ""
                if type != "BASE_GAME" && type != "EDITION" && type != "OTHERS" { continue }
                if let g = parseOffer(el, detailed: false) { games.append(g) }
            }
            games = await enrichLocked(games)
            let page = GamePage(games: games, totalCount: total, nextCursor: (start + perPage < total && !games.isEmpty) ? "more" : nil, fromCache: false)
            if !games.isEmpty { DataCache.shared.store(page, forKey: cacheKey) }
            return page
        } catch {
            if let cached = DataCache.shared.load(GamePage.self, forKey: cacheKey, ttl: 86_400 * 30) {
                var page = cached.value
                page.fromCache = true
                return page
            }
            throw error
        }
    }

    private func runSearch(_ variables: JObj) async throws -> JObj {
        let body: JObj = ["query": searchStoreQuery, "variables": variables]
        let root = try await HTTP.shared.postJSON(graphqlURL, body: body, headers: ["Accept": "application/json", "Origin": "https://store.epicgames.com", "Referer": "https://store.epicgames.com/ru/"])
        guard let obj = root as? JObj else { throw HTTPError(message: "Некорректный ответ Epic Games Store") }
        if let errors = obj.arrDicts("errors").first, !errors.isEmpty {
            let message = errors.str("message") ?? ""
            throw HTTPError(message: message.isEmpty ? "Ошибка Epic Games Store" : message)
        }
        guard let store = obj.dict("data")?.dict("Catalog")?.dict("searchStore") else {
            throw HTTPError(message: "Пустой ответ Epic Games Store")
        }
        return store
    }

    private func runOffer(namespace: String, offerId: String, country: String, locale: String) async throws -> JObj? {
        let variables: JObj = ["namespace": namespace, "offerId": offerId, "locale": locale, "country": country]
        let body: JObj = ["query": offerQuery, "variables": variables]
        let root = try await HTTP.shared.postJSON(graphqlURL, body: body, headers: ["Accept": "application/json", "Origin": "https://store.epicgames.com", "Referer": "https://store.epicgames.com/ru/"])
        guard let obj = root as? JObj else { return nil }
        if let errors = obj.arrDicts("errors").first, !errors.isEmpty { return nil }
        return obj.dict("data")?.dict("Catalog")?.dict("catalogOffer")
    }

    // MARK: - Поиск

    func search(_ term: String) async throws -> [Game] {
        let q = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        let variables: JObj = [
            "country": "RU",
            "locale": "ru-RU",
            "count": 20,
            "start": 0,
            "category": categoryGames,
            "keywords": q
        ]
        let data = try await runSearch(variables)
        var games: [Game] = []
        for el in data.arrDicts("elements") {
            let type = el.str("offerType") ?? ""
            if type != "BASE_GAME" && type != "EDITION" && type != "OTHERS" { continue }
            if let g = parseOffer(el, detailed: false) { games.append(g) }
        }
        return await enrichLocked(games)
    }

    // MARK: - Детали

    func details(ref: String) async throws -> Game? {
        let parts = ref.components(separatedBy: ":")
        guard parts.count >= 2, !parts[0].isEmpty, !parts[1].isEmpty else { return nil }
        let namespace = parts[0]
        let offerId = parts[1]
        if let ruGP = try await runOffer(namespace: namespace, offerId: offerId, country: "RU", locale: "ru-RU").flatMap({ parseOffer($0, detailed: true) }) {
            if ruGP.regionRestricted, let usOffer = try? await runOffer(namespace: namespace, offerId: offerId, country: "US", locale: "en-US"), let us = usOffer.flatMap({ parseOffer($0, detailed: true) }) {
                var g = ruGP
                g.priceText = us.priceText
                g.originalPriceText = us.originalPriceText
                g.finalPriceCents = us.finalPriceCents
                g.discountPercent = us.discountPercent
                g.currency = us.currency
                g.isFree = us.isFree
                g.available = us.available
                g.comingSoon = us.comingSoon
                g.convertedPriceText = await RateService.shared.convertToRub(us.finalPriceCents, us.currency)
                return g
            }
            var g = ruGP
            g.convertedPriceText = await RateService.shared.convertToRub(g.finalPriceCents, g.currency)
            return g
        }
        return nil
    }

    private func enrichLocked(_ games: [Game]) async -> [Game] {
        if !games.contains(where: { $0.regionRestricted }) { return games }
        var result: [Game] = []
        for game in games {
            guard game.regionRestricted, let ref = game.productId else {
                result.append(game)
                continue
            }
            let parts = ref.components(separatedBy: ":")
            guard parts.count >= 2, let offer = try? await runOffer(namespace: parts[0], offerId: parts[1], country: "US", locale: "en-US"), let us = offer.flatMap({ parseOffer($0, detailed: false) }) else {
                result.append(game)
                continue
            }
            if us.priceText != nil || us.isFree {
                var g = game
                g.priceText = us.priceText
                g.originalPriceText = us.originalPriceText
                g.finalPriceCents = us.finalPriceCents
                g.discountPercent = us.discountPercent
                g.currency = us.currency
                g.isFree = us.isFree
                g.available = us.available
                g.convertedPriceText = await RateService.shared.convertToRub(us.finalPriceCents, us.currency)
                result.append(g)
            } else {
                result.append(game)
            }
        }
        return result
    }

    // MARK: - Разбор

    private func parseOffer(_ el: JObj, detailed: Bool) -> Game? {
        guard let offerId = el.str("id"), let title = el.str("title") else { return nil }
        let namespace = el.str("namespace") ?? ""
        let offerType = el.str("offerType")
        let total = el.dict("price")?.dict("totalPrice")
        let currency = total?.str("currencyCode") ?? "RUB"
        let discountRaw = total?.dbl("discountPrice")
        let originalRaw = total?.dbl("originalPrice")
        let locked = (originalRaw ?? 0) >= lockPriceThreshold || (discountRaw ?? 0) >= lockPriceThreshold
        let hasPrice = total != nil && !locked
        let isFree = hasPrice && discountRaw == 0
        let promoFree = isFree && (originalRaw ?? 0) > 0
        var currentCents: Int? = nil
        if hasPrice {
            if isFree {
                currentCents = 0
            } else if let discountRaw, discountRaw > 0 {
                currentCents = Int(discountRaw)
            }
        }
        var originalCents: Int? = nil
        if let originalRaw, originalRaw > 0, (hasPrice || isFree) {
            originalCents = Int(originalRaw)
        }
        var discount = 0
        if let currentCents, currentCents > 0 {
            if promoFree { discount = 100 }
            else if let originalCents, originalCents > currentCents {
                discount = max(1, min(99, Int(((1.0 - Double(currentCents) / Double(originalCents)) * 100.0).rounded())))
            }
        }
        let isOther = offerType == "OTHERS"
        let freeLike = isFree || (!hasPrice && !locked && isOther)
        let releaseRaw = el.str("releaseDate")

        let images = el.arrDicts("keyImages")
        func imageUrl(_ type: String) -> String? {
            images.first { $0.str("type") == type }?.str("url")
        }
        let coverRaw = imageUrl("OfferImageWide") ?? imageUrl("DieselStoreFrontWide") ?? imageUrl("featuredMedia") ?? imageUrl("Thumbnail") ?? imageUrl("OfferImageTall")
        let cover = resizeImage(coverRaw, w: detailed ? 1280 : 420, h: detailed ? 720 : 236)
        var screenshots: [String] = []
        if detailed {
            var seen = Set<String>()
            for img in images where img.str("type") == "featuredMedia" || img.str("type") == "GalleryImage" {
                if let u = resizeImage(img.str("url"), w: 1280, h: 720), !seen.contains(u) {
                    seen.insert(u)
                    screenshots.append(u)
                }
            }
            screenshots = Array(screenshots.prefix(12))
        }
        let genres = Array(Set(el.arrDicts("tags").filter { $0.str("groupName") == "genre" }.compactMap { $0.str("name") }))
        var slug = el.str("productSlug")
        if slug == "{}" { slug = nil }
        if slug == nil { slug = el.str("urlSlug") }
        let description: String? = detailed ? cleanEpicMarkup(el.str("longDescription")) ?? el.str("description") : el.str("description")

        let appId = stableId("epic:" + offerId)
        let ref = namespace.isEmpty ? offerId : "\(namespace):\(offerId)"
        var priceText: String? = nil
        if !locked {
            if freeLike {
                priceText = "Бесплатно"
            } else if let currentCents, currentCents > 0 {
                priceText = Money.format(currentCents, currency)
            }
        }
        let finalCents: Int? = locked ? nil : (freeLike ? Optional(0) : currentCents)
        var g = Game(
            appId: appId,
            name: title,
            headerImage: cover,
            priceText: priceText,
            originalPriceText: discount > 0 ? Money.format(originalCents, currency) : nil,
            finalPriceCents: finalCents,
            discountPercent: discount,
            currency: currency,
            isFree: freeLike,
            available: !locked && (hasPrice || isOther),
            shortDescription: description,
            regionRestricted: locked,
            platform: .epic,
            productId: ref
        )
        g.comingSoon = !locked && !hasPrice && !isOther && isFutureDate(releaseRaw)
        g.developers = [el.str("developerDisplayName")].compactMap { $0 }
        g.publishers = [el.str("publisherDisplayName") ?? el.dict("seller")?.str("name")].compactMap { $0 }
        g.genres = genres
        g.screenshots = screenshots
        g.releaseDate = formatIsoDate(releaseRaw)
        g.platforms = ["PC"]
        if let slug, !slug.isEmpty { g.storeUrl = "\(storeBase)/p/\(slug)" } else { g.storeUrl = "\(storeBase)/" }
        return g
    }

    private func resizeImage(_ raw: String?, w: Int, h: Int) -> String? {
        guard let raw, !raw.isEmpty else { return nil }
        let full = raw.hasPrefix("//") ? "https:" + raw : raw
        let base = full.components(separatedBy: "?").first ?? full
        if !base.contains("epicgames.com") { return full }
        if base.contains("/spt-assets/") { return base + "?resize=1&w=\(w)&h=\(h)" }
        return base + "?w=\(w)&h=\(h)&resize=1&auto=webp"
    }

    private func cleanEpicMarkup(_ raw: String?) -> String? {
        guard let raw, !raw.isEmpty else { return nil }
        var s = raw.replacingOccurrences(of: "<!--.*?-->", with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "(?m)^#+\\s*", with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "\\n{3,}", with: "\n\n", options: .regularExpression)
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return s.isEmpty ? nil : s
    }

    private func formatIsoDate(_ raw: String?) -> String? {
        guard let raw, raw.count >= 10 else { return raw }
        let datePart = String(raw.prefix(10))
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: datePart) else { return raw }
        let out = DateFormatter()
        out.locale = Locale(identifier: "ru_RU")
        out.dateFormat = "d MMM yyyy"
        return out.string(from: date).replacingOccurrences(of: ".", with: "")
    }

    private func isFutureDate(_ raw: String?) -> Bool {
        guard let raw, raw.count >= 10 else { return false }
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: String(raw.prefix(10))) else { return false }
        return date > Date()
    }
}
