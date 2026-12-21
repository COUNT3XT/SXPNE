import Foundation

struct BudgetItem: Identifiable, Hashable {
    var id: String { game.id }
    let game: Game
    let rubCents: Int
    let rubText: String
}

final class BudgetService {
    static let shared = BudgetService()

    /// Загружает «Скидки» первых 50 игр площадки (или всех пяти для «Все») и фильтрует по бюджету в рублях.
    func items(platform: GamePlatform?, budgetRub: Int, forceRefresh: Bool = false) async -> (items: [BudgetItem], failed: [String]) {
        let platforms: [GamePlatform] = platform.map { [$0] } ?? GamePlatform.allCases
        var games: [Game] = []
        var failed: [String] = []
        await withTaskGroup(of: (GamePlatform, [Game]?).self) { group in
            for p in platforms {
                group.addTask {
                    let query = CatalogQuery(mode: .specials)
                    let page = try? await CatalogService.shared.catalog(platform: p, query: query, start: 0, count: 50)
                    if let page, !page.games.isEmpty {
                        return (p, page.games)
                    }
                    return (p, nil)
                }
            }
            var collected: [GamePlatform: [Game]] = [:]
            for await (p, list) in group {
                if let list { collected[p] = list } else { failed.append(p.title) }
            }
            for p in platforms {
                if let list = collected[p] { games.append(contentsOf: list) }
            }
        }
        let rate = await RateService.shared.usdRate()
        let limitCents = budgetRub * 100
        var out: [BudgetItem] = []
        for g in games {
            guard g.hasDiscount, let cents = g.finalPriceCents, cents > 0 else { continue }
            let code = (g.currency ?? g.platform.defaultCurrency).uppercased()
            let rub: Int
            if code == "RUB" { rub = cents }
            else if code == "USD" { rub = Int((Double(cents) / 100.0 * rate * 100.0).rounded()) }
            else { continue }
            guard rub <= limitCents else { continue }
            out.append(BudgetItem(game: g, rubCents: rub, rubText: Money.format(rub, "RUB")))
        }
        out.sort { $0.rubCents < $1.rubCents }
        return (out, failed)
    }
}
