import SwiftUI

struct CompareView: View {
    @State private var items: [CompareItem] = []
    @State private var searchText = ""
    @State private var searched = ""
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    @State private var selectedGame: Game? = nil

    private let accent = Pal.compareAccent

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0C151A), Color(hex: 0x121821)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    header
                    searchBar
                    subtitleLine
                    content
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 24)
            }
            .refreshable { await refresh() }
        }
        .task { await loadSpecials() }
        .fullScreenCover(item: $selectedGame) { game in
            DetailsView(game: game)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Steam vs Epic")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(.textPrimary)
                Text("Только Steam и Epic · сравнение цен")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.textSecondary)
            }
            Spacer(minLength: 0)
            Button {
                Task { await refresh() }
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

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundColor(.textSecondary)
            TextField("Найти игру для сравнения…", text: $searchText)
                .foregroundColor(.textPrimary)
                .autocorrectionDisabled(true)
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit { Task { await search() } }
            if !searched.isEmpty {
                Button("Сбросить") {
                    searchText = ""
                    Task { await loadSpecials() }
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(accent)
            }
            Button {
                Task { await search() }
            } label: {
                Image(systemName: "magnifyingglass.circle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(accent)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .frame(height: 46)
        .glassCard(fill: Color(hex: 0x101A22), radius: 23)
    }

    private var subtitleLine: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(searched.isEmpty ? "Скидки обоих магазинов · Steam vs Epic" : "Результаты поиска: «\(searched)»")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.textSecondary)
            Text("Игр в сравнении: \(items.count)")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.textSecondary)
        }
    }

    @ViewBuilder
    private var content: some View {
        if isLoading && items.isEmpty {
            LoadingCardsView()
        } else if let errorMessage, items.isEmpty {
            ErrorStateView(message: errorMessage) {
                Task { await refresh() }
            }
        } else if items.isEmpty {
            EmptyStateView(title: "Ничего не найдено", subtitle: "Попробуйте другое название игры", buttonTitle: "Сбросить поиск") {
                searchText = ""
                Task { await loadSpecials() }
            }
        } else {
            LazyVStack(spacing: 10) {
                ForEach(items) { item in
                    CompareCard(item: item, accent: accent) {
                        if let game = item.steam ?? item.epic { selectedGame = game }
                    }
                }
            }
        }
    }

    private func refresh() async {
        if searched.isEmpty { await loadSpecials(force: true) } else { await search() }
    }

    private func loadSpecials(force: Bool = false) async {
        isLoading = true
        errorMessage = nil
        searched = ""
        do {
            items = try await CompareService.shared.specials(forceRefresh: force)
        } catch {
            items = []
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func search() async {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty {
            await loadSpecials()
            return
        }
        isLoading = true
        errorMessage = nil
        searched = q
        do {
            items = try await CompareService.shared.search(q)
        } catch {
            items = []
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

struct CompareCard: View {
    let item: CompareItem
    let accent: Color
    var onTap: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RemoteImage(url: item.image)
                .frame(width: 120, height: 68)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .lineLimit(2)
                Text(item.steamLine)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(item.steam != nil ? .textPrimary : .textSecondary)
                    .lineLimit(1)
                Text(item.epicLine)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(item.epic != nil ? .textPrimary : .textSecondary)
                    .lineLimit(1)
                if !item.verdict.isEmpty {
                    TagBadge(text: item.verdict, color: item.verdictIsPositive ? Color(hex: 0x1E5C86) : .cardSoft, textColor: item.verdictIsPositive ? .white : .textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .glassCard(fill: Color(hex: 0x111A22))
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}
