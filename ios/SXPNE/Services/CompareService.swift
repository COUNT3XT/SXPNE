import Foundation

struct CompareItem: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let image: String?
    let steam: Game?
    let epic: Game?

    var steamLine: String {
        if let steam { return "Steam: " + (steam.priceText ?? "—") }
        return "Steam: Нет в Steam"
    }

    var epicLine: String {
        if let epic { return "Epic: " + (epic.priceText ?? "—") }
        return "Epic: Нет в Epic"
    }

    var verdict: String {
        switch (steam, epic) {
        case (nil, _):
            return "Только в Epic"
        case (_, nil):
            return "Нет в Epic"
        default:
            guard let s = steam, let e = epic else { return "" }
            let steamOk = s.finalPriceCents != nil && !s.regionRestricted && (s.currency ?? "RUB") == "RUB"
            let epicOk = e.finalPriceCents != nil && !e.regionRestricted && (e.currency ?? "RUB") == "RUB"
            if steamOk && epicOk, let sc = s.finalPriceCents, let ec = e.finalPriceCents {
                if sc == ec { return "Одинаковая цена" }
                if sc < ec {
                    let diff = Money.format(ec - sc, "RUB")
                    return "Steam дешевле на \(diff) (\(Int((Double(ec) / Double(sc) * 100.0 - 100.0).rounded()))% выгоднее)"
                } else {
                    let diff = Money.format(sc - ec, "RUB")
                    return "Epic дешевле на \(diff) (\(Int((Double(sc) / Double(ec) * 100.0 - 100.0).rounded()))% выгоднее)"
                }
            }
            if steamOk && !epicOk { return "Нет в Epic" }
            if epicOk && !steamOk { return "Нет в Steam" }
            return "Цена недоступна"
        }
    }

    var verdictIsPositive: Bool {
        verdict.contains("дешевле") || verdict.contains("Одинаковая")
    }
}

final class CompareService {
    static let shared = CompareService()

    private let ttl: TimeInterval = 300

    func specials(forceRefresh: Bool = false) async throws -> [CompareItem] {
        let key = "compare.specials.v1"
        if !forceRefresh, let cached = DataCache.shared.load([CompareItem].self, forKey: key, ttl: ttl), cached.fresh {
            return cached.value
        }
        async let steamResult = fetchSteamSpecials()
        async let epicResult = fetchEpicSpecials()
        let (steamGames, epicGames) = await (steamResult, epicResult)
        if steamGames.isEmpty && epicGames.isEmpty {
            if let cached = DataCache.shared.load([CompareItem].self, forKey: key, ttl: 86_400 * 30) { return cached.value }
            throw HTTPError(message: "Не удалось загрузить скидки Steam и Epic. Проверьте подключение к интернету.")
        }
        let items = build(steam: steamGames, epic: epicGames)
        if !items.isEmpty { DataCache.shared.store(items, forKey: key) }
        return items
    }

    func search(_ term: String) async throws -> [CompareItem] {
        let q = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return try await specials() }
        async let steamResult = fetchSteamSearch(q)
        async let epicResult = fetchEpicSearch(q)
        let (steamGames, epicGames) = await (steamResult, epicResult)
        if steamGames.isEmpty && epicGames.isEmpty {
            throw HTTPError(message: "Ничего не найдено в Steam и Epic Games")
        }
        return build(steam: steamGames, epic: epicGames)
    }

    private func fetchSteamSpecials() async -> [Game] {
        let query = CatalogQuery(mode: .specials)
        let page = try? await SteamService.shared.catalog(platform: .steam, query: query, start: 0, count: 50)
        return page?.games ?? []
    }

    private func fetchEpicSpecials() async -> [Game] {
        let query = CatalogQuery(mode: .specials)
        let page = try? await EpicService.shared.catalog(query: query, start: 0, count: 40)
        return page?.games ?? []
    }

    private func fetchSteamSearch(_ term: String) async -> [Game] {
        (try? await SteamService.shared.search(term)) ?? []
    }

    private func fetchEpicSearch(_ term: String) async -> [Game] {
        (try? await EpicService.shared.search(term)) ?? []
    }

    private func build(steam: [Game], epic: [Game]) -> [CompareItem] {
        var steamByKey: [String: Game] = [:]
        var epicByKey: [String: Game] = [:]
        var orderedKeys: [String] = []
        for g in steam {
            let k = normalizedTitle(g.name)
            if k.isEmpty { continue }
            if steamByKey[k] == nil { steamByKey[k] = g; orderedKeys.append(k) }
        }
        for g in epic {
            let k = normalizedTitle(g.name)
            if k.isEmpty { continue }
            if epicByKey[k] == nil {
                epicByKey[k] = g
                if steamByKey[k] == nil { orderedKeys.append(k) }
            }
        }
        return orderedKeys.map { k in
            let s = steamByKey[k]
            let e = epicByKey[k]
            return CompareItem(id: k, name: s?.name ?? e?.name ?? k, image: s?.headerImage ?? e?.headerImage, steam: s, epic: e)
        }
    }
}
