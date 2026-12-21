import Foundation

final class SteamService {
    static let shared = SteamService()

    private let ttl: TimeInterval = 300
    private let base = "https://store.steampowered.com"

    // MARK: - Поиск

    func search(_ term: String) async throws -> [Game] {
        let q = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        let ruURL = "\(base)/api/storesearch/?term=\(urlEncode(q))&cc=ru&l=russian"
        let usURL = "\(base)/api/storesearch/?term=\(urlEncode(q))&cc=us&l=english"
        async let ruRoot = fetchOptional(ruURL)
        async let usRoot = fetchOptional(usURL)
        let (ru, us) = await (ruRoot, usRoot)
        if ru == nil && us == nil {
            throw HTTPError(message: "Не удалось выполнить поиск в Steam. Проверьте подключение к интернету.")
        }
        let ruGames = parseStoreSearch(ru)
        let usGames = parseStoreSearch(us)
        var merged: [Int: Game] = [:]
        var order: [Int] = []
        for g in ruGames {
            merged[g.appId] = g
            order.append(g.appId)
        }
        for var g in usGames where merged[g.appId] == nil {
            g.regionRestricted = true
            g.available = true
            if g.priceText != nil || g.isFree {
                g.convertedPriceText = await RateService.shared.convertToRub(g.finalPriceCents, g.currency)
            }
            merged[g.appId] = g
            order.append(g.appId)
        }

        let need = ruGames.filter { $0.priceText == nil && !$0.isFree }.prefix(6).map { $0.appId }
        if !need.isEmpty {
            var resolved: [Int: Game] = [:]
            await withTaskGroup(of: (Int, Game?).self) { group in
                for id in need {
                    group.addTask { (id, try? await self.resolveRuGame(appId: id)) }
                }
                for await (id, game) in group {
                    if let game { resolved[id] = game }
                }
            }
            for id in order {
                if let r = resolved[id] { merged[id] = r }
            }
        }
        return order.compactMap { merged[$0] }
    }

    private func fetchOptional(_ url: String) async -> Any? {
        try? await HTTP.shared.getJSON(url)
    }

    private func parseStoreSearch(_ root: Any?) -> [Game] {
        guard let obj = root as? JObj else { return [] }
        var games: [Game] = []
        for item in obj.arrDicts("items") {
            guard let id = item.int("id"), let name = item.str("name") else { continue }
            let price = item.dict("price")
            let currency = price?.str("currency") ?? "RUB"
            let finalCents = price?.int("final")
            let initialCents = price?.int("initial")
            let discount = price?.int("discount_percent") ?? 0
            let isFree = finalCents == 0
            var g = Game(
                appId: id,
                name: name,
                headerImage: item.str("tiny_image") ?? "https://cdn.akamai.steamstatic.com/steam/apps/\(id)/header.jpg",
                priceText: isFree ? "Бесплатно" : Money.format(finalCents, currency),
                originalPriceText: discount > 0 ? Money.format(initialCents, currency) : nil,
                finalPriceCents: finalCents,
                discountPercent: discount,
                currency: currency,
                isFree: isFree,
                available: finalCents != nil,
                platform: .steam
            )
            g.storeUrl = "\(base)/app/\(id)/"
            games.append(g)
        }
        return games
    }

    private func resolveRuGame(appId: Int) async throws -> Game? {
        let root = try await HTTP.shared.getJSON("\(base)/api/appdetails?appids=\(appId)&cc=ru&l=russian")
        guard let entry = (root as? JObj)?.dict(String(appId)) else { return nil }
        if entry.bool("success") != true {
            return try await restrictedGame(appId: appId)
        }
        guard let data = entry.dict("data") else { return nil }
        if data.bool("is_free") == true {
            var g = gameFromAppDetails(appId: appId, data: data, regionRestricted: false)
            g.isFree = true
            g.priceText = "Бесплатно"
            g.finalPriceCents = 0
            g.available = true
            return g
        }
        if data.dict("price_overview") != nil {
            return gameFromAppDetails(appId: appId, data: data, regionRestricted: false)
        }
        if data.dict("release_date")?.bool("coming_soon") == true {
            var g = gameFromAppDetails(appId: appId, data: data, regionRestricted: false)
            g.comingSoon = true
            return g
        }
        return try await restrictedGame(appId: appId)
    }

    private func restrictedGame(appId: Int) async throws -> Game? {
        let root = try await HTTP.shared.getJSON("\(base)/api/appdetails?appids=\(appId)&cc=us&l=russian")
        guard let entry = (root as? JObj)?.dict(String(appId)), entry.bool("success") == true, let data = entry.dict("data") else {
            return nil
        }
        var g = gameFromAppDetails(appId: appId, data: data, regionRestricted: true)
        g.convertedPriceText = await RateService.shared.convertToRub(g.finalPriceCents, g.currency)
        return g
    }

