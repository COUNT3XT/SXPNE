import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let accent = Color(hex: 0x8FD0FF)

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    notificationsCard
                    supportCard
                    updatesCard
                    aboutCard
                    whatsNewCard
                    Text(SupportContacts.copyright)
                        .font(.system(size: 12))
                        .foregroundColor(.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 24)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Настройки")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(.textPrimary)
                Text("Уведомления и поддержка · SXPNE \(SupportContacts.appVersion) (iOS)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.textSecondary)
            }
            Spacer(minLength: 0)
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Закрыть")
        }
        .padding(.top, 12)
    }

    private var notificationsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Уведомления")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
            Toggle(isOn: Binding(
                get: { store.settings.notificationsEnabled },
                set: { value in
                    store.settings.notificationsEnabled = value
                    store.saveSettings()
                    if value { NotificationService.requestAuthorization() }
                }
            )) {
                Text("Пуш «Игра X упала до Y — твоя цель!»")
                    .font(.system(size: 14))
                    .foregroundColor(.textPrimary)
            }
            .tint(accent)
            Text("Проверка цен избранного — при открытии «Избранного» кнопкой обновления и в фоне (iOS сама выбирает время, обычно не чаще раза в несколько часов).")
                .font(.system(size: 12))
                .foregroundColor(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var supportCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Поддержка")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
            Link(destination: URL(string: SupportContacts.telegramChatURL) ?? URL(string: SupportContacts.repoURL)!) {
                Text("Написать в поддержку (Telegram)")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(hex: 0x0B0F16))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 14).fill(accent))
            }
            Link(destination: URL(string: SupportContacts.mailtoURL) ?? URL(string: SupportContacts.repoURL)!) {
                Text("Написать на почту")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.08)))
            }
            Text("Почта: \(SupportContacts.supportEmail). Онлайн-чата, аккаунтов и бэкенда нет.")
                .font(.system(size: 12))
                .foregroundColor(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var updatesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Обновления")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
            Text("Текущая версия: \(SupportContacts.appVersion) (\(SupportContacts.buildNumber))")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.textPrimary)
            Text("iOS-версия ставится через AltStore / MobAI (неподписанный IPA переподписывается вашим Apple ID, срок действия — 7 дней). Новые сборки выкладываются в GitHub Releases.")
                .font(.system(size: 12))
                .foregroundColor(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Link(destination: URL(string: SupportContacts.releasesURL) ?? URL(string: SupportContacts.repoURL)!) {
                Text("Открыть GitHub Releases")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.08)))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("О приложении")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
            Text("SXPNE — цены, скидки, раздачи и история цен для Steam, Xbox, PlayStation, Nintendo и Epic Games Store.")
                .font(.system(size: 13))
                .foregroundColor(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Автор — независимый разработчик BLACKBOX DEV. Связь — в Telegram-поддержке или на почте.")
                .font(.system(size: 13))
                .foregroundColor(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(SupportContacts.copyright)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.textPrimary)
            ShareLink(item: URL(string: SupportContacts.repoURL) ?? URL(string: SupportContacts.releasesURL)!) {
                Text("Поделиться приложением")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.08)))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var whatsNewCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Что нового в \(SupportContacts.appVersion)")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.textPrimary)
            ForEach(SupportContacts.whatsNew(version: SupportContacts.appVersion), id: \.self) { line in
                Text("• " + line)
                    .font(.system(size: 13))
                    .foregroundColor(.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}
