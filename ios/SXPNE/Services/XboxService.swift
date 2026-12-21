import Foundation

final class XboxService {
    static let shared = XboxService()

    private let ttl: TimeInterval = 300
    private let edgeBase = "https://storeedgefd.dsx.mp.microsoft.com"
    private let displayBase = "https://displaycatalog.mp.microsoft.com"
    private let storeBase = "https://www.microsoft.com/ru-ru"

    private let defaultImage = "https://store-images.s-microsoft.com/image/apps.21506.14409264912973355.6b3d4f5b-6f2f-4f5f-9c3e-1c5d8f0b7a11"

    // MARK: - Поиск

    func search(_ term: String) async throws -> [Game] {
        let q = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        async let ruRoot = fetchOptional("\(edgeBase)/v9.0/search?market=RU&locale=ru-RU&query=\(urlEncode(q))&deviceFamily=Windows.Xbox&mediaType=games")
        async let usRoot = fetchOptional("\(edgeBase)/v9.0/search?market=US&locale=en-US&query=\(urlEncode(q))&deviceFamily=Windows.Xbox&mediaType=games")
        let (ru, us) = await (ruRoot, usRoot)
        if ru == nil && us == nil {
            throw HTTPError(message: "Не удалось выполнить поиск в Microsoft Store. Проверьте подключение к интернету.")
        }
        let ruGames = extractSearchPayload(ru)?.arrDicts("SearchResults").compactMap { parseSearchCard($0) } ?? []
        let usGames = extractSearchPayload(us)?.arrDicts("SearchResults").compactMap { parseSearchCard($0) } ?? []
        let ruIds = Set(ruGames.compactMap { $0.productId })
        var result = ruGames
        for var g in usGames {
            guard let pid = g.productId, !ruIds.contains(pid) else { continue }
            g.regionRestricted = true
            g.convertedPriceText = await RateService.shared.convertToRub(g.finalPriceCents, g.currency)
            result.append(g)
        }
        return result
    }

    private func fetchOptional(_ url: String) async -> Any? {
        try? await HTTP.shared.getJSON(url)
    }

    private func extractSearchPayload(_ root: Any?) -> JObj? {
        if let obj = root as? JObj {
            if obj["SearchResults"] != nil { return obj }
            if let payload = obj.dict("Payload"), payload["SearchResults"] != nil { return payload }
            return nil
        }
        if let arr = root as? [Any] {
            for el in arr {
                if let found = extractSearchPayload(el) { return found }
            }
        }
        return nil
    }

    private func parseSearchCard(_ c: JObj) -> Game? {
        guard let productId = c.str("ProductId"), let title = c.str("Title") else { return nil }
        let images = c.arrDicts("Images")
        let imageObj = images.first { $0.str("ImageType") == "Poster" } ?? images.first
        let image = resized(imageObj?.str("Url"), w: 420, h: 236)

        let displayPrice = c.rawStr("DisplayPrice") ?? ""
        let low = displayPrice.lowercased()
        let priceValue = c.dbl("Price").map { Int(($0 * 100.0).rounded()) }
        let sku = c.arrDicts("SkusSummary").first
        let msrpValue = sku?.dbl("MSRP").map { Int(($0 * 100.0).rounded()) }
        var msrp: Int? = nil
        if let msrpValue, msrpValue > 0 { msrp = msrpValue } else { msrp = parsePriceString(sku?.str("DisplayMSRP"))?.cents }
        let sales = sku?.arrDicts("SalePrices") ?? []
        var saleCents: Int?
        var hasFreeSale = false
        for s in sales where s.str("BadgeId") != "gamepass" {
            if let p = s.dbl("Price") {
                if p <= 0 { hasFreeSale = true }
                else if saleCents == nil { saleCents = Int((p * 100.0).rounded()) }
            } else if let parsed = parsePriceString(s.str("DisplayPrice")) {
                if parsed.cents <= 0 { hasFreeSale = true }
                else if saleCents == nil { saleCents = parsed.cents }
            }
        }
        let displayFree = low.contains("бесплатно") || low.contains("free")
        let displayIncluded = low.contains("включено") || low.contains("included")
        let currentCents: Int? = saleCents ?? priceValue.flatMap { $0 > 0 ? $0 : nil }
        let isFree = currentCents == nil && (displayFree || hasFreeSale || (displayPrice.isEmpty && priceValue == 0))
        let included = currentCents == nil && !isFree && displayIncluded
        let strikeCents = parsePriceString(c.str("StrikethroughPrice"))?.cents
        var originalCents: Int?
        if let currentCents {
            if let base = msrp ?? strikeCents, base > currentCents { originalCents = base }
        }
        var discount = 0
        if let currentCents, let originalCents, currentCents > 0, originalCents > currentCents {
            discount = max(1, min(99, Int(((1.0 - Double(currentCents) / Double(originalCents)) * 100.0).rounded())))
        }
        let priceText: String
        if let currentCents {
            priceText = Money.format(currentCents, "USD")
        } else if isFree {
            priceText = "Бесплатно"
        } else if included {
            priceText = "Включено"
        } else {
            priceText = displayPrice
        }
        var g = Game(
            appId: stableId(productId),
            name: title,
            headerImage: image,
            priceText: priceText.isEmpty ? nil : priceText,
            originalPriceText: discount > 0 ? Money.format(originalCents, "USD") : nil,
            finalPriceCents: currentCents ?? (isFree ? Optional(0) : nil),
            discountPercent: discount,
            currency: "USD",
            isFree: isFree,
            available: currentCents != nil || isFree || included,
            shortDescription: c.str("LongDescription"),
            platform: .xbox,
            productId: productId
        )
        g.developers = []
        g.publishers = [c.str("PublisherName")].compactMap { $0 }
        g.genres = c.arrStrings("Categories")
        g.releaseDate = c.str("ReleaseDate")
        let devices = parseDevices(c.str("AvailableDevicesNarratorText") ?? c.str("AvailableDevicesDisplayText"))
        g.supportedPlatforms = devices
        g.platforms = devices.filter { $0.lowercased() == "pc" }
        g.storeUrl = storeUrl(productId)
        g.subscriptionIncluded = included
        return g
    }