    private func gameFromAppDetails(appId: Int, data: JObj, regionRestricted: Bool) -> Game {
        let price = data.dict("price_overview")
        let isFree = data.bool("is_free") == true
        let currency = price?.str("currency")
        let finalCents = price?.int("final")
        let initialCents = price?.int("initial")
        let discount = price?.int("discount_percent") ?? 0
        let finalFormatted = price?.str("final_formatted")
        let initialFormatted = price?.str("initial_formatted")
        let release = data.dict("release_date")
        let languages = data.str("supported_languages") ?? ""
        var g = Game(
            appId: data.int("steam_appid") ?? appId,
            name: data.str("name") ?? "Steam \(appId)",
            headerImage: data.str("header_image") ?? "https://cdn.akamai.steamstatic.com/steam/apps/\(appId)/header.jpg",
            priceText: isFree ? "Бесплатно" : (finalFormatted ?? Money.format(finalCents, currency)),
            originalPriceText: discount > 0 ? (initialFormatted ?? Money.format(initialCents, currency)) : nil,
            finalPriceCents: isFree ? 0 : finalCents,
            discountPercent: discount,
            currency: currency ?? "RUB",
            isFree: isFree,
            available: isFree || price != nil,
            shortDescription: data.str("short_description"),
            regionRestricted: regionRestricted,
            comingSoon: release?.bool("coming_soon") == true,
            platform: .steam
        )
        g.developers = data.arrStrings("developers")
        g.publishers = data.arrStrings("publishers")
        g.genres = data.arrDicts("genres").compactMap { $0.str("description") }
        g.metacritic = data.dict("metacritic")?.int("score")
        g.screenshots = data.arrDicts("screenshots").compactMap { $0.str("path_full") ?? $0.str("path_thumbnail") }
        g.releaseDate = release?.str("date")
        let lowLang = languages.lowercased()
        g.hasRussian = lowLang.contains("русск") || lowLang.contains("russian")
        g.storeUrl = "\(base)/app/\(g.appId)/"
        return g
    }

    // MARK: - Каталог

