import Foundation

final class PlayStationService {
    static let shared = PlayStationService()

    private let ttl: TimeInterval = 300
    private let storeBase = "https://store.playstation.com"
    private let graphqlBase = "https://web.np.playstation.com/api/graphql/v1"
    private let country = "US"
    private let locale = "en-us"
    private let clientName = "@sie-ppr-web-store/app"
    private let clientVersion = "0.115.0"
    private let opSearch = "getSearchResults"
    private let opGrid = "categoryGridRetrieve"
    private let opCta = "productRetrieveForCtasWithPrice"
    private let catPs5 = "4cbf39e2-5749-4970-ba81-93a489e4570c"
    private let catPs4 = "44d8bb20-653e-431e-8ad0-c0a365f68d2f"
    private let catDeals = "3f772501-f6f8-49b7-abac-874a88ca4897"

    // MARK: - Поиск

    func search(_ term: String) async throws -> [Game] {
        let q = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        let variables: JObj = [
            "countryCode": country,
            "languageCode": "en",
            "nextCursor": "",
            "pageOffset": 0,
            "pageSize": 24,
            "searchTerm": q
        ]
        let root = try await graphql(operation: opSearch, hash: Secrets.psHashSearch, variables: variables)
        guard let payload = (root as? JObj)?.dict("data")?.dict("universalSearch") else { return [] }
        var games: [Game] = []
        for item in payload.arrDicts("results") {
            let type = item.str("__typename") ?? ""
            if type == "Product" {
                if let g = parseSearchProduct(item) { games.append(g) }
            } else if type == "Concept" {
                if let g = parseSearchConcept(item) { games.append(g) }
            }
        }
        return games
    }

    private func parseSearchProduct(_ p: JObj) -> Game? {
        guard let productId = p.str("id"), let name = p.str("name") else { return nil }
        return buildGame(productId: productId, name: name, priceObj: p.dict("price"), platforms: p.arrStrings("platforms"), media: p.arrDicts("media"), skus: p.arrDicts("skus"), conceptId: nil, personalizedMedia: p.dict("personalizedMeta")?.arrDicts("media") ?? [])
    }

    private func parseSearchConcept(_ c: JObj) -> Game? {
        guard let conceptId = c.str("id"), let name = c.str("name") else { return nil }
        let productId = c.arrDicts("products").first?.str("id") ?? conceptId
        return buildGame(productId: productId, name: name, priceObj: c.dict("price"), platforms: [], media: c.arrDicts("media"), skus: [], conceptId: conceptId, personalizedMedia: c.dict("personalizedMeta")?.arrDicts("media") ?? [])
    }

    // MARK: - Каталог

