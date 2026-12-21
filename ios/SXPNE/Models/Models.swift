import Foundation

enum GamePlatform: String, Codable, CaseIterable, Identifiable {
    case steam = "STEAM"
    case xbox = "XBOX"
    case epic = "EPIC"
    case playstation = "PLAYSTATION"
    case nintendo = "NINTENDO"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .steam: return "Steam"
        case .xbox: return "Xbox"
        case .epic: return "Epic Games"
        case .playstation: return "PlayStation"
        case .nintendo: return "Nintendo"
        }
    }

    var storeTitle: String {
        switch self {
        case .steam: return "Steam"
        case .xbox: return "Microsoft Store"
        case .epic: return "Epic Games Store"
        case .playstation: return "PlayStation Store"
        case .nintendo: return "Nintendo eShop"
        }
    }

    var letter: String {
        switch self {
        case .steam: return "S"
        case .xbox: return "X"
        case .epic: return "E"
        case .playstation: return "P"
        case .nintendo: return "N"
        }
    }

    var defaultCurrency: String { self == .steam ? "RUB" : "USD" }

    /// Цена из магазина в долларах (пересчитывается в рубли по курсу ЦБ).
    var pricesInUsd: Bool { self != .steam }
}

struct Game: Codable, Identifiable, Hashable {
    var appId: Int
    var name: String
    var headerImage: String? = nil
    var priceText: String? = nil
    var originalPriceText: String? = nil
    var finalPriceCents: Int? = nil
    var discountPercent: Int = 0
    var currency: String? = nil
    var isFree: Bool = false
    var available: Bool = true
    var shortDescription: String? = nil
    var regionRestricted: Bool = false
    var comingSoon: Bool = false
    var convertedPriceText: String? = nil
    var developers: [String] = []
    var publishers: [String] = []
    var genres: [String] = []
    var metacritic: Int? = nil
    var screenshots: [String] = []
    var releaseDate: String? = nil
    var hasRussian: Bool = false
    var platform: GamePlatform = .steam
    var productId: String? = nil
    var supportedPlatforms: [String] = []
    var storeUrl: String? = nil
    var subscriptionIncluded: Bool = false
    var subscriptionNote: String? = nil
    var ageRating: String? = nil
    var platforms: [String] = []
    var reviewPercent: Int? = nil
    var reviewLabel: String? = nil
    var nsoFeatures: String? = nil

    var id: String { "\(platform.rawValue)|\(appId)" }
    var hasDiscount: Bool { discountPercent > 0 }
    var hasNso: Bool { platform == .nintendo && !(nsoFeatures ?? "").isEmpty }

    var subscriptionBadge: String {
        switch platform {
        case .playstation: return "В PS Plus"
        case .nintendo: return "Nintendo Switch Online"
        default: return "Включено в Game Pass"
        }
    }

    var subscriptionLine: String {
        if platform == .playstation {
            if let note = subscriptionNote, !note.isEmpty {
                return "Доступно по подписке PlayStation Plus \(note)"
            }
            return "Доступно по подписке PlayStation Plus"
        }
        if platform == .nintendo { return "Требуется подписка Nintendo Switch Online" }
        return "Доступно по подписке Game Pass"
    }

    /// Ключ для истории цен и избранного, не зависящий от appId.
    var storageKey: String { "\(platform.rawValue)|\(productId ?? String(appId))" }

    var link: String? {
        if let storeUrl, !storeUrl.isEmpty { return storeUrl }
        if platform == .steam { return "https://store.steampowered.com/app/\(appId)/" }
        return nil
    }

    /// Экономия от скидки в копейках/центах.
    var savingsCents: Int? { Money.savingsFromDiscount(finalPriceCents, discountPercent) }

    /// Экономия в валюте игры: «экономия 1 259 ₽».
    var savingsText: String? {
        guard let savings = savingsCents else { return nil }
        return "экономия " + Money.format(savings, currency ?? platform.defaultCurrency)
    }
}

struct GamePage: Codable {
    var games: [Game]
    var totalCount: Int
    var nextCursor: String?
    var fromCache: Bool = false
}

/// Стабильный положительный идентификатор из строки (FNV-1a, 31 бит).
func stableId(_ value: String) -> Int {
    var hash: UInt32 = 2166136261
    for byte in value.utf8 {
        hash ^= UInt32(byte)
        hash = hash &* 16777619
    }
    return Int(hash & 0x7FFF_FFFF)
}
