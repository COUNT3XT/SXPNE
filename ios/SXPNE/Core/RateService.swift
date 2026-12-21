import Foundation

struct RateSnapshot: Codable {
    let rubPerUsd: Double
    let date: Date
}

/// Курс доллара ЦБ РФ (cbr-xml-daily.ru), кэш 6 часов, запасное значение 83 ₽/$.
actor RateService {
    static let shared = RateService()

    private var rubPerUsd: Double = 83.0
    private var fetchedAt: Date?
    private let rateKey = "rate.usd"
    private let ttl: TimeInterval = 6 * 3600

    func usdRate() async -> Double {
        if let fetchedAt, Date().timeIntervalSince(fetchedAt) < ttl { return rubPerUsd }
        if let cached = DataCache.shared.load(RateSnapshot.self, forKey: rateKey, ttl: ttl) {
            rubPerUsd = cached.value.rubPerUsd
            fetchedAt = cached.value.date
            if cached.fresh { return rubPerUsd }
        }
        if let json = try? await HTTP.shared.getJSON("https://www.cbr-xml-daily.ru/daily_json.js"),
           let obj = json as? JObj,
           let value = obj.dict("Valute")?.dict("USD")?.dbl("Value"),
           value > 0 {
            rubPerUsd = value
            fetchedAt = Date()
            DataCache.shared.store(RateSnapshot(rubPerUsd: value, date: Date()), forKey: rateKey)
        }
        return rubPerUsd
    }

    /// Пересчёт цены в рубли по ЦБ РФ: «≈ 1 501 ₽». Для рублей и неизвестных валют — nil.
    func convertToRub(_ cents: Int?, _ currency: String?) async -> String? {
        guard let cents, cents > 0, let currency else { return nil }
        let code = currency.uppercased()
        guard code == "USD" else { return nil }
        let rate = await usdRate()
        let rub = Double(cents) / 100.0 * rate
        return "≈ " + Money.format(Int((rub * 100.0).rounded()), "RUB")
    }
}
