import SwiftUI

struct BudgetView: View {
    @EnvironmentObject var store: AppStore

    @State private var platformFilter: GamePlatform? = nil
    @State private var items: [BudgetItem] = []
    @State private var failed: [String] = []
    @State private var rate: Double = 83.0
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    @State private var selectedGame: Game? = nil
    @State private var reloadTask: Task<Void, Never>? = nil
    @State private var generation = 0

    private let accent = Pal.budgetAccent

    private var budgetRub: Int {
        Int(store.settings.budgetInput) ?? 0
    }

    var body: some View {
        ZStack {
            Color(hex: 0x1A130C).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    header
                    budgetCard
                    platformChips
                    rateLine
                    content
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 24)
            }
            .refreshable { await load(force: true) }
        }
        .task { await load(force: false) }
        .fullScreenCover(item: $selectedGame) { game in
            DetailsView(game: game)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Бюджет")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(.textPrimary)
                Text("Скидки до суммы · все площадки")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.textSecondary)
            }
            Spacer(minLength: 0)
            Button {
                Task { await load(force: true) }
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

    private var budgetCard: some View {
        HStack(spacing: 10) {
            Text("Цена до")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.textSecondary)
            TextField("1000", text: Binding(
                get: { store.settings.budgetInput },
                set: { newValue in
                    store.settings.budgetInput = String(newValue.filter { $0.isNumber }.prefix(7))
                    store.saveSettings()
                    scheduleReload()
                }
            ))
            .keyboardType(.numberPad)
            .font(.system(size: 20, weight: .bold))
            .foregroundColor(.textPrimary)
            .multilineTextAlignment(.leading)
            Text("₽")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(accent)
        }
        .padding(.horizontal, 14)
        .frame(height: 54)
        .glassCard(fill: Color(hex: 0x221809), stroke: accent.opacity(0.35), radius: 16)
    }

    private var platformChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ChipButton(title: "Все", active: platformFilter == nil, accent: accent) {
                    selectPlatform(nil)
                }
                ForEach(GamePlatform.allCases) { p in
                    ChipButton(title: p == .playstation ? "PS" : p.title, active: platformFilter == p, accent: accent) {
                        selectPlatform(p)
                    }
                }
            }
        }
    }

    private var rateLine: some View {
        let rateText = String(format: "%.2f", rate).replacingOccurrences(of: ".", with: ",")
        return Text("Курс: 1 $ = \(rateText) ₽ (ЦБ РФ)")
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(.textSecondary)
    }

    @ViewBuilder
    private var content: some View {
        if isLoading && items.isEmpty {
            LoadingCardsView()
        } else if let errorMessage, items.isEmpty {
            ErrorStateView(message: errorMessage) {
                Task { await load(force: true) }
            }
        } else if items.isEmpty {
            EmptyStateView(title: "В этот бюджет ничего не попало", subtitle: "Увеличьте сумму или выберите другую площадку", buttonTitle: "Обновить") {
                Task { await load(force: true) }
            }
        } else {
            VStack(alignment: .leading, spacing: 3) {
                if !failed.isEmpty {
                    Text("Не всё загрузилось — " + failed.joined(separator: ", "))
                        .font(.system(size: 12))
                        .foregroundColor(.warn)
                }
                Text("Найдено \(items.count) игр · сначала дешёвые")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.textSecondary)
            }
            LazyVStack(spacing: 10) {
                ForEach(items) { item in
                    GameCard(
                        game: item.game,
                        accent: accent,
                        targetText: store.targetText(for: item.game),
                        historicalLow: store.isHistoricalLow(item.game),
                        myRating: store.rating(for: item.game)?.stars,
                        isFavorite: store.isFavorite(item.game),
                        priceTextOverride: item.rubText + " · −\(item.game.discountPercent)%",
                        onTap: { selectedGame = item.game },
                        onToggleFavorite: { store.toggleFavorite(item.game) }
                    )
                }
            }
        }
    }

    private func selectPlatform(_ p: GamePlatform?) {
        platformFilter = p
        Task { await load(force: false) }
    }

    private func scheduleReload() {
        reloadTask?.cancel()
        reloadTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            if Task.isCancelled { return }
            await load(force: false)
        }
    }

    private func load(force: Bool) async {
        generation += 1
        let gen = generation
        let budget = max(budgetRub, 0)
        if budget == 0 { items = []; return }
        isLoading = true
        errorMessage = nil
        rate = await RateService.shared.usdRate()
        let result = await BudgetService.shared.items(platform: platformFilter, budgetRub: budget, forceRefresh: force)
        guard gen == generation else { return }
        items = result.items
        failed = result.failed
        if items.isEmpty && failed.count == GamePlatform.allCases.count {
            errorMessage = "Не удалось загрузить скидки площадок. Проверьте подключение к интернету."
        }
        isLoading = false
    }
}
