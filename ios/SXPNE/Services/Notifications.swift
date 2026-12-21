import Foundation
import UserNotifications
import BackgroundTasks

enum NotificationService {
    static func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func notifyTargetReached(game: Game, targetCents: Int) {
        let price = game.priceText ?? Money.format(game.finalPriceCents, game.currency)
        let content = UNMutableNotificationContent()
        content.title = "Игра \(game.name) упала до \(price) — твоя цель!"
        content.body = "Цель: " + Money.format(targetCents, game.currency ?? game.platform.defaultCurrency)
        content.sound = .default
        let request = UNNotificationRequest(identifier: "target-\(game.storageKey)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}

/// Фоновая проверка избранного (BGTaskScheduler, идентификатор com.blackboxdev.sxpne.refresh).
final class RefreshEngine {
    static let shared = RefreshEngine()
    static let taskIdentifier = "com.blackboxdev.sxpne.refresh"
    private var registered = false

    func registerBackgroundTask() {
        guard !registered else { return }
        registered = true
        BGTaskScheduler.shared.register(forTaskWithIdentifier: RefreshEngine.taskIdentifier, using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            self.handle(refreshTask)
        }
    }

    func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: RefreshEngine.taskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 6 * 3600)
        try? BGTaskScheduler.shared.submit(request)
    }

    private func handle(_ task: BGAppRefreshTask) {
        schedule()
        let work = Task { @MainActor in
            await AppStore.shared.refreshFavoritesPrices()
            task.setTaskCompleted(success: true)
        }
        task.expirationHandler = {
            work.cancel()
        }
    }
}

enum SupportContacts {
    static let telegramChatURL = "https://t.me/+ANBrHxUcs2JlY2Fi"
    static let supportEmail = "stasav4enko999@gmail.com"
    static let releasesURL = "https://github.com/COUNT3XT/SXPNE/releases"
    static let repoURL = "https://github.com/COUNT3XT/SXPNE"
    static let appVersion = "1.0.0"
    static let buildNumber = "1"
    static let copyright = "© 2026 BLACKBOX DEV · SXPNE. Все права защищены."

    static var mailtoURL: String {
        "mailto:\(supportEmail)?subject=" + urlEncode("SXPNE \(appVersion) (iOS) поддержка")
    }

    static func whatsNew(version: String) -> [String] {
        [
            "Первая версия SXPNE для iOS: Steam, Xbox, PlayStation, Nintendo и Epic Games Store в одном приложении",
            "Поиск по всем площадкам и каталоги «Новинки» / «Скидки» с фильтрами: жанр, платформа, язык, цена, скидка, сортировка",
            "Глобальные вкладки «Раздачи», «Steam vs Epic» и «Бюджет» — без переключателя площадок",
            "Карточка игры: цены и скидки, описание, скриншоты, рейтинг, история цен с графиком и целевая цена",
            "Избранное, локальные уведомления о достижении цели и фоновое обновление цен",
            "Локальная оценка игр (звёзды и заметка) — никуда не отправляется"
        ]
    }
}
