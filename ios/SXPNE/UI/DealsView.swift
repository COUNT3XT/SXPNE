import SwiftUI

struct DealsView: View {
    @State private var items: [DealItem] = []
    @State private var chips: [DealStore?] = [nil] + DealStore.allCases.map { Optional($0) }
    @State private var selectedStore: DealStore? = nil
    @State private var isLoading = false
    @State private var failed: [String] = []
    @State private var errorMessage: String? = nil

    private let accent = Pal.dealsAccent

    private var visible: [DealItem] {
        let filtered = selectedStore == nil ? items : items.filter { $0.store == selectedStore }
        return DealsService.shared.sortDeals(filtered)
    }

    var body: some View {
        ZStack {
            Color(hex: 0x120D1B).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    header
                    storeChips
                    if !failed.isEmpty {
                        Text("Не всё загрузилось — " + failed.joined(separator: ", "))
                            .font(.system(size: 12))
                            .foregroundColor(.warn)
                    }
                    content
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 24)
            }
            .refreshable { await load(force: true) }
        }
        .task { await load(force: false) }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Раздачи")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(.textPrimary)
                Text("Бесплатно сейчас · Epic Games, Steam, GOG")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.textSecondary)
                    .lineLimit(2)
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

    private var storeChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(chips, id: \.self) { store in
                    ChipButton(title: store?.title ?? "Все", active: selectedStore == store, accent: accent) {
                        selectedStore = store
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if isLoading && items.isEmpty {
            LoadingCardsView()
        } else if let errorMessage, items.isEmpty {
            ErrorStateView(message: errorMessage) {
                Task { await load(force: true) }
            }
        } else if visible.isEmpty {
            EmptyStateView(
                title: selectedStore == nil ? "Сейчас активных раздач нет" : "У \(selectedStore?.title ?? "") сейчас нет раздач",
                subtitle: "Загляните позже или обновите список",
                buttonTitle: "Обновить"
            ) {
                Task { await load(force: true) }
            }
        } else {
            Text("Бесплатно сейчас: \(visible.count)")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.textSecondary)
            LazyVStack(spacing: 10) {
                ForEach(visible) { deal in
                    DealCard(deal: deal, accent: accent)
                }
            }
        }
    }

    private func load(force: Bool) async {
        isLoading = true
        errorMessage = nil
        let stores = DealStore.allCases
        var collected: [DealStore: [DealItem]] = [:]
        var failedNames: [String] = []
        await withTaskGroup(of: (DealStore, [DealItem]?).self) { group in
            for store in stores {
                group.addTask {
                    let list = try? await DealsService.shared.deals(store: store, forceRefresh: force)
                    return (store, list)
                }
            }
            for await (store, list) in group {
                if let list { collected[store] = list } else { failedNames.append(store.title) }
            }
        }
        var all: [DealItem] = []
        for store in stores {
            if let list = collected[store] { all.append(contentsOf: list) }
        }
        items = all
        failed = stores.filter { failedNames.contains($0.title) }.map { $0.title }
        if items.isEmpty {
            errorMessage = "Не удалось загрузить раздачи. Проверьте подключение к интернету."
        }
        isLoading = false
    }
}

struct DealCard: View {
    let deal: DealItem
    let accent: Color

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack(alignment: .topLeading) {
                RemoteImage(url: deal.imageUrl)
                    .frame(width: 120, height: 68)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                StoreBadge(store: deal.store, size: 20).padding(4)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(deal.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .lineLimit(2)
                HStack(spacing: 6) {
                    Text("Бесплатно")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.good)
                    if let original = deal.originalPriceText {
                        Text("обычно \(original)")
                            .font(.system(size: 12))
                            .foregroundColor(.textSecondary)
                            .strikethrough(true, color: .textSecondary)
                    }
                }
                Text(statusLine)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(deal.isUpcoming ? .textSecondary : accent)
                if let description = deal.description {
                    Text(description)
                        .font(.system(size: 12))
                        .foregroundColor(.textSecondary)
                        .lineLimit(2)
                }
                HStack(spacing: 8) {
                    Link(destination: URL(string: deal.url) ?? URL(string: "https://store.epicgames.com/")!) {
                        Text("Забрать")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(Color(hex: 0x0B0F16))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(accent))
                    }
                    Link(destination: URL(string: deal.url) ?? URL(string: "https://store.epicgames.com/")!) {
                        Text("Подробнее")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.textPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Color.white.opacity(0.10)))
                    }
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .glassCard(fill: Color(hex: 0x1A1426))
    }

    private var statusLine: String {
        if deal.isUpcoming {
            if let start = deal.startsAt { return "Скоро: " + dateString(start) }
            return "Скоро"
        }
        if let end = deal.endsAt {
            let left = end.timeIntervalSinceNow
            if left <= 0 { return "Раздача завершилась" }
            return "осталось " + remainingText(left)
        }
        return "Бесплатно сейчас"
    }

    private func remainingText(_ seconds: TimeInterval) -> String {
        let totalMinutes = Int(seconds / 60)
        let days = totalMinutes / (60 * 24)
        let hours = (totalMinutes / 60) % 24
        let minutes = totalMinutes % 60
        if days > 0 { return "\(days) дн \(hours) ч" }
        if hours > 0 { return "\(hours) ч \(minutes) мин" }
        return "\(max(1, minutes)) мин"
    }

    private func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "d MMM, HH:mm"
        f.locale = Locale(identifier: "ru_RU")
        return f.string(from: date).replacingOccurrences(of: ".", with: "")
    }
}
