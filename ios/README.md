# SXPNE для iOS (1.0.0)

Первая iOS-версия SXPNE — SwiftUI-приложение для iPhone (iOS 16.0+) с теми же пятью магазинами, что и Android-версия: **Steam**, **Xbox (Microsoft Store)**, **PlayStation Store**, **Nintendo eShop** и **Epic Games Store**.

© 2026 BLACKBOX DEV · SXPNE. Все права защищены.

## Что умеет

- **Поиск** по пяти площадкам (с переключателем S / X / E / P / N) и недавними запросами.
- **Каталоги «Новинки» и «Скидки»** с фильтрами: жанр, платформа/устройство, язык (Steam), цена, скидка, «Бесплатные», сортировка. Выбранные фильтры запоминаются для каждой площадки и режима.
- **Глобальные вкладки** (без переключателя площадок):
  - **«Раздачи»** — бесплатные игры Epic Games (недельные раздачи с таймером), Steam (бесплатные предложения) и GOG;
  - **«Steam vs Epic»** — сравнение цен Steam и Epic по скидкам обоих магазинов или по поиску;
  - **«Бюджет»** — скидки до указанной суммы в рублях (курс ЦБ РФ, запасное значение 83 ₽/$), фильтр по площадке.
- **Карточка игры**: цены и скидки, «экономия», региональные ограничения, описание, жанры, платформы, скриншоты, отзывы Steam, Metacritic, возрастной рейтинг, **история цен с графиком** (Swift Charts) и **целевая цена**.
- **Избранное**: добавление сердечком, целевая цена (игра автоматически попадает в избранное), сводка «N игр · экономия X», обновление цен.
- **Уведомления**: локальный пуш «Игра X упала до Y — твоя цель!» при достижении цели (UNUserNotificationCenter); фоновая проверка избранного через BGTaskScheduler (`com.blackboxdev.sxpne.refresh`, не чаще ~раза в несколько часов — время выбирает iOS).
- **Локальный рейтинг**: звёзды 1–5 и заметка до 500 символов, никуда не отправляется; бейдж «Моя оценка: N/5» на карточках.
- **Настройки**: уведомления, поддержка (Telegram и e-mail `stasav4enko999@gmail.com`), обновления (GitHub Releases), «Что нового».
- **Виджет на iOS в первой версии не делался** — оставлен на следующие версии.

## Архитектура

- SwiftUI, Swift Concurrency (`async`/`await`, `TaskGroup`), `URLSession` + `JSONSerialization`/`Codable`, Swift Charts, UserNotifications, BackgroundTasks.
- Без сторонних зависимостей (нет CocoaPods/SPM-пакетов) — проект собирается одним `xcodebuild`.
- Хранение: JSON-файлы в `Application Support/SXPNE` (избранное, история цен, рейтинги, настройки) + `UserDefaults`-совместимые настройки в том же JSON; кэш ответов — память + файлы в `Caches/sxpne-cache` (TTL 5 минут для каталогов, 10 минут для раздач, 6 часов для курса ЦБ; при сбое сети отдаётся последний удачный снимок).
- Площадки: `SteamService`, `XboxService`, `EpicService`, `PlayStationService`, `NintendoService`; фасад — `CatalogService`; глобальные вкладки — `DealsService`, `CompareService`, `BudgetService`.

```
ios/
├── project.yml                 # XcodeGen: таргет SXPNE, bundle id com.blackboxdev.sxpne, iOS 16.0
├── Support/Info.plist          # CFBundleDisplayName SXPNE, BGTaskSchedulerPermittedIdentifiers, UIBackgroundModes fetch
└── SXPNE/
    ├── App/                    # SXPNEApp (@main), RootView (сплэш, 6 вкладок, «Что нового»)
    ├── Models/                 # Game, GamePlatform, CatalogModels (фильтры и сортировки)
    ├── Core/                   # HTTP, DataCache, RateService (курс ЦБ), Money, JSONHelpers, Secrets.generated.swift
    ├── Services/               # SteamService, XboxService, EpicService, PlayStationService, NintendoService,
    │                           # DealsService, CompareService, BudgetService, CatalogService, Store, Notifications
    ├── UI/                     # Theme, Components, CatalogView, SearchView, DealsView, CompareView, BudgetView,
    │                           # FavoritesView, DetailsView, SettingsView, SplashView
    └── Resources/Assets.xcassets/AppIcon.appiconset (1024×1024)
```

