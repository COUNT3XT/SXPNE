import SwiftUI
import Charts

struct DetailsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let game: Game
    @State private var detail: Game? = nil
    @State private var isLoading = true
    @State private var loadError: String? = nil
    @State private var targetInput = ""
    @State private var targetMessage: String? = nil
    @State private var stars = 0
    @State private var note = ""
    @State private var ratingMessage: String? = nil
    @State private var didInitFields = false

    private var current: Game { detail ?? game }
    private var accent: Color { Pal.accent(game.platform) }
    private var currency: String { current.currency ?? game.platform.defaultCurrency }
    private var points: [PricePoint] { store.history(for: current) }
    private var targetItem: FavoriteItem? { store.favoriteItem(current) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Pal.bg(game.platform).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    coverBlock
                    titleBlock
                    priceCard
                    actionRow
                    if let description = current.shortDescription, !description.isEmpty {
                        descriptionCard(description)
                    }
                    infoCard
                    screenshotsBlock
                    historyCard
                    targetCard
                    ratingCard
                    storeLink
                }
                .padding(.horizontal, 14)
                .padding(.top, 54)
                .padding(.bottom, 30)
            }
            topBar
        }
        .task { await loadDetails() }
        .onChange(of: store.favorites.count) { _ in
            syncFields()
        }
    }

    // MARK: - Верхняя панель

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.black.opacity(0.45)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Закрыть")
            Spacer()
            ShareLink(item: shareURL) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.black.opacity(0.45)))
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }

    private var shareURL: URL {
        URL(string: current.link ?? SupportContacts.repoURL) ?? URL(string: SupportContacts.repoURL)!
    }

    // MARK: - Блоки

    private var coverBlock: some View {
        RemoteImage(url: current.headerImage)
            .frame(height: 190)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(alignment: .bottomLeading) {
                PlatformBadge(platform: game.platform, size: 28).padding(10)
            }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(current.name)
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(metaLine)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    GameBadgesRow(game: current, historicalLow: store.isHistoricalLow(current), myRating: store.rating(for: current)?.stars)
                    if let label = current.reviewLabel {
                        TagBadge(text: (current.reviewPercent != nil ? "\(current.reviewPercent!)% · " : "") + label, color: Color(hex: 0x1E3A5C), textColor: .white)
                    }
                }
            }
        }
    }

    private var metaLine: String {
        var parts: [String] = [game.platform.storeTitle]
        if let date = current.releaseDate, !date.isEmpty { parts.append(date) }
        if !current.genres.isEmpty { parts.append(current.genres.prefix(3).joined(separator: ", ")) }
        return parts.joined(separator: " · ")
    }

    private var priceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if isLoading && detail == nil {
                HStack(spacing: 8) {
                    ProgressView().tint(accent)
                    Text("Уточняем цену в \(game.platform.storeTitle)…")
                        .font(.system(size: 13))
                        .foregroundColor(.textSecondary)
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    if let original = current.originalPriceText, current.hasDiscount {
                        Text(original)
                            .font(.system(size: 15))
                            .foregroundColor(.textSecondary)
                            .strikethrough(true, color: .textSecondary)
                    }
                    Text(current.priceText ?? (current.isFree ? "Бесплатно" : (current.subscriptionIncluded ? "Включено" : "Цена не указана")))
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundColor(current.isFree ? .good : accent)
                }
                if let converted = current.convertedPriceText {
                    Text(converted + " · по курсу ЦБ РФ")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.textSecondary)
                }
                if let savings = current.savingsCents {
                    Text("Экономия ≈ " + Money.format(savings, currency))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.good)
                }
                if current.regionRestricted {
                    Text("Недоступно в РФ — показана цена региона и пересчёт в рубли.")
                        .font(.system(size: 12))
                        .foregroundColor(.warn)
                }
                if current.subscriptionIncluded {
                    Text(current.subscriptionLine)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.good)
                }
                if current.comingSoon {
                    Text("Игра ещё не вышла — цена предзаказа.")
                        .font(.system(size: 12))
                        .foregroundColor(.textSecondary)
                }
            }
            if let loadError {
                Text(loadError)
                    .font(.system(size: 12))
                    .foregroundColor(.warn)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(fill: Color(hex: 0x121821), radius: 16)
    }

    private var actionRow: some View {
        HStack(spacing: 10) {
            Button {
                store.toggleFavorite(current)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: store.isFavorite(current) ? "heart.fill" : "heart")
                    Text(store.isFavorite(current) ? "В избранном" : "В избранное")
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(store.isFavorite(current) ? .pink : .textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            ShareLink(item: shareURL) {
                HStack(spacing: 6) {
                    Image(systemName: "square.and.arrow.up")
                    Text("Поделиться")
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.08)))
            }
        }
    }

    private func descriptionCard(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Описание")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Информация")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
            infoRow("Разработчик", current.developers.joined(separator: ", "))
            infoRow("Издатель", current.publishers.joined(separator: ", "))
            infoRow("Жанры", current.genres.joined(separator: ", "))
            infoRow("Платформы", current.supportedPlatforms.isEmpty ? current.platforms.joined(separator: ", ") : current.supportedPlatforms.joined(separator: ", "))
            infoRow("Дата выхода", current.releaseDate ?? "")
            if game.platform == .steam {
                infoRow("Русский язык", current.hasRussian ? "Да" : "Нет")
            }
            if let mc = current.metacritic { infoRow("Metacritic", String(mc)) }
            if let age = current.ageRating { infoRow("Возрастной рейтинг", age) }
            if let nso = current.nsoFeatures { infoRow("Nintendo Switch Online", nso) }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    @ViewBuilder
    private func infoRow(_ title: String, _ value: String) -> some View {
        if !value.isEmpty {
            HStack(alignment: .top, spacing: 8) {
                Text(title)
                    .font(.system(size: 13))
                    .foregroundColor(.textSecondary)
                    .frame(width: 130, alignment: .leading)
                Text(value)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder
    private var screenshotsBlock: some View {
        if !current.screenshots.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Скриншоты")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.textPrimary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(current.screenshots.prefix(12)), id: \.self) { link in
                            RemoteImage(url: link)
                                .frame(width: 210, height: 118)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard()
        }
    }

    // MARK: - История цен

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("История цен")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
            if let stats = store.stats(for: current) {
                priceChart
                HStack(spacing: 8) {
                    statBox("Было", Money.format(stats.first, currency))
                    statBox("Стало", Money.format(stats.last, currency))
                    statBox("Минимум", Money.format(stats.min, currency))
                    statBox("Средняя", Money.format(stats.avg, currency))
                }
                Text("Наблюдений: \(stats.count)")
                    .font(.system(size: 12))
                    .foregroundColor(.textSecondary)
            } else {
                Text("История накопится после нескольких проверок цены — откройте карточку позже или обновите избранное.")
                    .font(.system(size: 13))
                    .foregroundColor(.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var priceChart: some View {
        let data = Array(points.suffix(40))
        return Chart(data) { point in
            LineMark(
                x: .value("Дата", point.date),
                y: .value("Цена", Double(point.finalCents) / 100.0)
            )
            .foregroundStyle(accent)
            .interpolationMethod(.catmullRom)
            AreaMark(
                x: .value("Дата", point.date),
                y: .value("Цена", Double(point.finalCents) / 100.0)
            )
            .foregroundStyle(LinearGradient(colors: [accent.opacity(0.35), accent.opacity(0.02)], startPoint: .top, endPoint: .bottom))
            .interpolationMethod(.catmullRom)
        }
        .frame(height: 130)
    }

    private func statBox(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 11))
                .foregroundColor(.textSecondary)
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.05)))
    }

    // MARK: - Целевая цена

    private var targetCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Целевая цена, \(Money.symbol(currency))")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
            if let item = targetItem, let target = item.targetCents {
                Text("Цель: \(Money.format(target, currency))")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.textPrimary)
                if let status = store.targetText(for: current) {
                    Text(status)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(status.contains("достигнута") ? .good : .textSecondary)
                }
            } else {
                Text("Не задана — укажите сумму, и мы добавим игру в избранное и проверим цену.")
                    .font(.system(size: 13))
                    .foregroundColor(.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                TextField("Сумма", text: $targetInput)
                    .keyboardType(currency == "RUB" ? .numberPad : .decimalPad)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.07)))
                    .onChange(of: targetInput) { newValue in
                        let filtered = Money.filterTargetInput(newValue, currency)
                        if filtered != newValue { targetInput = filtered }
                    }
                Button {
                    saveTarget()
                } label: {
                    Text("Сохранить")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Color(hex: 0x0B0F16))
                        .padding(.horizontal, 16)
                        .frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 12).fill(accent))
                }
                .buttonStyle(.plain)
                if targetItem?.targetCents != nil {
                    Button {
                        store.setTarget(current, targetCents: nil)
                        targetInput = ""
                        targetMessage = "Цель убрана"
                        syncFields()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.textSecondary)
                            .frame(width: 44, height: 44)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.07)))
                    }
                    .buttonStyle(.plain)
                }
            }
            if let targetMessage {
                Text(targetMessage)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(targetMessage.contains("сохранена") || targetMessage.contains("убрана") ? .good : .warn)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    // MARK: - Моя оценка

    private var ratingCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Моя оценка")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
            HStack(spacing: 6) {
                ForEach(1..<6, id: \.self) { i in
                    Button {
                        stars = i
                    } label: {
                        Image(systemName: i <= stars ? "star.fill" : "star")
                            .font(.system(size: 24))
                            .foregroundColor(i <= stars ? Color(hex: 0xFFD86A) : .textSecondary)
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            TextField("Заметка (до 500 символов)", text: $note, axis: .vertical)
                .lineLimit(2...4)
                .font(.system(size: 14))
                .foregroundColor(.textPrimary)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.07)))
                .onChange(of: note) { newValue in
                    if newValue.count > 500 { note = String(newValue.prefix(500)) }
                }
            HStack(spacing: 8) {
                Button {
                    saveRating()
                } label: {
                    Text("Сохранить")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Color(hex: 0x0B0F16))
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .background(RoundedRectangle(cornerRadius: 12).fill(accent))
                }
                .buttonStyle(.plain)
                if store.rating(for: current) != nil {
                    Button {
                        store.removeRating(current)
                        stars = 0
                        note = ""
                        ratingMessage = "Оценка удалена"
                    } label: {
                        Text("Удалить")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.textPrimary)
                            .padding(.horizontal, 16)
                            .frame(height: 40)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }
            }
            if let ratingMessage {
                Text(ratingMessage)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(ratingMessage.contains("сохранена") ? .good : .textSecondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    @ViewBuilder
    private var storeLink: some View {
        if let linkString = current.link, let url = URL(string: linkString) {
            Link(destination: url) {
                Text("Открыть в \(game.platform.storeTitle)")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(Color(hex: 0x0B0F16))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 16).fill(accent))
            }
        }
    }

    // MARK: - Действия

    private func syncFields() {
        stars = store.rating(for: current)?.stars ?? 0
        note = store.rating(for: current)?.note ?? ""
        if let target = targetItem?.targetCents {
            targetInput = Money.editableAmount(target, currency)
        }
    }

    private func saveTarget() {
        guard let cents = Money.parseTarget(targetInput, currency) else {
            targetMessage = "Введите сумму больше нуля"
            return
        }
        store.setTarget(current, targetCents: cents)
        targetMessage = "Цель сохранена: " + Money.format(cents, currency)
        syncFields()
    }

    private func saveRating() {
        guard stars >= 1 else {
            ratingMessage = "Выберите оценку от 1 до 5"
            return
        }
        store.saveRating(current, stars: stars, note: note)
        ratingMessage = "Оценка сохранена"
    }

    private func loadDetails() async {
        store.recordPrice(current)
        if !didInitFields {
            didInitFields = true
            syncFields()
        }
        isLoading = true
        defer { isLoading = false }
        do {
            if let fresh = try await CatalogService.shared.details(for: game) {
                var merged = current
                merged.priceText = fresh.priceText
                merged.originalPriceText = fresh.originalPriceText
                merged.finalPriceCents = fresh.finalPriceCents
                merged.discountPercent = fresh.discountPercent
                merged.currency = fresh.currency
                merged.isFree = fresh.isFree
                merged.available = fresh.available
                merged.regionRestricted = fresh.regionRestricted
                merged.convertedPriceText = fresh.convertedPriceText
                merged.comingSoon = fresh.comingSoon
                merged.shortDescription = fresh.shortDescription ?? merged.shortDescription
                merged.developers = fresh.developers.isEmpty ? merged.developers : fresh.developers
                merged.publishers = fresh.publishers.isEmpty ? merged.publishers : fresh.publishers
                merged.genres = fresh.genres.isEmpty ? merged.genres : fresh.genres
                merged.screenshots = fresh.screenshots.isEmpty ? merged.screenshots : fresh.screenshots
                merged.platforms = fresh.platforms.isEmpty ? merged.platforms : fresh.platforms
                merged.supportedPlatforms = fresh.supportedPlatforms.isEmpty ? merged.supportedPlatforms : fresh.supportedPlatforms
                merged.subscriptionIncluded = fresh.subscriptionIncluded || merged.subscriptionIncluded
                merged.subscriptionNote = fresh.subscriptionNote ?? merged.subscriptionNote
                detail = merged
                store.recordPrice(merged)
                store.updateFavoriteGame(merged)
                if let idx = store.favorites.firstIndex(where: { $0.game.storageKey == merged.storageKey }) {
                    store.checkTarget(index: idx)
                }
                syncFields()
            }
        } catch {
            loadError = "Не удалось обновить цену: \(error.localizedDescription)"
        }
    }
}
