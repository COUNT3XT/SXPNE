import Foundation
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255.0,
                  green: Double((hex >> 8) & 0xFF) / 255.0,
                  blue: Double(hex & 0xFF) / 255.0,
                  opacity: 1.0)
    }
}

let bgDark = Color(hex: 0x0B0D13)
let cardDark = Color(hex: 0x141824)
let textPrimary = Color(hex: 0xF2F4F8)
let textSecondary = Color(hex: 0x8B93A7)
let accentGreen = Color(hex: 0x27D17F)
let dangerRed = Color(hex: 0xFF5D5D)

enum Store: String, Codable, CaseIterable, Identifiable {
    case steam, xbox, epic
    var id: String { rawValue }
    var title: String {
        switch self {
        case .steam: return "Steam"
        case .xbox: return "Xbox"
        case .epic: return "Epic Games Store"
        }
    }
    var shortTitle: String {
        switch self {
        case .steam: return "Steam"
        case .xbox: return "Xbox"
        case .epic: return "Epic"
        }
    }
    var badge: String {
        switch self {
        case .steam: return "S"
        case .xbox: return "X"
        case .epic: return "E"
        }
    }
    var accent: Color {
        switch self {
        case .steam: return Color(hex: 0x2F80FF)
        case .xbox: return Color(hex: 0x17A65B)
        case .epic: return Color(hex: 0xA259FF)
        }
    }
}

struct Price: Codable, Hashable {
    var final: Double
    var initial: Double?
    var currency: String

    var discount: Int {
        guard let i = initial, i > final, i > 0, final > 0 else { return 0 }
        return Int(((i - final) / i * 100).rounded())
    }
    var hasDiscount: Bool { discount > 0 }
}

struct Game: Identifiable, Hashable {
    let id: String
    let store: Store
    let appId: String
    var title: String
    var image: String? = nil
    var price: Price? = nil
    var isFree: Bool = false
    var regionLimited: Bool = false
    var usPrice: Price? = nil
    var genres: [String] = []
    var platforms: [String] = []
    var releaseDate: String? = nil
    var comingSoon: Bool = false
    var reviewSummary: String? = nil
    var summary: String? = nil
    var developer: String? = nil
    var publisher: String? = nil
    var screenshots: [String] = []
    var url: String? = nil
    var isGamePass: Bool = false
}

func formatMoney(_ value: Double, _ currency: String) -> String {
    switch currency {
    case "RUB": return groupNumber(value, 0) + " ₽"
    case "KZT": return groupNumber(value, 0) + " ₸"
    case "UAH": return groupNumber(value, 0) + " ₴"
    case "USD": return "$" + groupNumber(value, 2)
    case "EUR": return "€" + groupNumber(value, 2)
    default: return groupNumber(value, 2) + " " + currency
    }
}

func groupNumber(_ value: Double, _ digits: Int) -> String {
    let f = NumberFormatter()
    f.locale = Locale(identifier: "ru_RU")
    f.numberStyle = .decimal
    f.minimumFractionDigits = digits
    f.maximumFractionDigits = digits
    f.usesGroupingSeparator = true
    f.groupingSeparator = " "
    f.decimalSeparator = ","
    return f.string(from: NSNumber(value: value)) ?? String(format: "%.\(digits)f", value)
}

struct GenreTag: Identifiable, Hashable {
    let id: String
    let title: String
    let steamTag: String?
}

let steamGenres: [GenreTag] = [
    GenreTag(id: "all", title: "Все жанры", steamTag: nil),
    GenreTag(id: "19", title: "Экшен", steamTag: "19"),
    GenreTag(id: "9", title: "Стратегии", steamTag: "9"),
    GenreTag(id: "21", title: "RPG", steamTag: "21"),
    GenreTag(id: "492", title: "Инди", steamTag: "492")
]

enum CatalogKind: String, CaseIterable {
    case fresh = "Новинки"
    case specials = "Скидки"
}

enum CatalogSort: String, CaseIterable, Identifiable {
    case discount = "По скидке"
    case popular = "По популярности"
    case priceAsc = "Сначала дешёвые"
    case priceDesc = "Сначала дорогие"
    case name = "По названию"
    var id: String { rawValue }
}

enum DiscountFilter: Int, CaseIterable, Identifiable {
    case any = 0
    case d20 = 20
    case d50 = 50
    case d75 = 75
    var id: Int { rawValue }
    var title: String { self == .any ? "Любая скидка" : "От \(rawValue)%" }
}

struct FreeDeal: Identifiable, Hashable {
    let id: String
    let title: String
    let image: String?
    let url: String
    let status: String
    let description: String?
}

enum Tab: String, CaseIterable, Identifiable {
    case search, fresh, specials, compare, deals, budget, favorites
    var id: String { rawValue }
    var title: String {
        switch self {
        case .search: return "Поиск"
        case .fresh: return "Новинки"
        case .specials: return "Скидки"
        case .compare: return "S vs E"
        case .deals: return "Раздачи"
        case .budget: return "Бюджет"
        case .favorites: return "Избранное"
        }
    }
    var icon: String {
        switch self {
        case .search: return "magnifyingglass"
        case .fresh: return "sparkles"
        case .specials: return "percent"
        case .compare: return "arrow.left.arrow.right"
        case .deals: return "gift"
        case .budget: return "rublesign.circle"
        case .favorites: return "heart"
        }
    }
}