    func catalog(query: CatalogQuery, start: Int, count: Int = 50) async throws -> GamePage {
        let deals = query.mode == .specials
        let categoryId: String
        if deals { categoryId = catDeals }
        else if query.platformKey == "PS4" { categoryId = catPs4 }
        else { categoryId = catPs5 }
        let sortName = deals ? "sales30" : "productReleaseDate"
        var filters: [String] = []
        if !query.genreId.isEmpty { filters.append("productGenres:\(query.genreId)") }
        if !query.platformKey.isEmpty { filters.append("targetPlatforms:\(query.platformKey)") }
        if query.onlyFree { filters.append("webBasePrice:0-0") }

        let cacheKey = "ps.catalog.\(query.mode.rawValue)|\(query.genreId)|\(query.platformKey)|\(query.onlyFree)|\(start)|\(count)"
        if let cached = DataCache.shared.load(GamePage.self, forKey: cacheKey, ttl: ttl), cached.fresh {
            var page = cached.value
            page.fromCache = false
            return page
        }
        let variables: JObj = [
            "id": categoryId,
            "pageArgs": ["size": count, "offset": start],
            "sortBy": ["name": sortName, "isAscending": false],
            "filterBy": filters,
            "facetOptions": [],
            "maxResults": NSNull()
        ]
        do {
            let root = try await graphql(operation: opGrid, hash: Secrets.psHashGrid, variables: variables)
            guard let grid = (root as? JObj)?.dict("data")?.dict("categoryGridRetrieve") else {
                throw HTTPError(message: "Не удалось разобрать каталог PlayStation Store")
            }
            let total = grid.dict("pageInfo")?.int("totalCount") ?? 0
            var games: [Game] = []
            for product in grid.arrDicts("products") {
                guard let pid = product.str("id"), let name = product.str("name") else { continue }
                if let g = buildGame(productId: pid, name: name, priceObj: product.dict("price"), platforms: product.arrStrings("platforms"), media: product.arrDicts("media"), skus: product.arrDicts("skus"), conceptId: nil, personalizedMedia: []) {
                    games.append(g)
                }
            }
            let hasMore = start + games.count < total
            let page = GamePage(games: games, totalCount: total, nextCursor: (hasMore && !games.isEmpty) ? "more" : nil, fromCache: false)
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

    // MARK: - Детали

    func details(productId: String, nameHint: String? = nil) async throws -> Game? {
        let id = productId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty else { return nil }
        let price = try? await fetchCtaPrice(productId: id)
        if let price {
            guard let base = buildGame(productId: id, name: nameHint ?? "PlayStation \(id)", priceObj: nil, platforms: [], media: [], skus: [], conceptId: nil, personalizedMedia: []) else { return nil }
            return applyPrice(base, price)
        }
        return nil
    }

    private func applyPrice(_ game: Game, _ price: PsPrice) -> Game {
        var g = game
        g.priceText = price.isFree ? "Бесплатно" : Money.format(price.finalCents, price.currency)
        g.originalPriceText = price.discountPercent > 0 ? Money.format(price.baseCents, price.currency) : nil
        g.finalPriceCents = price.isFree ? 0 : price.finalCents
        g.discountPercent = price.discountPercent
        g.currency = price.currency
        g.isFree = price.isFree
        g.available = price.available || price.subscriptionIncluded
        g.subscriptionIncluded = price.subscriptionIncluded
        g.subscriptionNote = price.subscriptionNote
        return g
    }

    private func fetchCtaPrice(productId: String) async throws -> PsPrice? {
        let root = try await graphql(operation: opCta, hash: Secrets.psHashCta, variables: ["productId": productId], referer: "\(storeBase)/en-us/product/\(productId)")
        guard let product = (root as? JObj)?.dict("data")?.dict("productRetrieve") else { return nil }
        let ctas = product.arrDicts("webctas")
        let main = ctas.first { ($0.str("type") == "ADD_TO_CART" && $0.dict("meta")?.str("upSellService") == "NONE" && $0.dict("price") != nil) }
            ?? ctas.first { $0.str("type") == "ADD_TO_CART" && $0.dict("price") != nil }
            ?? ctas.first { $0.dict("meta")?.str("upSellService") == "NONE" && $0.dict("price") != nil }
            ?? ctas.first { $0.dict("price") != nil }
        guard let p = main?.dict("price") else { return nil }
        let base = p.int("basePriceValue")
        let disc = p.int("discountedValue")
        let currency = p.str("currencyCode") ?? "USD"
        let isFree = p.bool("isFree") == true
        var discount = 0
        if !isFree {
            if let pct = parseDiscountPercent(p.str("displayDiscountText")) { discount = pct }
            else if let pct = parseDiscountPercent(p.str("savingTag")) { discount = pct }
            else if let base, let disc, base > disc, disc > 0 {
                discount = max(1, min(99, Int(((1.0 - Double(disc) / Double(base)) * 100.0).rounded())))
            }
        }
        let finalCents: Int? = isFree ? 0 : (disc ?? nil)
        var originalCents: Int? = nil
        if discount > 0 {
            if let base, base > 0 { originalCents = base }
            else if let finalCents, finalCents > 0 { originalCents = Int((Double(finalCents) * 100.0 / Double(100 - discount)).rounded()) }
        }
        let branding = p.arrStrings("upsellServiceBranding")
        let tier = psPlusTier(branding: branding, upsellText: p.str("upsellText"))
        let available = isFree || ((finalCents ?? 0) > 0 || (finalCents == 0 && isFree))
        return PsPrice(baseCents: originalCents, finalCents: finalCents, currency: currency, discountPercent: discount, isFree: isFree, available: available, subscriptionIncluded: tier != nil && !isFree, subscriptionNote: tier.flatMap { $0.isEmpty ? nil : $0 })
    }

    // MARK: - Сборка карточки

    private struct PsPrice {
        let baseCents: Int?
        let finalCents: Int?
        let currency: String
        let discountPercent: Int
        let isFree: Bool
        let available: Bool
        var subscriptionIncluded: Bool = false
        var subscriptionNote: String? = nil
    }

    private func buildGame(productId: String, name: String, priceObj: JObj?, platforms: [String], media: [JObj], skus: [JObj], conceptId: String?, personalizedMedia: [JObj]) -> Game? {
        let price = parseListPrice(priceObj)
        var consoles: [String] = []
        for p in platforms {
            let n = normalizePlatform(p)
            if !n.isEmpty && !consoles.contains(n) { consoles.append(n) }
        }
        let preorder = skus.contains { ($0.str("type") ?? "").uppercased() == "PREORDER" }
        let mergedMedia = media + personalizedMedia
        let cover = pickCover(media) ?? pickCover(personalizedMedia)
        var seenShots = Set<String>()
        var screenshots: [String] = []
        for m in mergedMedia where m.str("role") == "SCREENSHOT" && m.str("type") == "IMAGE" {
            if let url = m.str("url"), !seenShots.contains(url) {
                seenShots.insert(url)
                screenshots.append(url)
            }
        }
        screenshots = Array(screenshots.prefix(12))
        let storeUrl: String
        if let conceptId, conceptId == productId {
            storeUrl = "\(storeBase)/en-us/concept/\(conceptId)"
        } else {
            storeUrl = "\(storeBase)/en-us/product/\(productId)"
        }
        var g = Game(
            appId: stableId("ps:" + productId),
            name: cleanTitle(name),
            headerImage: cover,
            priceText: price.isFree ? "Бесплатно" : (price.finalCents != nil ? Money.format(price.finalCents, price.currency) : nil),
            originalPriceText: (price.discountPercent > 0 && price.baseCents != nil) ? Money.format(price.baseCents, price.currency) : nil,
            finalPriceCents: price.isFree ? 0 : price.finalCents,
            discountPercent: price.discountPercent,
            currency: price.currency,
            isFree: price.isFree,
            available: price.available || price.subscriptionIncluded,
            comingSoon: preorder,
            platform: .playstation,
            productId: productId
        )
        g.supportedPlatforms = consoles
        g.platforms = consoles
        g.screenshots = screenshots
        g.storeUrl = storeUrl
        g.subscriptionIncluded = price.subscriptionIncluded
        g.subscriptionNote = price.subscriptionNote
        return g
    }

    private func parseListPrice(_ price: JObj?) -> PsPrice {
        guard let price else { return PsPrice(baseCents: nil, finalCents: nil, currency: "USD", discountPercent: 0, isFree: false, available: false) }
        let baseRaw = price.str("basePrice")
        let discRaw = price.str("discountedPrice")
        let discountText = price.str("discountText")
        let lowBase = (baseRaw ?? "").lowercased()
        let lowDisc = (discRaw ?? "").lowercased()
        let isFree = price.bool("isFree") == true || lowBase == "free" || lowDisc == "free"
        let base = parseMoney(baseRaw)
        let disc = parseMoney(discRaw)
        let unavailable = lowDisc.contains("unavailable") || lowBase.contains("unavailable")
        let currency = disc?.currency ?? base?.currency ?? "USD"
        let baseCents = (base?.cents ?? 0) > 0 ? base?.cents : nil
        let finalCents: Int? = isFree ? 0 : disc?.cents
        var discount = 0
        if !isFree {
            if let pct = parseDiscountPercent(discountText) { discount = pct }
            else if let pct = parseDiscountPercent(price.str("savingTag")) { discount = pct }
            else if let baseCents, let finalCents, baseCents > finalCents, finalCents > 0 {
                discount = max(1, min(99, Int(((1.0 - Double(finalCents) / Double(baseCents)) * 100.0).rounded())))
            }
        }
        var originalCents: Int? = nil
        if discount > 0 {
            if let baseCents { originalCents = baseCents }
            else if let finalCents, finalCents > 0 { originalCents = Int((Double(finalCents) * 100.0 / Double(100 - discount)).rounded()) }
        }
        let tier = psPlusTier(branding: price.arrStrings("upsellServiceBranding"), upsellText: price.str("upsellText"))
        let available = unavailable ? false : (isFree || finalCents != nil || tier != nil)
        return PsPrice(baseCents: originalCents, finalCents: finalCents, currency: currency, discountPercent: discount, isFree: isFree, available: available, subscriptionIncluded: tier != nil && !isFree, subscriptionNote: tier.flatMap { $0.isEmpty ? nil : $0 })
    }

    private func psPlusTier(branding: [String], upsellText: String?) -> String? {
        let hasPlus = branding.contains { $0.uppercased() == "PS_PLUS" || $0.uppercased().hasPrefix("PS_PLUS_") }
        if !hasPlus { return nil }
        let text = (upsellText ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty || text.lowercased().hasPrefix("save") { return nil }
        switch text.lowercased() {
        case "extra": return "Extra"
        case "premium": return "Premium"
        case "essential": return "Essential"
        case "deluxe": return "Deluxe"
        case "included": return ""
        default: return nil
        }
    }

    // MARK: - GraphQL

    private func graphql(operation: String, hash: String, variables: JObj, referer: String? = nil) async throws -> Any {
        guard !hash.isEmpty else {
            throw HTTPError(message: "PlayStation Store недоступен: не настроены ключи запросов")
        }
        guard let varsData = try? JSONSerialization.data(withJSONObject: variables), let vars = String(data: varsData, encoding: .utf8) else {
            throw HTTPError(message: "Ошибка запроса")
        }
        let extensions = "{\"persistedQuery\":{\"version\":1,\"sha256Hash\":\"\(hash)\"}}"
        let url = "\(graphqlBase)//op?operationName=\(operation)&variables=\(urlEncode(vars))&extensions=\(urlEncode(extensions))"
        let headers = [
            "content-type": "application/json",
            "Accept": "application/json, text/html;q=0.9, */*;q=0.8",
            "x-apollo-operation-name": operation,
            "apollo-require-preflight": "true",
            "apollographql-client-name": clientName,
            "apollographql-client-version": clientVersion,
            "X-PSN-Store-Locale-Override": locale,
            "Origin": storeBase,
            "Referer": referer ?? "\(storeBase)/en-us/"
        ]
        return try await HTTP.shared.getJSON(url, headers: headers)
    }

    // MARK: - Вспомогательное

    private func normalizePlatform(_ raw: String) -> String {
        let v = raw.trimmingCharacters(in: .whitespaces)
        let low = v.lowercased()
        if low == "ps5" || low.contains("playstation 5") || low.contains("ps 5") { return "PS5" }
        if low == "ps4" || low.contains("playstation 4") || low.contains("ps 4") { return "PS4" }
        if low == "ps3" || low.contains("playstation 3") { return "PS3" }
        return ""
    }

    private func pickCover(_ media: [JObj]) -> String? {
        let images = media.filter { $0.str("type") == "IMAGE" }
        let preferred = ["SIXTEEN_BY_NINE_BANNER", "EDITION_KEY_ART", "GAMEHUB_COVER_ART", "FOUR_BY_THREE_BANNER", "HERO", "PORTRAIT_BANNER", "BASE_KEY_ART", "TITLE_ART", "PACKSHOT", "BACKGROUND"]
        for role in preferred {
            if let url = images.first(where: { $0.str("role") == role })?.str("url") { return url }
        }
        return images.first?.str("url")
    }

    private func parseDiscountPercent(_ text: String?) -> Int? {
        guard let text, text.contains("%") else { return nil }
        guard let number = firstGroup(in: text, pattern: "(\\d{1,3})\\s*%").flatMap({ Int($0) }) else { return nil }
        return max(1, min(99, number))
    }

    private struct MoneyValue {
        let cents: Int
        let currency: String
    }

    private func parseMoney(_ raw: String?) -> MoneyValue? {
        guard let raw else { return nil }
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\u{00A0}", with: " ")
            .replacingOccurrences(of: "\u{202F}", with: " ")
            .replacingOccurrences(of: "\u{200B}", with: "")
        if s.isEmpty { return nil }
        let low = s.lowercased()
        if low == "free" || low.contains("unavailable") || low.contains("not available") || low == "included" { return nil }
        guard let number = firstGroup(in: s, pattern: "(\\d[\\d\\s.,]*\\d|\\d)") else { return nil }
        var currency = "USD"
        if s.contains("$") || low.contains("usd") { currency = "USD" }
        else if s.contains("£") || low.contains("gbp") { currency = "GBP" }
        else if s.contains("€") || low.contains("eur") { currency = "EUR" }
        else if s.contains("₽") || low.contains("rub") { currency = "RUB" }
        else if s.contains("¥") || low.contains("jpy") { currency = "JPY" }
        var cleaned = number.replacingOccurrences(of: " ", with: "")
        let lastComma = cleaned.lastIndex(of: ",")
        let lastDot = cleaned.lastIndex(of: ".")
        if lastComma != nil && lastDot != nil {
            if let c = lastComma, let d = lastDot, c > d {
                cleaned = cleaned.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
            } else {
                cleaned = cleaned.replacingOccurrences(of: ",", with: "")
            }
        } else if lastComma != nil {
            cleaned = cleaned.replacingOccurrences(of: ",", with: ".")
        }
        guard let value = Double(cleaned) else { return nil }
        return MoneyValue(cents: Int((value * 100.0).rounded()), currency: currency)
    }
}
