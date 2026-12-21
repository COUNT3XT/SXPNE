import SwiftUI

struct FavoritesView: View {
    @EnvironmentObject var store: AppStore
    @Binding var platform: GamePlatform

    @State private var selectedGame: Game? = nil
    @State private var isRefreshing = false

    private var accent: Color { Pal.accent(platform) }
    private var items: [FavoriteItem] { store.favorites(for: platform) }

    private var summary: String {
        let count = items.count
        let code = platform.defaultCurrency
        let totalSavings = items.reduce(0) { partial, item in
            guard (item.game.currency ?? code) == code, let savings = item.game.savingsCents else { return partial }
            return partial + savings
        }
        let word = count == 1 ? "игра" : (count >= 2 && count <= 4 ? "игры" : "игр")
        if totalSavings > 0 {
            return "\(count) \(word) · экономия \(Money.format(totalSavings, code))"
        }
        return "\(count) \(word)"
    }

    var body: some View {
        ZStack {
            Pal.bg(platform).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    header
                    PlatformSwitcherBar(selected: $platform) { newPlatform in
                        store.settings.selectedPlatform = newPlatform
                        store.saveSettings()
                    }
                    content
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 24)
            }
            .refreshable { await refresh() }
        }
        .fullScreenCover(item: $selectedGame) { game in
            DetailsView(game: game)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Избранное")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(.textPrimary)
                    .lineLimit(1)
                Text(summary)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.textSecondary)
            }
            Spacer(minLength: 0)
            Button {
                Task { await refresh() }
            } label: {
                Image(systemName: isRefreshing ? "hourglass" : "arrow.clockwise")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Обновить цены")
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private var content: some View {
        if items.isEmpty {
            EmptyStack
        } else {
            LazyVStack(spacing: 10) {
                ForEach(items) { item in
                    GameCard(
                        game: item.game,
                        accent: accent,
                        targetText: store.targetText(for: item.game),
                        historicalLow: store.isHistoricalLow(item.game),
                        myRating: store.rating(for: item.game)?.stars,
                        isFavorite: true,
                        onTap: { selectedGame = item.game },
                        onToggleFavorite: { store.removeFavorite(item.game) }
                    )
                    .contextMenu {
                        Button(role: .destructive) {
                            store.removeFavorite(item.game)
                        } label: {
                            Label("Удалить из избранного", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private var EmptyStack: some View {
        VStack(spacing: 10) {
            EmptyStateView(
                title: "В избранном пока пусто",
                subtitle: "Нажмите на сердечко в поиске или каталоге \(platform.title), чтобы следить за ценой и историей"
            )
        }
    }

    private func refresh() async {
        isRefreshing = true
        await store.refreshFavoritesPrices()
        isRefreshing = false
    }
}
