import SwiftUI

struct RemoteImage: View {
    let url: String?
    var body: some View {
        Group {
            if let urlString = url, let link = URL(string: urlString) {
                AsyncImage(url: link) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        placeholder
                    case .empty:
                        ZStack {
                            Color.cardSoft
                            ProgressView().tint(.textSecondary)
                        }
                    @unknown default:
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .clipped()
    }

    private var placeholder: some View {
        ZStack {
            Color.cardSoft
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.textSecondary.opacity(0.5))
        }
    }
}

struct PlatformBadge: View {
    let platform: GamePlatform
    var size: CGFloat = 22

    var body: some View {
        Text(platform.letter)
            .font(.system(size: size * 0.58, weight: .heavy))
            .foregroundColor(Pal.badgeText(platform))
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).fill(Pal.accent(platform)))
    }
}

struct StoreBadge: View {
    let store: DealStore
    var size: CGFloat = 22

    private var color: Color {
        switch store {
        case .epic: return .white
        case .steam: return Color(hex: 0x66C0F4)
        case .gog: return Color(hex: 0xC56BFF)
        }
    }

    private var textColor: Color {
        store == .epic ? Color(hex: 0x101010) : .white
    }

    var body: some View {
        Text(store.letter)
            .font(.system(size: size * 0.58, weight: .heavy))
            .foregroundColor(textColor)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).fill(color))
    }
}

struct TagBadge: View {
    let text: String
    var color: Color = .cardSoft
    var textColor: Color = .textPrimary

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(textColor)
            .lineLimit(1)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Capsule().fill(color))
    }
}

struct ChipButton: View {
    let title: String
    var active: Bool = false
    var accent: Color = .white
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(active ? Color(hex: 0x0B0F16) : .textPrimary)
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(active ? accent : Color.white.opacity(0.07)))
                .overlay(Capsule().stroke(active ? accent.opacity(0) : Color.white.opacity(0.10), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct PriceRowView: View {
    let game: Game
    var accent: Color = .white

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let original = game.originalPriceText, game.hasDiscount {
                Text(original)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(.textSecondary)
                    .strikethrough(true, color: .textSecondary)
                    .lineLimit(1)
            }
            Text(game.priceText ?? (game.isFree ? "Бесплатно" : (game.subscriptionIncluded ? "Включено" : "Цена не указана")))
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(game.isFree ? .good : .textPrimary)
                .lineLimit(1)
            if let converted = game.convertedPriceText {
                Text(converted)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.textSecondary)
                    .lineLimit(1)
            }
        }
    }
}

struct GameBadgesRow: View {
    let game: Game
    var historicalLow: Bool = false
    var myRating: Int? = nil

    var body: some View {
        HStack(spacing: 5) {
            if game.discountPercent > 0 {
                TagBadge(text: "−\(game.discountPercent)%", color: Color(hex: 0xA3E635).opacity(0.92), textColor: Color(hex: 0x10210A))
            }
            if historicalLow {
                TagBadge(text: "Исторический минимум", color: Color(hex: 0x1E7F4A), textColor: .white)
            }
            if game.comingSoon {
                TagBadge(text: "Скоро в продаже", color: Color(hex: 0x28457A), textColor: .white)
            }
            if game.regionRestricted {
                TagBadge(text: "Недоступно в РФ", color: Color(hex: 0x6B2B2B), textColor: .white)
            }
            if game.subscriptionIncluded {
                TagBadge(text: game.subscriptionBadge, color: Color(hex: 0x1F5C3A), textColor: .white)
            }
            if game.hasNso {
                TagBadge(text: "Nintendo Switch Online", color: Color(hex: 0x7A1E26), textColor: .white)
            }
            if let rating = myRating {
                TagBadge(text: "Моя оценка: \(rating)/5", color: Color(hex: 0x4A3A12), textColor: Color(hex: 0xFFD86A))
            }
        }
    }
}

