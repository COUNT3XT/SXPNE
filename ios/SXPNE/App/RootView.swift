import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case search, catalog, deals, compare, budget, favorites

    var id: String { rawValue }

    var title: String {
        switch self {
        case .search: return "Поиск"
        case .catalog: return "Скидки"
        case .deals: return "Раздачи"
        case .compare: return "S vs E"
        case .budget: return "Бюджет"
        case .favorites: return "Избранное"
        }
    }

    var icon: String {
        switch self {
        case .search: return "magnifyingglass"
        case .catalog: return "tag.fill"
        case .deals: return "gift.fill"
        case .compare: return "arrow.left.arrow.right"
        case .budget: return "banknote.fill"
        case .favorites: return "heart.fill"
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: AppStore

    @State private var tab: AppTab = .catalog
    @State private var platform: GamePlatform = .steam
    @State private var showSplash = true
    @State private var showWhatsNew = false

    var body: some View {
        ZStack {
            if showSplash {
                SplashView {
                    withAnimation(.easeOut(duration: 0.3)) {
                        showSplash = false
                    }
                }
                .transition(.opacity)
            } else {
                main
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            platform = store.settings.selectedPlatform
            if store.settings.lastWhatsNew != SupportContacts.appVersion {
                showWhatsNew = true
            }
        }
        .sheet(isPresented: $showWhatsNew) {
            whatsNewSheet
        }
    }

    private var main: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            VStack(spacing: 0) {
                Group {
                    switch tab {
                    case .search:
                        SearchView(platform: $platform)
                    case .catalog:
                        CatalogView(platform: platform)
                    case .deals:
                        DealsView()
                    case .compare:
                        CompareView()
                    case .budget:
                        BudgetView()
                    case .favorites:
                        FavoritesView(platform: $platform)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                bottomBar
            }
        }
        .task {
            RefreshEngine.shared.schedule()
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 2) {
            ForEach(AppTab.allCases) { item in
                Button {
                    tab = item
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(.system(size: 17, weight: .semibold))
                        Text(item.title)
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundColor(tab == item ? tabAccent(item) : .textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 14).fill(tab == item ? tabAccent(item).opacity(0.14) : Color.clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .padding(.bottom, 2)
        .background(Color(hex: 0x0D1119).ignoresSafeArea(edges: .bottom))
    }

    private func tabAccent(_ item: AppTab) -> Color {
        switch item {
        case .deals: return Pal.dealsAccent
        case .compare: return Pal.compareAccent
        case .budget: return Pal.budgetAccent
        case .search, .catalog, .favorites: return Pal.accent(platform)
        }
    }

    private var whatsNewSheet: some View {
        ZStack {
            Color(hex: 0x10151E).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                Text("Что нового в SXPNE \(SupportContacts.appVersion)")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundColor(.textPrimary)
                    .padding(.top, 18)
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(SupportContacts.whatsNew(version: SupportContacts.appVersion), id: \.self) { line in
                            Text("• " + line)
                                .font(.system(size: 14))
                                .foregroundColor(.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button {
                    store.settings.lastWhatsNew = SupportContacts.appVersion
                    store.saveSettings()
                    showWhatsNew = false
                } label: {
                    Text("Ок")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color(hex: 0x0B0F16))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .presentationDetents([.medium, .large])
    }
}