## Сборка

### GitHub Actions (рекомендуется)

Workflow **`.github/workflows/ios-build.yml`** (macos-latest) запускается при push в `main` с изменениями в `ios/` или workflow, при публикации релиза и вручную (`workflow_dispatch`):

1. `brew install xcodegen`;
2. из секретов репозитория подставляются публичные клиентские идентификаторы в `ios/SXPNE/Core/Secrets.generated.swift` (`SXPNE_ALGOLIA_APP_ID`, `SXPNE_ALGOLIA_API_KEY`, `SXPNE_PS_HASH_SEARCH`, `SXPNE_PS_HASH_GRID`, `SXPNE_PS_HASH_CTA`);
3. `xcodegen generate` → `SXPNE.xcodeproj`;
4. `xcodebuild archive` для `generic/platform=iOS` с `CODE_SIGNING_ALLOWED=NO` (без подписи);
5. `Payload/SXPNE.app` упаковывается в **unsigned `SXPNE.ipa`** и загружается артефактом **`SXPNE-ipa`** (плюс `xcodebuild-log` при ошибке);
6. при событии `release` этот же workflow прикрепляет `SXPNE.ipa` к релизу через `gh release upload`.

Готовый файл — в артефактах запуска Actions и в релизе **v2.0.0** (ассет `SXPNE.ipa`).

### Локально на Mac

```bash
brew install xcodegen
cd ios
xcodegen generate
open SXPNE.xcodeproj      # Run ▶ на iPhone (подпись своей командой) или:
xcodebuild archive -project SXPNE.xcodeproj -scheme SXPNE -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -archivePath ../build/SXPNE.xcarchive \
  CODE_SIGNING_ALLOWED=NO
```

Без ключей Algolia/PlayStation поиск Nintendo и PlayStation будет показывать понятное сообщение «не настроен ключ» — остальные площадки работают.

## Установка unsigned IPA

- Apple Developer **не требуется**: IPA не подписан, его переподписывает ваш Apple ID на устройстве.
- **AltStore / AltStore PAL**: положить `SXPNE.ipa` в папку AltStore (или «My Apps → +») — AltStore подпишет и установит; срок действия подписи — **7 дней**, продлевать через AltStore на том же Wi-Fi.
- **MobAI** и аналогичные sideload-инструменты: загрузить `SXPNE.ipa`, войти своим Apple ID, установить; действует те же 7 дней до продления.
- Ограничения бесплатной подписи: до 3 приложений и 10 App ID на устройство, push-уведомления доступны только с платным аккаунтом Apple Developer (на бесплатном локальные уведомления работают, пока приложение запущено или после возобновления подписи).
- Требуется iPhone на **iOS 16.0+**; iPad-нативная вёрстка не заявлена (TARGETED_DEVICE_FAMILY = 1).

## Ограничения iOS-версии

- **Раздачи**: подключены Epic Games, Steam и GOG; PS Plus и Game Pass без авторизации недоступны.
- **Steam vs Epic**: матчинг по точному нормализованному названию (без `™ ® ©`, регистра и знаков препинания).
- **PlayStation и Nintendo**: регион US, цены в долларах с пересчётом по ЦБ; ключи Algolia и persisted-query хэши PlayStation — публичные клиентские идентификаторы, передаются в сборку из секретов GitHub Actions и не хранятся в исходниках.
- **Xbox**: цены в долларах, HTML-ленты без серверной сортировки — сортировка по цене/скидке локальная по загруженной странице.
- **Фоновое обновление** цен избранного и уведомления — по расписанию iOS (BGTaskScheduler), точное время не гарантируется.

---

© 2026 BLACKBOX DEV · SXPNE. Все права защищены.
