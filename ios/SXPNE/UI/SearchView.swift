import SwiftUI

struct SearchView: View {
    @EnvironmentObject var store: AppStore
    @Binding var platform: GamePlatform

    @State private var text = ""
    @State private var results: [Game] = []
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    @State private var selectedGame: Game? = nil
    @State private var showSettings = false
    @State private var searchedTerm = ""

    private var accent: Color { Pal.accent(platform) }

    var body: some View {
        ZStack {
            Pal.bg(platform).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    PlatformSwitcherBar(selected: $platform) { newPlatform in
                        store.settings.selectedPlatform = newPlatform
                        store.saveSettings()
                        results = []
                        errorMessage = nil
                        searchedTerm = ""
                    }
                    searchBar
                    if text.isEmpty {
                        recentBlock
                    }
                    resultsBlock
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 24)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .fullScreenCover(item: $selectedGame) { game in
            DetailsView(game: game)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Поиск")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(.textPrimary)
                Text("SXPNE · \(platform.title)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.textSecondary)
            }
            Spacer(minLength: 0)
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Настройки")
        }
        .padding(.top, 8)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.textSecondary)
            TextField("Название игры или ID", text: $text)
                .foregroundColor(.textPrimary)
                .autocorrectionDisabled(true)
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit {
                    Task { await runSearch(text) }
                }
            if !text.isEmpty {
                Button {
                    text = ""
                    results = []
                    errorMessage = nil
                    searchedTerm = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.textSecondary)
                }
                .buttonStyle(.plain)
            }
            Button {
                Task { await runSearch(text) }
            } label: {
                Text("Найти")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: 0x0B0F16))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(accent))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .frame(height: 46)
        .glassCard(radius: 23)
    }

    @ViewBuilder
    private var recentBlock: some View {
        let recent = store.recentQueries(for: platform)
        if !recent.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Недавние запросы")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.textSecondary)
                    Spacer()
                    Button("Очистить") {
                        store.clearSearchQueries(for: platform)
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.textSecondary)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(recent, id: \.self) { q in
                            ChipButton(title: q, active: false, accent: accent) {
                                text = q
                                Task { await runSearch(q) }
                            }
                        }
                    }
                }
            }
        }
        VStack(alignment: .leading, spacing: 8) {
            Text("Поиск идёт по \(platform.storeTitle). Цены — в валюте магазина, для недоступных в РФ игр показывается цена региона и пересчёт в рубли по курсу ЦБ.")
                .font(.system(size: 12))
                .foregroundColor(.textSecondary.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    @ViewBuilder
    private var resultsBlock: some View {
        if isLoading {
            HStack(spacing: 8) {
                ProgressView().tint(accent)
                Text("Ищем в \(platform.storeTitle)…")
                    .font(.system(size: 13))
                    .foregroundColor(.textSecondary)
            }
            .padding(.vertical, 8)
            LoadingCardsView()
        } else if let errorMessage {
            ErrorStateView(message: errorMessage) {
                Task { await runSearch(text.isEmpty ? searchedTerm : text) }
            }
        } else if !searchedTerm.isEmpty && results.isEmpty {
            EmptyStateView(title: "Ничего не найдено", subtitle: "Попробуйте изменить запрос или выбрать другую площадку")
        } else if !results.isEmpty {
            Text("Найдено: \(results.count)")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.textSecondary)
            LazyVStack(spacing: 10) {
                ForEach(results) { game in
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
            }
        }
    }

    private func runSearch(_ term: String) async {
        let q = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else {
            results = []
            searchedTerm = ""
            return
        }
        isLoading = true
        errorMessage = nil
        searchedTerm = q
        defer { isLoading = false }
        do {
            let found = try await CatalogService.shared.search(platform: platform, term: q)
            results = found
            store.addSearchQuery(q, platform: platform)
        } catch {
            results = []
            errorMessage = error.localizedDescription
        }
    }
}
