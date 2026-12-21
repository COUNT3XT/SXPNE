import SwiftUI

struct CatalogView: View {
    @EnvironmentObject var store: AppStore
    let platform: GamePlatform

    @State private var mode: CatalogMode = .specials
    @State private var query = CatalogQuery(mode: .specials)
    @State private var searchText = ""
    @State private var rawGames: [Game] = []
    @State private var totalCount = 0
    @State private var updatedAt: Date? = nil
    @State private var fromCache = false
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    @State private var page = 0
    @State private var hasMore = false
    @State private var activeSheet: CatalogFilterKind? = nil
    @State private var selectedGame: Game? = nil
    @State private var generation = 0

    enum CatalogFilterKind: String, Identifiable {
        case genre, platform, language, price, discount, sort
        var id: String { rawValue }
    }

    private var accent: Color { Pal.accent(platform) }

    private var games: [Game] {
        CatalogService.shared.filterAndSort(rawGames, query: query, search: searchText)
    }

    var body: some View {
        ZStack {
            Pal.bg(platform).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    header
                    modePicker
                    filterChips
                    counter
                    content
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 24)
            }
            .refreshable { await reload() }
        }
        .task(id: "\(platform.rawValue)|\(mode.rawValue)") {
            await activate()
        }
        .sheet(item: $activeSheet) { kind in
            sheetContent(for: kind)
        }
        .fullScreenCover(item: $selectedGame) { game in
            DetailsView(game: game)
        }
    }

    // MARK: - Шапка

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(mode == .specials ? "Скидки" : "Новинки")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(.textPrimary)
                    .lineLimit(1)
                    .fixedSize(horizontal: false, vertical: true)
                Text(mode == .specials ? "Лучшие скидки \(platform.title)" : "Новинки \(platform.title)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.textSecondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            Button {
                Task { await reload() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Обновить")
        }
        .padding(.top, 8)
    }

    private var modePicker: some View {
        HStack(spacing: 8) {
            ChipButton(title: "Новинки", active: mode == .newReleases, accent: accent) {
                if mode != .newReleases { mode = .newReleases }
            }
            ChipButton(title: "Скидки", active: mode == .specials, accent: accent) {
                if mode != .specials { mode = .specials }
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Фильтры

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ChipButton(title: genreLabel, active: !query.genreId.isEmpty, accent: accent) { activeSheet = .genre }
                if !CatalogOptions.platforms(for: platform).isEmpty {
                    ChipButton(title: platformLabel, active: !query.platformKey.isEmpty, accent: accent) { activeSheet = .platform }
                }
                if !CatalogOptions.languages(for: platform).isEmpty {
                    ChipButton(title: languageLabel, active: !query.languageCode.isEmpty, accent: accent) { activeSheet = .language }
                }
                ChipButton(title: priceLabel, active: query.price != .any, accent: accent) { activeSheet = .price }
                ChipButton(title: discountLabel, active: query.discount != .any, accent: accent) { activeSheet = .discount }
                ChipButton(title: query.onlyFree ? "Бесплатные ✓" : "Бесплатные", active: query.onlyFree, accent: accent) {
                    query.onlyFree.toggle()
                    persistAndReload()
                }
                ChipButton(title: "Сортировка: \(query.sort.label)", active: query.sort != .default, accent: accent) { activeSheet = .sort }
                if query.activeFilterCount > 0 {
                    ChipButton(title: "Сбросить (\(query.activeFilterCount))", active: false, accent: accent) { resetFilters() }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var genreLabel: String {
        query.genreId.isEmpty ? "Жанр" : (CatalogOptions.genres(for: platform).first { $0.value == query.genreId }?.label ?? "Жанр")
    }

    private var platformLabel: String {
        let title = CatalogOptions.platformFilterTitle(for: platform)
        if query.platformKey.isEmpty { return title }
        return CatalogOptions.platforms(for: platform).first { $0.value == query.platformKey }?.label ?? title
    }

    private var languageLabel: String {
        query.languageCode.isEmpty ? "Язык" : (CatalogOptions.languages(for: platform).first { $0.value == query.languageCode }?.label ?? "Язык")
    }

    private var priceLabel: String {
        query.price == .any ? "Цена" : query.price.label
    }

    private var discountLabel: String {
        query.discount == .any ? "Скидка" : query.discount.label
    }

    private var counter: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(searchText.isEmpty ? "Показано \(games.count) из \(totalCount) игр" : "Найдено \(games.count) из \(totalCount) игр")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.textSecondary)
            if let updatedAt {
                Text("Обновлено в \(timeString(updatedAt))" + (fromCache ? " · из кэша" : ""))
                    .font(.system(size: 11))
                    .foregroundColor(.textSecondary.opacity(0.8))
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if isLoading && rawGames.isEmpty {
            LoadingCardsView()
        } else if let errorMessage, rawGames.isEmpty {
            ErrorStateView(message: errorMessage) {
                Task { await reload() }
            }
        } else if games.isEmpty {
            EmptyStateView(
                title: "Под фильтры ничего не подошло",
                subtitle: "Попробуйте изменить фильтры или сбросить их",
                buttonTitle: rawGames.isEmpty ? "Обновить" : "Сбросить фильтры"
            ) {
                if rawGames.isEmpty { Task { await reload() } } else { resetFilters() }
            }
        } else {
            LazyVStack(spacing: 10) {
                ForEach(games) { game in
                    GameCard(
                        game: game,
                        accent: accent,
                        targetText: store.targetText(for: game),
                        historicalLow: store.isHistoricalLow(game),
                        myRating: store.rating(for: game)?.stars,
                        isFavorite: store.isFavorite(game),
                        onTap: { selectedGame = game },
                        onToggleFavorite: { store.toggleFavorite(game) }
                    )
                }
                if hasMore {
                    Button {
                        Task { await loadMore() }
                    } label: {
                        Text(isLoading ? "Загружаем…" : "Показать ещё")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.07)))
                    }
                    .buttonStyle(.plain)
                    .disabled(isLoading)
                }
                Text("Цены и наличие могут меняться. Данные магазинов без гарантии.")
                    .font(.system(size: 11))
                    .foregroundColor(.textSecondary.opacity(0.7))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
        }
    }

    // MARK: - Листы фильтров

    @ViewBuilder
    private func sheetContent(for kind: CatalogFilterKind) -> some View {
        switch kind {
        case .genre:
            FilterSheet(title: "Жанр", options: CatalogOptions.genres(for: platform), selectedId: query.genreId.isEmpty ? "all" : query.genreId, accent: accent) { option in
                query.genreId = option.value
                persistAndReload()
            }
        case .platform:
            FilterSheet(title: CatalogOptions.platformFilterTitle(for: platform), options: CatalogOptions.platforms(for: platform), selectedId: query.platformKey.isEmpty ? "all" : query.platformKey, accent: accent) { option in
                query.platformKey = option.value
                persistAndReload()
            }
        case .language:
            FilterSheet(title: "Язык", options: CatalogOptions.languages(for: platform), selectedId: query.languageCode.isEmpty ? "all" : query.languageCode, accent: accent) { option in
                query.languageCode = option.value
                persistAndReload()
            }
        case .price:
            FilterSheet(title: "Цена", options: PriceFilter.allCases.map { FilterOption($0.rawValue, $0.label) }, selectedId: query.price.rawValue, accent: accent) { option in
                query.price = PriceFilter(rawValue: option.value) ?? .any
                persistAndReload()
            }
        case .discount:
            FilterSheet(title: "Скидка", options: DiscountFilter.allCases.map { FilterOption($0.rawValue, $0.label) }, selectedId: query.discount.rawValue, accent: accent) { option in
                query.discount = DiscountFilter(rawValue: option.value) ?? .any
                persistAndReload()
            }
        case .sort:
            FilterSheet(title: "Сортировка", options: CatalogSort.allCases.map { FilterOption($0.rawValue, $0.label) }, selectedId: query.sort.rawValue, accent: accent) { option in
                query.sort = CatalogSort(rawValue: option.value) ?? .default
                persistAndReload()
            }
        }
    }

    // MARK: - Загрузка

    private func activate() async {
        if let saved = store.savedQuery(platform: platform, mode: mode) {
            query = saved
            query.mode = mode
        } else {
            query = CatalogQuery(mode: mode)
        }
        searchText = ""
        rawGames = []
        await load(reset: true)
    }

    private func persistAndReload() {
        store.saveQuery(query, platform: platform)
        Task { await load(reset: true) }
    }

    private func resetFilters() {
        let keepSort = query.sort
        query = CatalogQuery(mode: mode)
        query.sort = keepSort
        persistAndReload()
    }

    private func reload() async {
        await load(reset: true)
    }

    private func loadMore() async {
        guard hasMore, !isLoading else { return }
        await load(reset: false)
    }

    private func load(reset: Bool) async {
        generation += 1
        let gen = generation
        let currentQuery = query
        let start = reset ? 0 : page * 50
        isLoading = true
        if reset { errorMessage = nil }
        do {
            let result = try await CatalogService.shared.catalog(platform: platform, query: currentQuery, start: start, count: 50)
            guard gen == generation else { return }
            if reset {
                rawGames = result.games
                page = 1
            } else {
                rawGames.append(contentsOf: result.games)
                page += 1
            }
            totalCount = result.totalCount
            updatedAt = Date()
            fromCache = result.fromCache
            hasMore = result.nextCursor != nil
            errorMessage = nil
        } catch {
            guard gen == generation else { return }
            if reset { errorMessage = error.localizedDescription }
        }
        if gen == generation { isLoading = false }
    }
}

func timeString(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm"
    return formatter.string(from: date)
}
