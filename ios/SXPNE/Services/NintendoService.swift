import Foundation

final class NintendoService {
    static let shared = NintendoService()

    private let ttl: TimeInterval = 300
    private let storeBase = "https://www.nintendo.com"
    private let imgBase = "https://assets.nintendo.com/image"
    private let priceApi = "https://api.ec.nintendo.com/v1/price"
    private let indexName = "store_all_products_en_us"

    // MARK: - Поиск

    func search(_ term: String) async throws -> [Game] {
        let q = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        let params = "query=\(urlEncode(q))&hitsPerPage=30&page=0&facetFilters=\(urlEncode(facetJson(["productType:Games"])))"
        let result = try await runAlgolia(params)
        return result.hits.compactMap { parseHit($0) }
    }

    // MARK: - Каталог

    func catalog(query: CatalogQuery, start: Int, count: Int = 50) async throws -> GamePage {
        let page = count > 0 ? start / count : 0
        let cacheKey = "nintendo.catalog.\(query.mode.rawValue)|\(query.genreId)|\(query.platformKey)|\(query.onlyFree)|\(start)|\(count)"
        if let cached = DataCache.shared.load(GamePage.self, forKey: cacheKey, ttl: ttl), cached.fresh {
            var p = cached.value
            p.fromCache = false
            return p
        }
        var filters: [String] = ["productType:Games"]
        if !query.genreId.isEmpty { filters.append("gameGenres.code:\(query.genreId)") }
        if !query.platformKey.isEmpty { filters.append("platform:\(query.platformKey)") }
        if query.mode == .specials { filters.append("priceRangeFilter:On sale") }
        else { filters.append("availability:New releases") }
        var params = "query=&hitsPerPage=\(count)&page=\(page)&facetFilters=\(urlEncode(facetJson(filters)))"
        if query.onlyFree { params += "&numericFilters=\(urlEncode("price.finalPrice=0"))" }
        do {
            let result = try await runAlgolia(params)
            let games = result.hits.compactMap { parseHit($0) }
            let hasMore = page + 1 < result.pages
            let pageObj = GamePage(games: games, totalCount: result.total, nextCursor: hasMore && !games.isEmpty ? "more" : nil, fromCache: false)
            if !games.isEmpty { DataCache.shared.store(pageObj, forKey: cacheKey) }
            return pageObj
        } catch {
            if let cached = DataCache.shared.load(GamePage.self, forKey: cacheKey, ttl: 86_400 * 30) {
                var p = cached.value
                p.fromCache = true
                return p
            }
            throw error
        }
    }

    // MARK: - Детали

    func details(nsuid: String, nameHint: String?) async throws -> Game? {
        let id = nsuid.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty else { return nil }
        var hit: JObj?
        if let name = nameHint, !name.isEmpty {
            let params = "query=\(urlEncode(name))&hitsPerPage=10&page=0&facetFilters=\(urlEncode(facetJson(["productType:Games"])))"
            if let result = try? await runAlgolia(params) {
                hit = result.hits.first { $0.str("nsuid") == id } ?? result.hits.first { ($0.str("title") ?? "").lowercased() == name.lowercased() }
            }
        }
        let fresh = try? await fetchPriceApi(nsuid: id)
        guard var game = hit.flatMap({ parseHit($0, largeCover: true) }) else {
            if let fresh {
                var g = Game(appId: stableId("nintendo:" + id), name: nameHint ?? "Nintendo eShop \(id)", headerImage: nil, priceText: nil, originalPriceText: nil, finalPriceCents: nil, discountPercent: 0, currency: "USD", isFree: false, available: false, platform: .nintendo, productId: id)
                g.storeUrl = "\(storeBase)/us/store/products/\(id)"
                applyFreshPrice(&g, fresh)
                return g
            }
            return nil
        }
        if let fresh { applyFreshPrice(&game, fresh) }
        return game
    }

    private struct NPrice {
        let finalCents: Int
        let regularCents: Int?
        let discountPercent: Int
        let isFree: Bool
    }