struct GameCard: View {
    let game: Game
    var accent: Color = .white
    var targetText: String? = nil
    var historicalLow: Bool = false
    var myRating: Int? = nil
    var isFavorite: Bool = false
    var priceTextOverride: String? = nil
    var onTap: (() -> Void)? = nil
    var onToggleFavorite: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack(alignment: .topLeading) {
                RemoteImage(url: game.headerImage)
                    .frame(width: 120, height: 68)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                PlatformBadge(platform: game.platform, size: 20).padding(4)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(game.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                GameBadgesRow(game: game, historicalLow: historicalLow, myRating: myRating)
                if let override = priceTextOverride {
                    Text(override).font(.system(size: 16, weight: .bold)).foregroundColor(accent)
                } else {
                    PriceRowView(game: game, accent: accent)
                }
                if let savings = game.savingsText {
                    Text(savings).font(.system(size: 12, weight: .medium)).foregroundColor(.good)
                }
                if let targetText {
                    Text(targetText)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(targetText.contains("достигнута") ? .good : .textSecondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
            if let onToggleFavorite {
                Button(action: onToggleFavorite) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(isFavorite ? .pink : .textSecondary)
                        .padding(4)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .glassCard()
        .contentShape(Rectangle())
        .onTapGesture { onTap?() }
    }
}

struct FilterSheet: View {
    let title: String
    let options: [FilterOption]
    let selectedId: String
    var accent: Color = .white
    var onSelect: (FilterOption) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.textPrimary)
                    .padding(.top, 18)
                    .padding(.bottom, 4)
                ForEach(options) { option in
                    Button {
                        onSelect(option)
                        dismiss()
                    } label: {
                        HStack {
                            Text(option.label)
                                .font(.system(size: 15, weight: option.id == selectedId ? .semibold : .regular))
                                .foregroundColor(option.id == selectedId ? accent : .textPrimary)
                                .lineLimit(1)
                            Spacer()
                            if option.id == selectedId {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(accent)
                            }
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 48)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(option.id == selectedId ? Color.white.opacity(0.06) : Color.clear))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
        }
        .background(Color(hex: 0x10151E).ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

struct ErrorStateView: View {
    let message: String
    var retry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 34))
                .foregroundColor(.warn)
            Text("Что-то пошло не так")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.textPrimary)
            Text(message)
                .font(.system(size: 14))
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
            Button(action: retry) {
                Text("Повторить")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(hex: 0x0B0F16))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color.white))
            }
            .buttonStyle(.plain)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .glassCard()
    }
}

struct EmptyStateView: View {
    let title: String
    var subtitle: String? = nil
    var buttonTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 10) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.textPrimary)
                .multilineTextAlignment(.center)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
            }
            if let buttonTitle, let action {
                Button(action: action) {
                    Text(buttonTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.textPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.white.opacity(0.10)))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .glassCard()
    }
}

struct LoadingCardsView: View {
    var body: some View {
        VStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { _ in
                HStack(alignment: .top, spacing: 12) {
                    RoundedRectangle(cornerRadius: 10).fill(Color.cardSoft).frame(width: 120, height: 68)
                    VStack(alignment: .leading, spacing: 8) {
                        RoundedRectangle(cornerRadius: 6).fill(Color.cardSoft).frame(height: 14).frame(maxWidth: 180)
                        RoundedRectangle(cornerRadius: 6).fill(Color.cardSoft).frame(height: 12).frame(maxWidth: 90)
                        RoundedRectangle(cornerRadius: 6).fill(Color.cardSoft).frame(height: 16).frame(maxWidth: 110)
                    }
                    Spacer()
                }
                .padding(12)
                .glassCard()
            }
        }
    }
}

struct PlatformSwitcherBar: View {
    @Binding var selected: GamePlatform
    var onChange: ((GamePlatform) -> Void)? = nil

    var body: some View {
        HStack(spacing: 8) {
            ForEach(GamePlatform.allCases) { platform in
                Button {
                    selected = platform
                    onChange?(platform)
                } label: {
                    HStack(spacing: 6) {
                        PlatformBadge(platform: platform, size: 22)
                        if selected == platform {
                            Text(platform.title)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(Color(hex: 0x0B0F16))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, selected == platform ? 10 : 6)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(selected == platform ? Pal.accent(platform) : Color.white.opacity(0.06)))
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
    }
}
