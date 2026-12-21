import Foundation

enum CatalogMode: String, CaseIterable, Identifiable, Codable {
    case newReleases = "NEW_RELEASES"
    case specials = "SPECIALS"

    var id: String { rawValue }
    var title: String { self == .specials ? "Скидки" : "Новинки" }
}

enum CatalogSort: String, CaseIterable, Identifiable, Codable {
    case `default` = "DEFAULT"
    case discount = "DISCOUNT"
    case priceAsc = "PRICE_ASC"
    case priceDesc = "PRICE_DESC"
    case newest = "NEW"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .default: return "По умолчанию"
        case .discount: return "Сначала со скидкой"
        case .priceAsc: return "Сначала дешёвые"
        case .priceDesc: return "Сначала дорогие"
        case .newest: return "Сначала новые"
        }
    }
}

enum PriceFilter: String, CaseIterable, Identifiable, Codable {
    case any = "ANY"
    case upTo1000 = "UP_TO_1000"
    case upTo500 = "UP_TO_500"
    case upTo300 = "UP_TO_300"
    case upTo100 = "UP_TO_100"
    case upTo10 = "UP_TO_10"
    case upTo20 = "UP_TO_20"
    case upTo25 = "UP_TO_25"
    case upTo5 = "UP_TO_5"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .any: return "Любая цена"
        case .upTo1000: return "До 1 000 ₽"
        case .upTo500: return "До 500 ₽"
        case .upTo300: return "До 300 ₽"
        case .upTo100: return "До 100 ₽"
        case .upTo10: return "До $10"
        case .upTo20: return "До $20"
        case .upTo25: return "До $25"
        case .upTo5: return "До $5"
        }
    }

    var maxCents: Int? {
        switch self {
        case .any: return nil
        case .upTo1000: return 100_000
        case .upTo500: return 50_000
        case .upTo300: return 30_000
        case .upTo100: return 10_000
        case .upTo10: return 1_000
        case .upTo20: return 2_000
        case .upTo25: return 2_500
        case .upTo5: return 500
        }
    }
}

enum DiscountFilter: String, CaseIterable, Identifiable, Codable {
    case any = "ANY"
    case from25 = "FROM_25"
    case from50 = "FROM_50"
    case from70 = "FROM_70"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .any: return "Любая скидка"
        case .from25: return "Скидка 25%+"
        case .from50: return "Скидка 50%+"
        case .from70: return "Скидка 70%+"
        }
    }

    var minPercent: Int {
        switch self {
        case .any: return 0
        case .from25: return 25
        case .from50: return 50
        case .from70: return 70
        }
    }
}

struct FilterOption: Identifiable, Hashable {
    let id: String
    let label: String
    let value: String

    init(_ value: String = "", _ label: String) {
        self.id = value.isEmpty ? "all" : value
        self.label = label
        self.value = value
    }
}

/// Серверные значения фильтров каждой площадки.
enum CatalogOptions {
    static let steamGenres: [FilterOption] = [
        FilterOption("", "Все жанры"),
        FilterOption("19", "Экшен"),
        FilterOption("21", "Приключения"),
        FilterOption("122", "RPG"),
        FilterOption("9", "Стратегия"),
        FilterOption("599", "Симуляторы"),
        FilterOption("1667", "Хоррор"),
        FilterOption("699", "Гонки"),
        FilterOption("701", "Спорт"),
        FilterOption("128", "MMO"),
        FilterOption("492", "Инди"),
        FilterOption("493", "Ранний доступ"),
        FilterOption("1664", "Головоломки"),
        FilterOption("1743", "Файтинги"),
        FilterOption("597", "Казуальные"),
        FilterOption("1697", "Открытый мир"),
        FilterOption("1662", "Выживание"),
        FilterOption("1926", "Стелс")
    ]

    static let steamPlatforms: [FilterOption] = [
        FilterOption("", "Все платформы"),
        FilterOption("win", "Windows"),
        FilterOption("mac", "macOS"),
        FilterOption("linux", "Linux")
    ]

    static let steamLanguages: [FilterOption] = [
        FilterOption("", "Любой язык"),
        FilterOption("russian", "Русский"),
        FilterOption("english", "Английский"),
        FilterOption("german", "Немецкий"),
        FilterOption("french", "Французский"),
        FilterOption("spanish", "Испанский"),
        FilterOption("japanese", "Японский"),
        FilterOption("schinese", "Китайский")
    ]

    static let xboxGenres: [FilterOption] = [
        FilterOption("", "Все жанры"),
        FilterOption("deals", "Скидки"),
        FilterOption("search:хоррор", "Хоррор"),
        FilterOption("category:Simulation", "Симуляторы"),
        FilterOption("category:Action & adventure", "Экшен и приключения"),
        FilterOption("category:Shooter", "Шутеры"),
        FilterOption("category:Role playing", "Ролевые игры"),
        FilterOption("category:Strategy", "Стратегии"),
        FilterOption("category:Racing & flying", "Гонки и авиасимуляторы"),
        FilterOption("category:Fighting", "Файтинги"),
        FilterOption("category:Platformer", "Платформеры"),
        FilterOption("category:Puzzle & trivia", "Головоломки"),
        FilterOption("category:Sports", "Спорт"),
        FilterOption("category:Classics", "Классика"),
        FilterOption("category:Family & kids", "Семья и дети"),
        FilterOption("category:MultiPlayerOnlineBattleArena", "Сетевая игра"),
        FilterOption("category:Card & board", "Карточные и настольные"),
        FilterOption("category:Music", "Музыка"),
        FilterOption("category:Educational", "Образование")
    ]

