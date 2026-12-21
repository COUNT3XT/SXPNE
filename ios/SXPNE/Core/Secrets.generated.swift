import Foundation

/// Публичные клиентские идентификаторы для запросов к магазинам.
/// В публичном репозитории файл содержит пустые значения — при сборке в GitHub Actions
/// он перезаписывается значениями из Secrets (SXPNE_ALGOLIA_APP_ID, SXPNE_ALGOLIA_API_KEY,
/// SXPNE_PS_HASH_SEARCH, SXPNE_PS_HASH_GRID, SXPNE_PS_HASH_CTA).
enum Secrets {
    static let algoliaAppId = ""
    static let algoliaApiKey = ""
    static let psHashSearch = ""
    static let psHashGrid = ""
    static let psHashCta = ""
}