    private func parseDevices(_ raw: String?) -> [String] {
        guard let raw, !raw.isEmpty else { return [] }
        let low = raw.lowercased()
        var out: [String] = []
        if low.contains("xbox series") { out.append("Xbox Series X|S") }
        if low.contains("xbox one") { out.append("Xbox One") }
        if low.contains("pc") || low.contains("windows") { out.append("PC") }
        return out
    }

    // MARK: - Каталог

    func catalog(query: CatalogQuery, start: Int, count: Int = 50) async throws -> GamePage {
        let genreValue = query.genreId
        if genreValue.hasPrefix("search:") {
            return try await searchCatalogPage(term: String(genreValue.dropFirst("search:".count)), dealsOnly: query.mode == .specials, query: query, start: start, count: count)
        }
        let genreDeals = genreValue == "deals"
        let deals = genreDeals || query.mode == .specials
        let device = query.platformKey == "pc" ? "pc" : "xbox"
        let path: String
        if query.onlyFree { path = "top-free/games/\(device)" }
        else if deals { path = "deals/games/\(device)" }
        else { path = "new/games/\(device)" }

        let cacheKey = "xbox.catalog.\(query.mode.rawValue)|\(genreValue)|\(device)|\(query.onlyFree)|\(start)|\(count)"
        if let cached = DataCache.shared.load(GamePage.self, forKey: cacheKey, ttl: ttl), cached.fresh {
            var page = cached.value
            page.fromCache = false
            return page
        }
        var url = "\(storeBase)/store/\(path)?skip=\(start)"
        if genreValue.hasPrefix("category:") {
            let category = String(genreValue.dropFirst("category:".count))
            url += "&category=\(urlEncode(category))"
        }
        do {
            let html = try await HTTP.shared.getString(url)
            guard let list = extractListJson(html) else { throw HTTPError(message: "Не удалось разобрать каталог Xbox") }
            let total = list.int("totalProducts") ?? 0
            let games = list.arrDicts("cards").compactMap { parseListCard($0) }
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

    private func searchCatalogPage(term: String, dealsOnly: Bool, query: CatalogQuery, start: Int, count: Int) async throws -> GamePage {
        let url = "\(edgeBase)/v9.0/search?market=RU&locale=ru-RU&query=\(urlEncode(term))&deviceFamily=Windows.Xbox&mediaType=games"
        let root = try await HTTP.shared.getJSON(url)
        var games = extractSearchPayload(root)?.arrDicts("SearchResults").compactMap { parseSearchCard($0) } ?? []
        if dealsOnly { games = games.filter { $0.hasDiscount } }
        if query.onlyFree { games = games.filter { $0.isFree } }
        let slice = Array(games.dropFirst(start).prefix(count))
        return GamePage(games: slice, totalCount: games.count, nextCursor: nil, fromCache: false)
    }

    private func extractListJson(_ html: String) -> JObj? {
        let marker = "window.__List__="
        guard let startRange = html.range(of: marker) else { return nil }
        let tail = html[startRange.upperBound...]
        let endIndex = tail.range(of: "</script>")?.lowerBound ?? tail.endIndex
        var raw = String(tail[..<endIndex]).trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.hasSuffix(";") { raw.removeLast() }
        guard let data = raw.data(using: .utf8) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? JObj
    }

    private func parseListCard(_ c: JObj) -> Game? {
        guard let productId = c.str("productId") ?? c.str("ProductId"), let title = c.str("title") else { return nil }
        let image = resized(c.dict("image")?.str("uri"), w: 420, h: 236)
        let price = c.dict("price")
        let currentRaw = price?.str("currentPrice") ?? ""
        let originalRaw = price?.str("originalPrice") ?? ""
        let low = currentRaw.lowercased()
        let free = low.contains("бесплатно") || low.contains("free")
        let included = low.contains("включено") || low.contains("included")
        let cur = parsePriceString(currentRaw)
        let orig = parsePriceString(originalRaw)
        let currency = cur?.currency ?? orig?.currency ?? "USD"
        var currentCents: Int?
        if !free && !included, let cur, cur.cents > 0 { currentCents = cur.cents }
        var originalCents: Int?
        if let currentCents, let orig, orig.cents > currentCents { originalCents = orig.cents }
        var discount = 0
        if let currentCents, let originalCents {
            discount = max(1, min(99, Int(((1.0 - Double(currentCents) / Double(originalCents)) * 100.0).rounded())))
        }
        let priceText: String
        if let currentCents { priceText = Money.format(currentCents, currency) }
        else if free { priceText = "Бесплатно" }
        else if included { priceText = "Включено" }
        else { priceText = currentRaw }

        let pdp = c.str("pdpUri") ?? ""
        let isPc = pdp.contains("/store/detail/") || pdp.contains("/store/product/")
        var g = Game(
            appId: stableId(productId),
            name: title,
            headerImage: image,
            priceText: priceText.isEmpty ? nil : priceText,
            originalPriceText: discount > 0 ? Money.format(originalCents, currency) : nil,
            finalPriceCents: currentCents ?? (free ? Optional(0) : nil),
            discountPercent: discount,
            currency: currency,
            isFree: free,
            available: currentCents != nil || free || included,
            platform: .xbox,
            productId: productId
        )
        g.subscriptionIncluded = included
        g.supportedPlatforms = isPc ? ["PC"] : []
        g.platforms = g.supportedPlatforms
        g.storeUrl = pdp.isEmpty ? storeUrl(productId) : (pdp.hasPrefix("http") ? pdp : "https://www.microsoft.com" + pdp)
        if let desc = c.dict("description") {
            g.shortDescription = desc.arrStrings("full").first ?? desc.arrStrings("visibleText").first
        } else {
            g.shortDescription = c.str("description")
        }
        return g
    }

    // MARK: - Детали

    func details(productId: String) async throws -> Game? {
        let root = try await HTTP.shared.getJSON("\(displayBase)/v7.0/products?bigIds=\(urlEncode(productId))&market=RU&languages=ru-RU")
        let products = (root as? JObj)?.arrDicts("Products") ?? []
        let ru = products.compactMap { parseProduct($0) }.first
        if let ru {
            let known = ru.available || ru.regionRestricted || ru.comingSoon || ru.isFree || ru.priceText != nil || ru.subscriptionIncluded
            if known {
                var g = ru
                g.convertedPriceText = await RateService.shared.convertToRub(g.finalPriceCents, g.currency)
                return g
            }
        }
        if let us = try? await fetchUsProduct(productId) {
            var g = us
            g.regionRestricted = true
            g.available = true
            g.convertedPriceText = await RateService.shared.convertToRub(g.finalPriceCents, g.currency)
            return g
        }
        return ru
    }

    private func fetchUsProduct(_ productId: String) async throws -> Game? {
        let root = try await HTTP.shared.getJSON("\(displayBase)/v7.0/products?bigIds=\(urlEncode(productId))&market=US&languages=en-US")
        let products = (root as? JObj)?.arrDicts("Products") ?? []
        return products.compactMap { parseProduct($0) }.first
    }

    private struct SkuPrice {
        let currentCents: Int
        let originalCents: Int?
        let currency: String
        let isFree: Bool
    }

    private func skuPrice(_ displaySku: JObj) -> SkuPrice? {
        var free: SkuPrice?
        for availability in displaySku.arrDicts("Availabilities") {
            let actions = availability.arrStrings("Actions")
            guard let price = availability.dict("OrderManagementData")?.dict("Price"), let list = price.dbl("ListPrice") else { continue }
            let currency = price.str("CurrencyCode") ?? "USD"
            let purchasable = actions.contains("Purchase")
            if list > 0 {
                let current = Int((list * 100.0).rounded())
                var original: Int?
                if let msrp = price.dbl("MSRP") {
                    let m = Int((msrp * 100.0).rounded())
                    if m > current { original = m }
                }
                return SkuPrice(currentCents: current, originalCents: original, currency: currency, isFree: false)
            }
            if purchasable && free == nil {
                free = SkuPrice(currentCents: 0, originalCents: nil, currency: currency, isFree: true)
            }
        }
        return free
    }

    private func parseProduct(_ p: JObj) -> Game? {
        guard let productId = p.str("ProductId") else { return nil }
        let preferredSkuId = p.str("PreferredSkuId")
        guard let lp = p.arrDicts("LocalizedProperties").first, let title = lp.str("ProductTitle") else { return nil }
        let props = p.dict("Properties")
        let market = p.arrDicts("MarketProperties").first
        let images = lp.arrDicts("Images")
        func imageUri(_ purpose: String) -> String? {
            images.first { $0.str("ImagePurpose") == purpose }?.str("Uri")
        }
        let coverRaw = imageUri("TitledHeroArt") ?? imageUri("SuperHeroArt") ?? imageUri("Poster") ?? imageUri("FeaturePromotionalSquareArt") ?? images.first?.str("Uri")
        let cover = resized(coverRaw, w: 1280, h: 720)
        let screenshots = Array(Set(images.filter { $0.str("ImagePurpose") == "Screenshot" }.compactMap { resized($0.str("Uri"), w: 1280, h: 720) })).prefix(12)

        let displaySkus = p.arrDicts("DisplaySkuAvailabilities").sorted { a, b in
            let aPreferred = a.dict("Sku")?.str("SkuId") == preferredSkuId
            let bPreferred = b.dict("Sku")?.str("SkuId") == preferredSkuId
            return aPreferred && !bPreferred
        }
        var chosen: SkuPrice?
        var preferredPreorder = false
        for d in displaySkus {
            let sku = d.dict("Sku")
            let sp = sku?.dict("Properties")
            let isTrial = sp?.bool("IsTrial") == true
            let isPreOrder = sp?.bool("IsPreOrder") == true
            if sku?.str("SkuId") == preferredSkuId && isPreOrder { preferredPreorder = true }
            if isTrial { continue }
            if let price = skuPrice(d), chosen == nil { chosen = price }
        }
        let currency = chosen?.currency ?? "USD"
        let isFree = chosen?.isFree == true
        let currentCents = chosen?.currentCents
        let originalCents = chosen?.originalCents
        var discount = 0
        if let chosen, !chosen.isFree, let originalCents, let currentCents, originalCents > currentCents, currentCents > 0 {
            discount = max(1, min(99, Int(((1.0 - Double(currentCents) / Double(originalCents)) * 100.0).rounded())))
        }
        let priceText: String?
        if chosen == nil { priceText = nil }
        else if isFree { priceText = "Бесплатно" }
        else { priceText = Money.format(currentCents, currency) }

        var genres = props?.arrStrings("Categories") ?? []
        if genres.isEmpty, let cat = props?.str("Category") { genres = [cat] }
        var gens = Set<String>()
        gens.formUnion(props?.arrStrings("XboxConsoleGenCompatible") ?? [])
        gens.formUnion(props?.arrStrings("XboxConsoleGenOptimized") ?? [])
        var supported: [String] = []
        if gens.contains("ConsoleGen9") { supported.append("Xbox Series X|S") }
        if gens.contains("ConsoleGen8") { supported.append("Xbox One") }
        let hasXpa = props?.bool("XboxXPA") == true || displaySkus.contains { $0.dict("Sku")?.dict("Properties")?.bool("XboxXPA") == true }
        if hasXpa { supported.append("PC") }

        var g = Game(
            appId: stableId(productId),
            name: title,
            headerImage: cover ?? defaultImage,
            priceText: priceText,
            originalPriceText: discount > 0 ? Money.format(originalCents, currency) : nil,
            finalPriceCents: chosen == nil ? nil : (isFree ? Optional(0) : currentCents),
            discountPercent: discount,
            currency: currency,
            isFree: isFree,
            available: chosen != nil,
            shortDescription: lp.str("ShortDescription") ?? lp.str("ProductDescription"),
            comingSoon: chosen == nil && preferredPreorder,
            platform: .xbox,
            productId: productId
        )
        g.developers = [lp.str("DeveloperName")].compactMap { $0 }
        g.publishers = [lp.str("PublisherName")].compactMap { $0 }
        g.genres = genres
        g.screenshots = Array(screenshots)
        g.releaseDate = market?.str("OriginalReleaseDate")
        g.supportedPlatforms = supported
        g.platforms = supported
        g.storeUrl = storeUrl(productId)
        g.subscriptionIncluded = false
        return g
    }

    private func resized(_ raw: String?, w: Int, h: Int) -> String? {
        guard var s = raw, !s.isEmpty else { return nil }
        if s.hasPrefix("//") { s = "https:" + s }
        guard s.contains("store-images.s-microsoft.com") else { return s }
        while s.hasSuffix("?") || s.hasSuffix("&") { s.removeLast() }
        return s + "?w=\(w)&h=\(h)"
    }

    private func storeUrl(_ productId: String) -> String {
        "\(storeBase)/store/product/\(productId)"
    }
}