    static let xboxDevices: [FilterOption] = [
        FilterOption("", "Все платформы"),
        FilterOption("xbox", "Xbox"),
        FilterOption("pc", "PC")
    ]

    static let epicGenres: [FilterOption] = [
        FilterOption("", "Все жанры"),
        FilterOption("deals", "Скидки"),
        FilterOption("1218", "Хоррор"),
        FilterOption("1393", "Симуляторы"),
        FilterOption("1216", "Экшен"),
        FilterOption("1117", "Приключения"),
        FilterOption("1367", "Ролевые игры"),
        FilterOption("1210", "Шутеры"),
        FilterOption("1115", "Стратегии"),
        FilterOption("1212", "Гонки"),
        FilterOption("1283", "Спорт"),
        FilterOption("1344", "Файтинги"),
        FilterOption("1151", "Платформеры"),
        FilterOption("1263", "Инди"),
        FilterOption("1298", "Головоломки")
    ]

    static let psGenres: [FilterOption] = [
        FilterOption("", "Все жанры"),
        FilterOption("ACTION", "Экшен"),
        FilterOption("ADVENTURE", "Приключения"),
        FilterOption("ROLE_PLAYING_GAMES", "Ролевые игры"),
        FilterOption("SHOOTER", "Шутеры"),
        FilterOption("HORROR", "Хоррор"),
        FilterOption("RACING", "Гонки"),
        FilterOption("SPORTS", "Спорт"),
        FilterOption("SIMULATION", "Симуляторы"),
        FilterOption("STRATEGY", "Стратегии"),
        FilterOption("PLATFORMER", "Платформеры"),
        FilterOption("PUZZLE", "Головоломки"),
        FilterOption("FIGHTING", "Файтинги"),
        FilterOption("FAMILY", "Семейные"),
        FilterOption("CASUAL", "Казуальные"),
        FilterOption("ARCADE", "Аркады"),
        FilterOption("STEALTH", "Стелс"),
        FilterOption("MUSIC/RHYTHM", "Музыка и ритм"),
        FilterOption("PARTY", "Вечеринки")
    ]

    static let psPlatforms: [FilterOption] = [
        FilterOption("", "Все платформы"),
        FilterOption("PS5", "PS5"),
        FilterOption("PS4", "PS4")
    ]

    static let nintendoGenres: [FilterOption] = [
        FilterOption("", "Все жанры"),
        FilterOption("ACTION", "Экшен"),
        FilterOption("ADVENTURE", "Приключения"),
        FilterOption("ROLE_PLAYING", "Ролевые игры"),
        FilterOption("SHOOTING", "Шутеры"),
        FilterOption("SIMULATION", "Симуляторы"),
        FilterOption("STRATEGY", "Стратегии"),
        FilterOption("RACING", "Гонки"),
        FilterOption("SPORTS", "Спорт"),
        FilterOption("PUZZLE", "Головоломки"),
        FilterOption("FIGHTING", "Файтинги"),
        FilterOption("PARTY", "Вечеринка"),
        FilterOption("MUSIC", "Музыка"),
        FilterOption("TABLETOP", "Настольные"),
        FilterOption("EDUCATION", "Обучение"),
        FilterOption("TRAINING", "Тренировка")
    ]

    static let nintendoPlatforms: [FilterOption] = [
        FilterOption("", "Все платформы"),
        FilterOption("Nintendo Switch", "Nintendo Switch"),
        FilterOption("Nintendo Switch 2", "Nintendo Switch 2")
    ]

    static func genres(for platform: GamePlatform) -> [FilterOption] {
        switch platform {
        case .steam: return steamGenres
        case .xbox: return xboxGenres
        case .epic: return epicGenres
        case .playstation: return psGenres
        case .nintendo: return nintendoGenres
        }
    }

    static func platforms(for platform: GamePlatform) -> [FilterOption] {
        switch platform {
        case .steam: return steamPlatforms
        case .xbox: return xboxDevices
        case .epic: return []
        case .playstation: return psPlatforms
        case .nintendo: return nintendoPlatforms
        }
    }

    static func languages(for platform: GamePlatform) -> [FilterOption] {
        platform == .steam ? steamLanguages : []
    }

    static func platformFilterTitle(for platform: GamePlatform) -> String {
        switch platform {
        case .steam: return "Платформа"
        case .xbox: return "Устройство"
        case .epic: return "Платформа"
        case .playstation: return "Платформа"
        case .nintendo: return "Платформа"
        }
    }
}

struct CatalogQuery: Hashable, Codable {
    var mode: CatalogMode = .specials
    var genreId: String = ""
    var platformKey: String = ""
    var languageCode: String = ""
    var price: PriceFilter = .any
    var discount: DiscountFilter = .any
    var onlyFree: Bool = false
    var sort: CatalogSort = .default

    var cacheKey: String {
        "\(mode.rawValue)|\(genreId)|\(platformKey)|\(languageCode)|\(price.rawValue)|\(discount.rawValue)|\(onlyFree)|\(sort.rawValue)"
    }

    var activeFilterCount: Int {
        var n = 0
        if !genreId.isEmpty { n += 1 }
        if !platformKey.isEmpty { n += 1 }
        if !languageCode.isEmpty { n += 1 }
        if price != .any { n += 1 }
        if discount != .any { n += 1 }
        if onlyFree { n += 1 }
        return n
    }
}