    func catalog(platform: GamePlatform, query: CatalogQuery, start: Int, count: Int = 50) async throws -> GamePage {
        let specials = query.mode == .specials
        let sortBy: String
        switch query.sort {
        case .default: sortBy = specials ? "Discount_DESC" : "Released_DESC"
        case .discount: sortBy = "Discount_DESC"
        case .priceAsc: sortBy = "Price_ASC"
        case .priceDesc: sortBy = "Price_DESC"
        case .newest: sortBy = "Released_DESC"
        }
        let cacheKey = "steam.catalog.\(query.cacheKey).\(start).\(count)"
        if let cached = DataCache.shared.load(GamePage.self, forKey: cacheKey, ttl: ttl), cached.fresh {
            var page = cached.value
            page.fromCache = false
            return page
        }
        var comps = URLComponents(string: "\(base)/search/results/")!
        var items: [URLQueryItem] = [
            URLQueryItem(name: "query", value: ""),
            URLQueryItem(name: "start", value: String(start)),
            URLQueryItem(name: "count", value: String(count)),
            URLQueryItem(name: "sort_by", value: sortBy),
            URLQueryItem(name: "cc", value: "ru"),
            URLQueryItem(name: "l", value: "russian"),
            URLQueryItem(name: "infinite", value: "1")
        ]
        if specials { items.append(URLQueryItem(name: "specials", value: "1")) }
        let tags = query.onlyFree ? "113" : query.genreId
        if !tags.isEmpty { items.append(URLQueryItem(name: "tags", value: tags)) }
        if !query.platformKey.isEmpty { items.append(URLQueryItem(name: "os", value: query.platformKey)) }
        if !query.languageCode.isEmpty { items.append(URLQueryItem(name: "supportedlang", value: query.languageCode)) }
        comps.queryItems = items
        guard let url = comps.url else { throw HTTPError(message: "Некорректный адрес") }
        do {
            let root = try await HTTP.shared.getJSON(url.absoluteString)
            let obj = root as? JObj
            let html = obj?.str("results_html") ?? ""
            let total = obj?.int("total_count") ?? 0
            let games = parseSearchHtml(html)
            let page = GamePage(games: games, totalCount: total, nextCursor: (start + games.count < total && !games.isEmpty) ? "more" : nil, fromCache: false)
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

    private func parseSearchHtml(_ html: String) -> [Game] {
        if html.isEmpty { return [] }
        let chunks = html.components(separatedBy: "search_result_row")
        var games: [Game] = []
        var seen = Set<Int>()
        for chunk in chunks.dropFirst() {
            guard let appIdText = firstGroup(in: chunk, pattern: "data-ds-appid=\"(\\d+)\""), let appId = Int(appIdText) else { continue }
            if seen.contains(appId) { continue }
            guard let rawTitle = firstGroup(in: chunk, pattern: "<span class=\"title\">([^<]*)</span>") else { continue }
            let title = decodeEntities(rawTitle).trimmingCharacters(in: .whitespacesAndNewlines)
            if title.isEmpty { continue }
            seen.insert(appId)

            var image = firstGroup(in: chunk, pattern: "search_capsule\">\\s*<img[^>]*src=\"([^\"]+)\"")
            if image == nil {
                image = firstGroup(in: chunk, pattern: "search_capsule\"[^>]*>\\s*<img[^>]*src=\"([^\"]+)\"")
            }
            let finalCents = firstGroup(in: chunk, pattern: "data-price-final=\"(\\d+)\"").flatMap { Int($0) }
            let discount = firstGroup(in: chunk, pattern: "data-discount=\"(\\d+)\"").flatMap { Int($0) } ?? 0
            let finalText = firstGroup(in: chunk, pattern: "class=\"discount_final_price[^\"]*\"[^>]*>([^<]*)<").map { decodeEntities($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            let originalText = firstGroup(in: chunk, pattern: "class=\"discount_original_price[^\"]*\"[^>]*>([^<]*)<").map { decodeEntities($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            let lowFinal = (finalText ?? "").lowercased()
            let isFree = finalCents == 0 || lowFinal.contains("бесплатно") || lowFinal.contains("free")

            var priceText: String? = nil
            if isFree {
                priceText = "Бесплатно"
            } else if let finalText, !finalText.isEmpty {
                priceText = finalText
            } else if let finalCents {
                priceText = Money.format(finalCents, "RUB")
            }
            var game = Game(
                appId: appId,
                name: title,
                headerImage: image.flatMap { decodeEntities($0) } ?? "https://cdn.akamai.steamstatic.com/steam/apps/\(appId)/header.jpg",
                priceText: priceText,
                originalPriceText: discount > 0 ? originalText : nil,
                finalPriceCents: finalCents,
                discountPercent: discount,
                currency: "RUB",
                isFree: isFree,
                available: finalCents != nil || finalText != nil,
                platform: .steam
            )
            game.storeUrl = "\(base)/app/\(appId)/"

            let platformClasses = allGroups(in: chunk, pattern: "platform_img ([a-z]+)")
            var platforms: [String] = []
            for cls in platformClasses {
                if cls == "win" && !platforms.contains("Windows") { platforms.append("Windows") }
                if cls == "mac" && !platforms.contains("macOS") { platforms.append("macOS") }
                if cls == "linux" && !platforms.contains("Linux") { platforms.append("Linux") }
            }
            game.platforms = platforms

            if let range = chunk.range(of: "search_review_summary") {
                let tail = String(chunk[range.lowerBound...].prefix(400))
                if let tooltip = firstGroup(in: tail, pattern: "data-tooltip-html=\"([^\"]*)\"") {
                    let decoded = decodeEntities(tooltip)
                    let parts = decoded.components(separatedBy: "<br>")
                    let label = parts.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    if !label.isEmpty { game.reviewLabel = label }
                    if let pct = firstGroup(in: decoded, pattern: "(\\d+)\\s*%").flatMap({ Int($0) }) { game.reviewPercent = pct }
                }
            }
            games.append(game)
        }
        return games
    }

    func freePromos() async throws -> [Game] {
        let url = "\(base)/search/results/?query=&start=0&count=50&sort_by=Released_DESC&specials=1&maxprice=free&cc=ru&l=russian&infinite=1"
        let root = try await HTTP.shared.getJSON(url)
        let html = (root as? JObj)?.str("results_html") ?? ""
        return parseSearchHtml(html)
    }

    // MARK: - Детали

    func details(appId: Int) async throws -> Game? {
        let root = try await HTTP.shared.getJSON("\(base)/api/appdetails?appids=\(appId)&cc=ru&l=russian")
        guard let entry = (root as? JObj)?.dict(String(appId)) else { return nil }
        if entry.bool("success") == true, let data = entry.dict("data") {
            if data.bool("is_free") == true {
                var g = gameFromAppDetails(appId: appId, data: data, regionRestricted: false)
                g.isFree = true
                g.priceText = "Бесплатно"
                g.finalPriceCents = 0
                return g
            }
            if data.dict("price_overview") != nil {
                return gameFromAppDetails(appId: appId, data: data, regionRestricted: false)
            }
            if data.dict("release_date")?.bool("coming_soon") == true {
                var g = gameFromAppDetails(appId: appId, data: data, regionRestricted: false)
                g.comingSoon = true
                return g
            }
        }
        return try await restrictedGame(appId: appId)
    }
}