    private func fetchPriceApi(nsuid: String) async throws -> NPrice? {
        let text = try await HTTP.shared.getString("\(priceApi)?country=US&lang=en&ids=\(urlEncode(nsuid))")
        guard let obj = (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? JObj else { return nil }
        guard let item = obj.arrDicts("prices").first else { return nil }
        let status = item.str("sales_status") ?? ""
        if status.lowercased() == "not_found" { return nil }
        let regular = parseRawCents(item.dict("regular_price")?.str("raw_value"))
        let discount = parseRawCents(item.dict("discount_price")?.str("raw_value"))
        guard let finalCents = discount ?? regular else { return nil }
        let isFree = finalCents <= 0
        let regularCents = (regular ?? 0) > 0 ? regular : nil
        var percent = 0
        if !isFree, let regularCents, regularCents > finalCents, finalCents > 0 {
            percent = max(1, min(99, Int(((1.0 - Double(finalCents) / Double(regularCents)) * 100.0).rounded())))
        }
        return NPrice(finalCents: isFree ? 0 : finalCents, regularCents: percent > 0 ? regularCents : nil, discountPercent: percent, isFree: isFree)
    }

    private func applyFreshPrice(_ game: inout Game, _ price: NPrice) {
        game.priceText = price.isFree ? "Бесплатно" : Money.format(price.finalCents, "USD")
        game.originalPriceText = price.discountPercent > 0 ? Money.format(price.regularCents, "USD") : nil
        game.finalPriceCents = price.finalCents
        game.discountPercent = price.discountPercent
        game.currency = "USD"
        game.isFree = price.isFree
        game.available = true
    }

    private func parseRawCents(_ raw: String?) -> Int? {
        guard let raw else { return nil }
        guard let value = Double(raw.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")) else { return nil }
        return Int((value * 100.0).rounded())
    }

    // MARK: - Algolia

    private struct AlgoliaResult {
        let hits: [JObj]
        let total: Int
        let pages: Int
    }

    private func runAlgolia(_ params: String) async throws -> AlgoliaResult {
        guard !Secrets.algoliaAppId.isEmpty, !Secrets.algoliaApiKey.isEmpty else {
            throw HTTPError(message: "Поиск Nintendo недоступен: не настроен ключ Algolia")
        }
        let url = "https://\(Secrets.algoliaAppId)-dsn.algolia.net/1/indexes/*/queries"
        let body: JObj = ["requests": [["indexName": indexName, "params": params]]]
        let root = try await HTTP.shared.postJSON(url, body: body, headers: [
            "X-Algolia-API-Key": Secrets.algoliaApiKey,
            "X-Algolia-Application-Id": Secrets.algoliaAppId,
            "Origin": storeBase,
            "Referer": "\(storeBase)/us/"
        ])
        guard let obj = root as? JObj, let result = obj.arrDicts("results").first else {
            throw HTTPError(message: "Не удалось разобрать каталог Nintendo eShop")
        }
        return AlgoliaResult(hits: result.arrDicts("hits"), total: result.int("nbHits") ?? 0, pages: result.int("nbPages") ?? 0)
    }

    private func facetJson(_ filters: [String]) -> String {
        let parts = filters.map { "[\"\($0)\"]" }
        return "[" + parts.joined(separator: ",") + "]"
    }

    // MARK: - Разбор

    private func parseHit(_ hit: JObj, largeCover: Bool = false) -> Game? {
        guard let nsuid = hit.str("nsuid") ?? hit.str("objectID") ?? hit.str("sku"), let rawTitle = hit.str("title") else { return nil }
        let price = hit.dict("price")
        let regCents = price?.dbl("regPrice").map { Int(($0 * 100.0).rounded()) }.flatMap { $0 > 0 ? $0 : nil }
        let finalCents = price?.dbl("finalPrice").map { Int(($0 * 100.0).rounded()) }
        let discounted = price?.bool("discounted") == true
        let percentOff = price?.dbl("percentOff")
        let isFree = (finalCents ?? 1) <= 0 && finalCents != nil
        var discount = 0
        if !isFree && discounted {
            if let percentOff {
                discount = max(1, min(99, Int(percentOff.rounded())))
            } else if let regCents, let finalCents, regCents > finalCents, finalCents > 0 {
                discount = max(1, min(99, Int(((1.0 - Double(finalCents) / Double(regCents)) * 100.0).rounded())))
            }
        }
        let originalCents = discount > 0 ? regCents : nil
        let availability = hit.str("availability") ?? ""
        let comingSoon = availability.lowercased() == "coming soon" || availability.lowercased() == "pre-order"
        var corePlatforms = hit.arrStrings("corePlatforms")
        if corePlatforms.isEmpty, let p = hit.str("platform") { corePlatforms = [p] }
        let genreCodes = hit.arrDicts("gameGenres").compactMap { $0.str("code") }
        let genreLabels = hit.arrStrings("gameGenreLabels")
        let genres: [String] = genreCodes.isEmpty ? genreLabels : genreCodes.map { nintendoGenreLabel($0) }
        let rating = hit.dict("contentRating")
        var ageRating: String?
        if let label = rating?.str("label") {
            if let system = rating?.str("system") { ageRating = "\(label) (\(system))" } else { ageRating = label }
        }
        let storePath = hit.str("url")
        let storeUrl: String
        if let storePath {
            storeUrl = storePath.hasPrefix("http") ? storePath : storeBase + (storePath.hasPrefix("/") ? storePath : "/" + storePath)
        } else {
            storeUrl = "\(storeBase)/us/store/products/\(nsuid)"
        }
        let priceText: String?
        if isFree { priceText = "Бесплатно" }
        else if let finalCents { priceText = Money.format(finalCents, "USD") }
        else { priceText = nil }

        var g = Game(
            appId: stableId("nintendo:" + nsuid),
            name: cleanTitle(rawTitle),
            headerImage: coverUrl(hit, large: largeCover),
            priceText: priceText,
            originalPriceText: discount > 0 ? Money.format(originalCents, "USD") : nil,
            finalPriceCents: isFree ? 0 : finalCents,
            discountPercent: discount,
            currency: "USD",
            isFree: isFree,
            available: finalCents != nil || isFree || comingSoon,
            shortDescription: hit.str("description"),
            comingSoon: comingSoon,
            platform: .nintendo,
            productId: nsuid
        )
        g.developers = [hit.str("softwareDeveloper")].compactMap { $0 }
        g.publishers = [hit.str("softwarePublisher")].compactMap { $0 }
        g.genres = genres
        g.screenshots = galleryUrls(hit)
        g.releaseDate = formatDate(hit.str("releaseDate"))
        g.supportedPlatforms = corePlatforms
        g.platforms = corePlatforms
        g.storeUrl = storeUrl
        g.ageRating = ageRating
        g.nsoFeatures = hit.str("nsoFeatures") ?? hit.str("nsoFeaturesFilter")
        return g
    }

    private func coverUrl(_ hit: JObj, large: Bool) -> String? {
        let w = large ? 1280 : 320
        let h = large ? 720 : 180
        if let image = hit.str("productImage") {
            if image.hasPrefix("http") { return image }
            return "\(imgBase)/upload/w_\(w),h_\(h),c_fill,q_auto,f_auto/" + (image.hasPrefix("/") ? String(image.dropFirst()) : image)
        }
        return hit.str("productImageSquare")
    }

    private func galleryUrls(_ hit: JObj) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for item in hit.arrDicts("productGallery") where (item.str("resourceType") ?? "").lowercased() == "image" {
            guard let pid = item.str("publicId") else { continue }
            let id = pid.hasPrefix("/") ? String(pid.dropFirst()) : pid
            let url = "\(imgBase)/upload/w_1280,q_auto,f_auto/\(id)"
            if !seen.contains(url) {
                seen.insert(url)
                out.append(url)
            }
        }
        return Array(out.prefix(12))
    }

    private func formatDate(_ raw: String?) -> String? {
        guard let raw, raw.count >= 10 else { return raw }
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: String(raw.prefix(10))) else { return raw }
        let out = DateFormatter()
        out.locale = Locale(identifier: "ru_RU")
        out.dateFormat = "d MMM yyyy"
        return out.string(from: date).replacingOccurrences(of: ".", with: "")
    }

    private func nintendoGenreLabel(_ code: String) -> String {
        switch code {
        case "ACTION": return "Экшен"
        case "ADVENTURE": return "Приключения"
        case "ROLE_PLAYING": return "Ролевые игры"
        case "SHOOTING": return "Шутеры"
        case "SIMULATION": return "Симуляторы"
        case "STRATEGY": return "Стратегии"
        case "RACING": return "Гонки"
        case "SPORTS": return "Спорт"
        case "PUZZLE": return "Головоломки"
        case "FIGHTING": return "Файтинги"
        case "PARTY": return "Вечеринка"
        case "MUSIC": return "Музыка"
        case "TABLETOP": return "Настольные"
        case "EDUCATION": return "Обучение"
        case "TRAINING": return "Тренировка"
        default: return code
        }
    }
}
