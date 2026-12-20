# SXPNE — цены и скидки Steam · Xbox · PlayStation · Nintendo · Epic Games Store (Android)

Android-приложение для поиска игр, отслеживания цен и скидок сразу в пяти магазинах — **Steam**, **Xbox (Microsoft Store)**, **PlayStation Store**, **Nintendo eShop** и **Epic Games Store** — в едином тёмном «стеклянном» интерфейсе (Jetpack Compose, Material 3).

Версия: **1.7.0** (`versionCode 13`), `minSdk 24` (Android 7.0), `targetSdk 35`, release-сборка с R8 (`minifyEnabled` + `shrinkResources`).

> **© 2026 BLACKBOX DEV · SXPNE. Все права защищены.**
> Исходный код закрыт, публикуется только APK и описание. Копирование/декомпиляция запрещены. © 2026 BLACKBOX DEV · SXPNE.
> Полный текст лицензии — в файле [`LICENSE`](LICENSE) (проприетарная лицензия, all rights reserved / proprietary; не MIT/Apache).

## Что нового в 1.7.0

- **20 иконок приложения на выбор**: базовая и 19 цветовых вариантов из папки `icons` (контрастные исходники 1280×1280). Все варианты — полноценные **adaptive-иконки** (`mipmap-anydpi-v26/ic_launcher_vNN.xml`): `background` — тёмный `#0A0A0A` (`@color/ic_launcher_background`), `foreground` — PNG 432×432 (`drawable-nodpi/ic_appicon_fg_vNN.png`), в котором полная плитка без белых полей (1056×1056) вписана в центр 288×288 (видимые 72 dp из 108 dp), поэтому лаунчер показывает её целиком, не увеличивая и не обрезая; `monochrome` — `drawable-nodpi/ic_appicon_mono.png` для тематических иконок Android 13+. Для Android 7–7.1 — legacy PNG 48–192 px со скруглённой плиткой; превью в меню выбора 192×192 — та же фотография в скруглённой плитке, совпадает с системной иконкой 1:1.
- **Переключение системной иконки через `activity-alias`**: в манифесте 20 алиасов `AppIcon00`…`AppIcon19`; `AppIconManager.apply()` включает выбранный и выключает остальные через `PackageManager.setComponentEnabledSetting` с `DONT_KILL_APP`, при запуске `reconcile()` сверяет состояние с сохранённым выбором (`AppSettings.appIconVariant`). `MainActivity` — `exported=true` без launcher-фильтра (fallback-точка входа). Если система/лаунчер не дали переключить компонент, выбор не сохраняется, остаётся текущая иконка и показывается подсказка.
- **Шестерёнка в «Поиске» открывает компактное меню выбора иконки**: шестерёнка в правом верхнем углу открывает диалог `IconPickerDialog` — тёмная карточка до 560 dp по центру, сетка **4 в ряд** (5 рядов), превью 52 dp в скруглённом квадрате, подпись под иконкой, активная подсвечена и с галочкой, прокрутка. Под заголовком — подсказка «Иконка обновится на главном экране в течение нескольких секунд»; после выбора также показывается Toast. Старое содержимое «О приложении» (описание площадки, переключатель уведомлений, примечание об источниках) удалено — под будущие планы.
- **Версия**: **1.7.0** (`versionCode 13`), релиз **v1.7.0**. Остальное как в 1.6.5 (восстановление вкладки и фильтров, «Обновлено в HH:mm», «Повторить», pull-to-refresh, сводка избранного, «Наверх», R8, CN=SXPNE, Room v5, 35 юнит-тестов).

## Что нового в 1.6.5

- **Запоминаются вкладка и фильтры между запусками**: приложение открывается на последней основной вкладке (Поиск / Новинки / Скидки / S vs E / Раздачи / Бюджет / Избранное), а для каждой площадки и режима («Новинки» и «Скидки») отдельно сохраняются вкладка «Топ», сортировка, жанр, платформа, язык, цена, скидка, «Бесплатные», Game Pass/PS Plus и строка поиска (`AppSettings`, `CatalogPersistence.kt`). Восстановление проверено после полного перезапуска приложения.
- **Время обновления и кэш**: под счётчиком каталога появилась строка «Обновлено в HH:mm», а при показе сохранённых данных — пометка «из кэша» (`updatedAt` в `CatalogUiState`).
- **Повтор и обновление на пустых экранах**: в ошибке и таймауте показывается кнопка «Повторить»; пустые состояния («Пока пусто», «Под фильтры ничего не подошло») получили кнопки «Обновить» / «Сбросить фильтры» и прокручиваемый контейнер `ScrollableEmpty`, поэтому pull-to-refresh работает и без списка.
- **Вёрстка карточек**: длинные бейджи Game Pass / PS Plus / Nintendo Switch Online / «Скоро в продаже» и строки цены получили ограничение по ширине с `ellipsis` (`FlowRow` + `TagBadge`, `PriceRow`), длинные названия по-прежнему в 2 строки; «экономия …» считается через общий `Money.savingsFromDiscount`.
- **Сводка в «Избранном»**: под заголовком активной площадки — «N игр · экономия X ₽/$» (сумма экономии от скидок в валюте площадки, записи в другой валюте не смешиваются).
- **Кнопка «Наверх»**: в каталоге при прокрутке ниже пятой карточки появляется круглая кнопка, плавно возвращающая список к началу.
- **Версия**: **1.6.5** (`versionCode 12`), релиз **v1.6.5**. Остальное как в 1.6.4 (ускоренные «Новинки» и «Скидки» на 5 площадках, R8, CN=SXPNE, Room v5, 35 юнит-тестов).

## Что нового в 1.6.4

- **«Новинки» и «Скидки» на всех 5 площадках грузятся быстрее**:
  - **Параллельные дозапросы**: у Xbox RU-доступность и цена региона US для карточек без RU-цены запрашиваются одновременно (`enrichOneRegional`: `coroutineScope` + `async`), лимит поднят с 5 до 8 (`Semaphore(8)`); у PlayStation недостающие обложки догружаются параллельно (`Semaphore(4)`, до 6 задач вместо последовательного цикла); у Epic лимит дозапроса цен поднят с 4 до 6 (`Semaphore(6)`).
  - **Сеть**: общий `OkHttpClient` получил `Dispatcher(maxRequests = 64, maxRequestsPerHost = 12)` и `callTimeout(60 с)` — запросы площадок больше не выстраиваются в очередь за медленным хостом.
  - **Мгновенное повторное открытие**: `CatalogViewModel` запоминает последнюю удачную страницу для каждого набора фильтров (`CachedPage`, до 12 снимков) и при возврате на тот же фильтр показывает её сразу, без скелетона, обновляя в фоне.
  - **Спиннер снимается через 15 с, а загрузка продолжается**: первая страница грузится в отдельной `workerScope` вне дерева корутин экрана; при таймауте 15 с спиннер сменяется понятным состоянием («Магазин долго не отвечает…» или кэш), а пришедший позже ответ применяется, если пользователь не начал новую загрузку (`loadGeneration`). «Обновить» и смена фильтров отменяют прошлый запрос и не смешивают результаты.
- **Версия**: **1.6.4** (`versionCode 11`), релиз **v1.6.4**. Остальное как в 1.6.3 (экран загрузки с планетой и спутниками-логотипами, Epic-логотип как оригинал, R8, CN=SXPNE, Room v5, 31 юнит-тест).

## Что нового в 1.6.3

- **Новый экран загрузки SXPNE**: спутники на орбите — векторные логотипы площадок на фирменных бейджах вместо букв `S/X/P/N/E`: Steam, Xbox, PlayStation, Nintendo и Epic Games (тёмный бейдж с белым логотипом); у каждого свечение, обводка и хвост из светящихся точек. Орбита — градиентный эллипс, внешняя пунктирная дуга и отдельная передняя дуга поверх планеты.
- **Планета перерисована**: многослойная атмосфера и неоновое свечение, океан с 5-ступенчатым градиентом, четыре дрейфующих континента с обводкой, облачные полосы и завитки, сетка параллелей и меридианов, тень-терминатор, блик, внутренняя кромка атмосферы и яркая неоновая кромка. Космос — 130 мерцающих звёзд (часть с ореолом и тёплым оттенком), три туманности, виньетка и мягкая пульсация свечения.
- **Epic Games — как оригинал**: `ic_platform_epic.xml` перегенерирован — белые `EPIC` (Impact) сверху и `GAMES` (Arial Black) снизу; в переключателе и листе «Площадка» Epic показывается на фирменном тёмном бейдже `#3A3A3A→#1F1F1F` с белым логотипом (раньше — щит Simple Icons).
- **Версия**: **1.6.3** (`versionCode 10`), релиз **v1.6.3**. Остальное как в 1.6.2 (логотипы площадок в цвете своей площадки, параллельные «Бюджет» и «Раздачи», R8, CN=SXPNE, Room v5, 31 юнит-тест).

## Что нового в 1.6.2

- **Логотипы площадок вместо букв в переключателе**: в бейдже выбора площадки (слева вверху) и в листе «Площадка» буквы `S / X / E / P / N` заменены на векторные логотипы Steam, Xbox, Epic Games, PlayStation и Nintendo Switch (`res/drawable/ic_platform_*.xml`, сетка 24×24, пути Simple Icons).
- **Логотипы всегда в цвете своей площадки — независимо от выбранной**: неактивные иконки окрашены в цвет своей площадки (Steam — синий `#2F7CF6`, Xbox — зелёный `#2BBF55`, Epic — белый `#FFFFFF`, PlayStation — электрик-голубой `#00A8FF`, Nintendo — красный `#E60012`), активная — на градиентной плашке своей площадки с контрастным `onAccent`. В листе «Площадка» логотип лежит на градиентном бейдже площадки. Градиент активной площадки и цвета страниц не менялись.
- **Версия**: **1.6.2** (`versionCode 9`), релиз **v1.6.2**. Остальное как в 1.6.1 (параллельные «Бюджет» и «Раздачи», R8, CN=SXPNE, Room v5, 31 юнит-тест).

## Что нового в 1.6.1

- **«Бюджет» грузится быстро**: в режиме «Все» пять площадок загружаются параллельно (раньше — строго по очереди, время складывалось), курс ЦБ запрашивается одновременно с ними, кэш (в т. ч. устаревший) показывается сразу, а площадки дописываются в список по мере ответа. На TECNO KG5n на 3-й секунде после открытия вкладки уже видны 89 игр (PlayStation + Epic) и курс `83,45 ₽` (ЦБ РФ) — раньше список ждал обхода всех магазинов.
- **Спиннер больше не висит из-за медленной площадки**: у загрузки общий дедлайн **12 с**; не успевшая площадка помечается в строке «Не всё загрузилось — …», спиннер снимается, список остаётся доступным, а загрузка площадки продолжается в фоне (вне дерева корутин экрана) и при ответе сама дописывает игры и убирает предупреждение. При сбое сети — кэш с пометкой. «Обновить» и переключение чипов отменяют прошлую загрузку и не смешивают результаты (`loadGeneration`).
- **Цены Xbox для карточек без RU-цены — параллельно**: в `XboxRepository.enrichRegional` дозапрос RU-доступности и цены региона US идёт до 5 запросов одновременно (`coroutineScope` + `async`, `Semaphore(5)`, порядок карточек сохраняется) — ускоряет и «Бюджет», и ленты Xbox.
- **«Раздачи» — то же ускорение**: Epic Games, Steam и GOG загружаются параллельно (раньше — по очереди), кэш теперь свой у каждого источника (TTL 10 минут) и показывается сразу, а источники дописываются в список по мере ответа (`DealsRepository.getSourceDeals`, `cachedSource`, `isSourceFresh`). На TECNO KG5n уже через 1,2 с после открытия вкладки видны 6 раздач (Epic Games + Steam); спиннер снимается не позже 12 с — не успевший GOG помечается «GOG: таймаут» и догружается в фоне (вне дерева корутин экрана), при ответе сам дописывает раздачи и убирает предупреждение. «Обновить», pull-to-refresh и повторная загрузка отменяют прошлую (`loadGeneration`).
- **Версия**: **1.6.1** (`versionCode 8`), релиз **v1.6.1**. R8 (`minifyEnabled` + `shrinkResources`, `isDebuggable = false`), подпись CN=SXPNE, `allowBackup=false`, `usesCleartextTraffic=false`, Room v5, 5 площадок, 31 юнит-тест — как в 1.6.

## Что нового в 1.6

- **UI-полировка**:
  - **Шапка каталогов «Новинки»/«Скидки»**: заголовок больше не обрезается («Нови…», «Новинки Ste…») — переключатель площадок и заголовок с подзаголовком выровнены в одну строку без лишних промежутков, а «Обновить» стал компактной круглой кнопкой (`ExtraRefreshPill`), освободив место под заголовок. Проверено на PlayStation: «Новинки» и подзаголовок «PlayStation» видны целиком.
  - **Экран игры**: бейджи «Недоступно в РФ» и скидка вынесены из строки с названием в отдельный переносимый ряд (`FlowRow`) под ним — длинные названия не сжимаются.
  - **Строка поиска**: заглушка в каталогах — «Поиск в «Новинках»/«Скидках»: название, AppID или ID»; в «Поиске» — короткая «Название игры или AppID».
- **Код-чистка (без изменения поведения)**:
  - `CatalogScreen.kt` разбит: `CatalogTab`, `CatalogUiState`, `CatalogViewModel` → `CatalogViewModel.kt` (экран 1348 → ~900 строк); фильтрация и поиск по списку — чистые функции `matchesCatalogQuery()` и `CatalogUiState.displayedGames()` в `CatalogFiltering.kt`.
  - `DetailsScreen.kt` разбит: `DetailsUiState`, `DetailsViewModel` → `DetailsViewModel.kt` (экран 1451 → 1337 строк).
  - Удалён мёртвый код: `RefreshPill`, `getNewReleases()`, `getSpecials()`, `SteamApi.featuredCategories()`, DTO `FeaturedCategoriesResponse` / `FeaturedCategoryItemDto` / `FeaturedCategoryContainerDto` и их маппер; подчищены неиспользуемые импорты.
- **Юнит-тесты (JVM, без Android)**: добавлены `testImplementation` (JUnit 4.13.2, `kotlinx-coroutines-test` 1.9.0, `kotlinx-serialization-json` 1.7.3) и 5 тестовых классов — **31 тест, 0 падений**: `CatalogFilteringTest` (10 — поиск по названию/AppID/ProductId, пустой запрос, фильтры скидки и цены, сортировки), `MoneyTest` (8), `GamePlatformTest` (5), `NormalizeTitleTest` (4), `CatalogModelsTest` (4). Запуск: `gradlew :app:testDebugUnitTest`.
- **Версия**: **1.6** (`versionCode 7`), релиз **v1.6.0**. R8/обфускация, подпись CN=SXPNE, `allowBackup=false`, `usesCleartextTraffic=false`, Room v5, `FilterSheetDialog`, `PlatformSwitcher`, `PlatformPalette`, `CatalogRequest`, `minSdk 24`, 5 площадок, 3 глобальные вкладки с их цветами и поиск по всем регионам из 1.5 — без изменений.

## Что нового в 1.5

- **Вкладка «Поиск» — по всем регионам (RU + US) и по всем играм, включая недоступные в РФ**:
  - **Steam** ищет сразу в RU (цены в ₽) и US (цены в $): игры, недоступные в Steam РФ, остаются в выдаче с бейджем **«Недоступно в РФ»**, ценой региона US (`$17.99`) и пересчётом **`≈ 1 501 ₽` по курсу ЦБ РФ**. Работает и поиск по AppID (например, `1091500`), и открытие карточки: в деталях — бейдж, цена `$17.99`, `≈ 1 501 ₽ · по курсу ЦБ РФ`, старая цена, а в «Где купить» — **«Недоступно в Steam РФ (ограничение издателя)»** и альтернативы FunPay / Playerok / GGSell.
  - **Xbox** ищет в RU + US (Microsoft Store): если в RU-магазине у игры нет покупного предложения (например, Hogwarts Legacy), карточка всё равно показывается — с ценой региона US и пометкой «Недоступно в РФ»; в лентах «Новинки»/«Скидки» такие карточки не выбрасываются.
  - **Epic Games Store**: игры, недоступные в РФ (заглушки 99 999 ₽+), больше не отбрасываются из лент и поиска — для них запрашивается цена региона US (`catalogOffer` с `country=US`), показываются бейдж «Недоступно в РФ», цена в долларах и пересчёт по ЦБ РФ; в деталях Epic также подставляется цена US.
  - **PlayStation** и **Nintendo** — регион US (все игры, цены в долларах) как и раньше.
  - Поиск поддерживает **название, AppID, ProductId (Xbox), productId PSN, offerId Epic (`namespace:offerId` или известный offerId), NSUID Nintendo**; кэш результатов поиска **TTL 5 минут** с fallback на последний удачный результат при сбое сети и принудительным обновлением по pull-to-refresh (`forceRefresh`). Debounce поиска — 500 мс.
- **Поиск в «Новинках» и «Скидках»**: в шапке вкладок появилась строка поиска (как в «Поиске») — фильтрует уже загруженный список по названию, AppID и ProductId/offerId с дебаунсом **400 мс**; пустой запрос возвращает весь список, в счётчике — «Найдено N из M игр», при отсутствии совпадений — пустое состояние **«Ничего не найдено»** с кнопкой **«Сбросить»**. Работает на всех площадках S/X/E/P/N, фильтры-чипы и сортировка не изменились; «Сбросить (N)» учитывает и поиск.
- **Карточка игры и детали**: у недоступных в РФ игр теперь одновременно видны красный бейдж «Недоступно в РФ», скидка, цена в валюте региона (например, `17,99 $`), зачёркнутая старая цена и строка `≈ … ₽` по курсу ЦБ; в «Где купить» у Steam-игры — полный текст ограничения и маркетплейсы.
- **Версия**: **1.5** (`versionCode 6`), релиз **v1.5.0**. R8 (`isMinifyEnabled` + `shrinkResources`, `isDebuggable = false`), обфускация, подпись keystore CN=SXPNE, `allowBackup=false`, `usesCleartextTraffic=false`, Room v5, `FilterSheetDialog`, `PlatformSwitcher`, `PlatformPalette`, `CatalogRequest`, `minSdk 24` и 3 глобальные вкладки («Раздачи», «Бюджет», «Steam vs Epic») с их фиксированными цветами — без изменений.

## Что нового в 1.4

- **«Раздачи», «Steam vs Epic», «Бюджет» — отдельные глобальные страницы без переключателя площадок S/X/E/P/N**: на этих трёх вкладках `PlatformSwitcher` скрыт, у каждой своя шапка («Раздачи», «Steam vs Epic», «Бюджет») и компактная круглая кнопка «Обновить». На основных вкладках **Поиск / Новинки / Скидки / Избранное** переключатель S/X/E/P/N остался как был.
- **Вкладка «Раздачи»** (глобальная): сразу все доступные источники — **Epic Games Store** (недельные раздачи с таймером «осталось …» и ценой «обычно $…»), **Steam** (бесплатные предложения: «забери бесплатно» / free-to-keep) и **GOG** (бесплатные игры каталога). Чипы-источники «Все / Epic Games / Steam / GOG», карточка с обложкой, бейджами «Бесплатно» / «Скоро» и магазина, таймером и кнопкой **«Забрать»** (ссылка на магазин), понятное пустое состояние. Кэш TTL 10 минут, при сбое сети — последний снимок с пометкой «сохранённые данные», ошибки источников показываются по-отдельности. Amazon Prime Gaming, PS Plus, Xbox Game Pass и Nintendo Switch Online не подключены — публичного API без авторизации нет (см. «Ограничения»).
- **Вкладка «Steam vs Epic»** (глобальная, доступна всегда — и при активной Xbox / PlayStation / Nintendo, без верхнего переключателя): сравнивает только **Steam** и **Epic Games Store**. «Steam: X ₽» / «Epic: Y ₽» и бейдж **«Дешевле в Epic» / «Дешевле в Steam» / «Одинаковая цена» / «Нет в Epic» / «Нет в Steam»** (для недоступных в РФ — «Недоступно в РФ»). По умолчанию сравниваются «Скидки» обоих магазинов, по запросу — параллельный поиск в Steam и Epic (совпадение по нормализованному названию). Кэш TTL 5 минут, fallback.
- **Вкладка «Бюджет»** (глобальная): поле **«Цена до, ₽»** и локальный фильтр платформ внутри вкладки — чипы **«Все / Steam / Xbox / PS / Epic / Nintendo»** (одиночный выбор, по умолчанию «Все»; это не верхний `PlatformSwitcher`). Показывает игры **со скидкой** в пределах суммы, сортировка **«Сначала дешёвые»**, карточки с обложкой, названием, ценой, скидкой и площадкой. Для площадок с ценами в $ сумма пересчитывается по курсу ЦБ РФ (кэш 6 часов, fallback — 83 ₽/$). Кэш страниц TTL 5 минут на площадку, при сбое — кэш с пометкой.
- **Свои цвета у трёх глобальных страниц — не зависят от выбранной площадки S/X/E/P/N**:
  - **«Steam vs Epic»** — плавный перелив между цветами Steam (`#1A9FFF` / `#66C0F4`) и Epic (белый `#FFFFFF` / тёмно-серый `#2A2A2A`): фон (Canvas с двумя встречно движущимися бликами), акценты, чипы, карточки и градиентная линия под шапкой; фаза перелива — `rememberCompareAccentPhase()` (цикл 16 с, ~14 обновлений/с), текст на акценте тёмный `#06111E` (контраст ≥ 5:1 на всех фазах);
  - **«Раздачи»** — фиолетовая страница (`#8A2BE2` / `#9B59B6`, фон, шапка, чипы, карточки), `onAccent` белый;
  - **«Бюджет»** — рыже-оранжевая страница (`#FF8C00` / `#FFA500`, фон, шапка, чипы, карточки), `onAccent` тёмный `#1F1200` (контраст ≈ 7:1).
  Палитры задаются через `CompositionLocalProvider(LocalPlatformPalette provides …)` на входе каждого экрана (`DealsPalette`, `BudgetPalette`, `comparePalette(phase)`) — `InkBackground`, `GlassSurface`, `ExtraChip`, `PlatformToggleChip` и карточки перекрашиваются автоматически. **Основные вкладки** (Поиск / Новинки / Скидки / Избранное) остаются в цвете текущей площадки (`PlatformPalette`).
- **Нижняя навигация**: 7 вкладок — Поиск, Новинки, Скидки, Steam vs Epic, Раздачи, Бюджет, Избранное; панель прокручивается по горизонтали и сама подъезжает к активной вкладке. Активная вкладка — всегда в цвете своей страницы: основные — `PlatformPalette` текущей площадки, «Steam vs Epic» — тот же перелив Steam ↔ Epic (синхронная фаза), «Раздачи» — фиолетовый, «Бюджет» — оранжевый.
- Платформы, кэш TTL 5 минут, `FilterSheetDialog`, `PlatformSwitcher` (на основных вкладках), `CatalogRequest`, `PlatformPalette`, Room v5 (favorites, price_history, search_history) и `minSdk 24` не менялись — Steam / Xbox / Epic / PlayStation / Nintendo работают как в 1.3.

## Что нового в 1.3

- **PlayStation Store**: поиск, каталог «Новинки / Скидки / Топ со скидкой», жанры PlayStation Store, платформа **PS5 / PS4**, плашка «В PS Plus» (Essential / Extra / Premium) и фильтр-чип **PS Plus**, издания, скриншоты, «Где купить → PlayStation Store». Цены — регион US в долларах, подписи `-X%`.
- **Обложки PlayStation**: `media` из GraphQL + запасной вариант из **`personalizedMeta.media`** (у части товаров `categoryGridRetrieve` обложки нет — она догружается через `getSearchResults` и кэшируется), а если картинки так и нет — аккуратная заглушка: тёмный квадрат в цветах площадки с крупной буквой **P**.
- **Nintendo eShop**: поиск, каталог «Новинки / Скидки / Топ со скидкой», жанры, платформа **Nintendo Switch / Nintendo Switch 2**, бесплатные (Free-to-Play), бейдж **Nintendo Switch Online** (если у игры есть данные `nsoFeatures`), скриншоты, «Где купить → Nintendo eShop», цены в долларах.
- **Единый бейдж скидки** для всех площадок: `-X%`, а если процент неизвестен — `-$X` по разнице цен. Парсер PlayStation больше не принимает сумму вида `-$9.99` за процент.
- **Бейджи не наезжают друг на друга**: строка бейджей в карточке теперь переносится (`FlowRow`): `-40%` + «В PS Plus Premium» / «Nintendo Switch Online» / «Скоро в продаже».
- **Новый экран загрузки SXPNE**: неоновая планета Земля в центре, по орбите вращаются пять спутников-букв **S / X / P / N / E** в цветах площадок, сверху крупный логотип **SXPNE** (S — синий, X — зелёный, P — голубой, N — красный, E — белый), подпись «Цены, скидки и маркетплейсы для Steam, Xbox, PlayStation, Nintendo и Epic.» и строка «© 2026 BLACKBOX DEV · SXPNE. Все права защищены.». Анимация — один бесконечный переход, перерисовывается только Canvas.
- **Совместимость и оптимизация**: `minSdk 24` (Android 7.0–17), проверки `Build.VERSION.SDK_INT` для каналов уведомлений (API 26+) и разрешения `POST_NOTIFICATIONS` (API 33+), release-сборка с R8 и `shrinkResources`, кэш страниц TTL 5 мин, префетч «Скидок» и «Новинок», маленькие обложки в списках (320×180) и большие в деталях, стабильные ключи `LazyColumn` (`appId`) и `derivedStateOf`/`remember` для фильтров.
- **Пять площадок в переключателе**: бейдж слева вверху — **S** (синий) ↔ **X** (зелёный) ↔ **E** (белый) ↔ **P** (яркий электрик-голубой) ↔ **N** (фирменный красный `#E60012`). Выбор сохраняется; меняется весь экран: акцент, шапка, каталог, поиск, избранное, виджет и уведомления.

## Площадки

| Площадка | Буква | Цвет | Цены | Источник |
|---|---|---|---|---|
| Steam | S | синий `#2F7CF6` | ₽ | `store.steampowered.com` API + HTML `search/results` |
| Xbox (Microsoft Store) | X | зелёный `#2BBF55` | USD (регион RU) | HTML-ленты `/ru-ru/store/.../games/xbox\|pc`, `storeedgefd` поиск, `displaycatalog` детали |
| Epic Games Store | E | белый на `#2A2A2A` | ₽ | GraphQL `store.epicgames.com/graphql` |
| PlayStation Store | P | голубой `#00A8FF` | USD (регион US) | GraphQL `web.np.playstation.com` (persisted queries), SSR-страница товара, `api` CTA |
| Nintendo eShop | N | красный `#E60012` | USD (регион US) | Algolia-индекс магазина `store_all_products_en_us` + `api.ec.nintendo.com/v1/price` |

Избранное, целевые цены, уведомления, история поиска и виджет — **раздельные для каждой площадки**. Виджет показывает избранное площадки, выбранной последней (стили `widget_bg` / `widget_bg_xbox` / `widget_bg_epic` / `widget_bg_playstation` / `widget_bg_nintendo`).

## Что умеет

- **Поиск** игр по всем регионам (RU + US, для PS/Nintendo — US) по названию и идентификаторам (AppID, ProductId, productId PSN, offerId Epic, NSUID Nintendo), задержка 500 мс, история запросов чипсами, фильтры «Все / Скидки / Бесплатно», сортировка, pull-to-refresh, скелетоны; недоступные в РФ игры показываются с бейджем «Недоступно в РФ», ценой региона (в $) и пересчётом по ЦБ РФ; кэш результатов поиска TTL 5 минут + fallback.
- **Новинки** и **Скидки** — постранично по 50 с бесконечной прокруткой, счётчик «Показано N из M игр», «Сбросить (N)» при активных фильтрах; строка поиска в шапке (название/AppID/ProductId, дебаунс 400 мс, счётчик «Найдено N из M», пустое состояние с «Сбросить»).
- **Раздачи** (глобальная страница без S/X/E/P/N) — бесплатные игры Epic Games (недельные раздачи), Steam и GOG сразу: чипы-источники, таймер «осталось X д X ч» (обновляется раз в минуту), кнопка «Забрать», пустое состояние с понятным текстом, кэш 10 минут на источник, параллельная загрузка источников с прогрессивным списком и дедлайном 12 с (зависший источник догружается фоном).
- **Steam vs Epic** (глобальная страница без S/X/E/P/N, только Steam и Epic) — сравнение цен Steam и Epic, бейджи «Дешевле в Epic» / «Дешевле в Steam» / «Нет в Epic» / «Нет в Steam», поиск по названию в обоих магазинах, кэш 5 минут.
- **Бюджет** (глобальная страница без S/X/E/P/N) — «Цена до, ₽» + локальный фильтр «Все / Steam / Xbox / PS / Epic / Nintendo»: скидки до суммы, сортировка «Сначала дешёвые», пересчёт $ по курсу ЦБ (fallback 83 ₽/$), кэш 5 минут на площадку, параллельная загрузка площадок с прогрессивным списком и дедлайном 12 с (зависшая площадка догружается фоном).
- **Единый лист фильтров** (`FilterSheetDialog`): тёмная карточка 24 dp, бордер, тень, ширина ~88 %, высота ≤ 560 dp, скролл, пункт сброса вверху, активный пункт подсвечен цветом площадки с галочкой. Используется для жанров, платформы, языка (Steam), скидки, цены, сортировки, выбора площадки и действий в избранном.
- **Единая карточка игры**: обложка 16:9 (128×72) с заглушкой-буквой площадки и бейджем магазина, название в 2 строки, бейджи скидки / NEW / «Скоро в продаже» / «В PS Plus» / «Nintendo Switch Online» (с переносом), зачёркнутая старая цена, строка «экономия …», сердечко.
- **Шапка каталогов**: переключатель площадки, заголовок в одну строку, короткий подзаголовок, «Обновить» справа; строка поиска по текущему списку; чипы фильтров в одну линию с горизонтальным скроллом + иконка сортировки; «Сбросить (N)».
- **Экран игры**: обложка 16:9 (с заглушкой-буквой), крупная цена со свечением, скидка и плашка экономии, «Где купить» (Steam — FunPay / Playerok / GGSell; Xbox — Microsoft Store; Epic — Epic Games Store; PlayStation — PlayStation Store; Nintendo — Nintendo eShop), «О игре», скриншоты с полноэкранным просмотром, метаданные (дата, жанры, разработчик, Metacritic, возрастной рейтинг, русский язык), «История цен» с мини-графиком, целевая цена, «Поделиться», «Обновить цену». Для Xbox — платформы Xbox/PC и издания; для PlayStation — PS5/PS4, издания и PS Plus; для Nintendo — Nintendo Switch / Switch 2 и Nintendo Switch Online.
- **Избранное** (Room v5): сортировка, ручная проверка цен, импорт вишлиста Steam, изменение цены с момента добавления, целевая цена, цена маркетплейса для игр Steam «Недоступно в РФ».
- **Уведомления**: снижение цены и достижение целевой цены; фоновая проверка WorkManager ~каждые 6 часов; ручной запуск в избранном; выключаются в «О приложении».
- **Виджет** на домашний экран: до 5 игр избранного активной площадки с ценами и скидками.
- **Пометка «Недоступно в РФ»**: карточка игры остаётся в списках и поиске, показывается цена в валюте региона (US, `$`) и пересчёт `≈ … ₽` по курсу ЦБ РФ; у Steam в «Где купить» — «Недоступно в Steam РФ (ограничение издателя)» и цены маркетплейсов FunPay / Playerok / GGSell; у Xbox/Epic/PlayStation/Nintendo — без сторонних маркетплейсов.
- **Экран загрузки SXPNE**: неоновая планета (атмосфера, континенты, облака, сетка, терминатор) с орбитой, передней дугой и пятью спутниками-логотипами площадок (Steam, Xbox, PlayStation, Nintendo, Epic Games), мерцающие звёзды и туманности, логотип SXPNE, подпись и копирайт.

## Архитектура площадок

```
GamePlatform (STEAM | XBOX | EPIC | PLAYSTATION | NINTENDO)
  ├── id, shortLetter (S/X/E/P/N), title, appTitle, storeHint, defaultCurrency
  ├── диапазоны appId: Steam < 500 000 000, PlayStation 500 000 000+,
  │                    Xbox 1 000 000 000+, Epic 1 900 000 100+, Nintendo — отрицательные (−2 000 000 000 …)
  └── fromAppId(appId) — определяет площадку игры

SteamRepository (фасад)
  ├── searchGames(term, platform)          → Steam / XboxRepository / EpicRepository / PlayStationRepository / NintendoRepository
  ├── getCatalogPage(request, start, platform, forceRefresh)
  │     ├── Steam       → SteamApi.searchPage + Jsoup (HTML results_html) + кэш страниц + офлайн-кэш
  │     ├── Xbox        → XboxRepository (HTML window.__List__) + клиентская сортировка
  │     ├── Epic        → EpicRepository (GraphQL searchStore) + сортировка по цене/скидке
  │     ├── PlayStation → PlayStationRepository (GraphQL categoryGridRetrieve, sales30/productReleaseDate)
  │     └── Nintendo    → NintendoRepository (Algolia) + сортировка по цене/скидке
  └── getGameDetails(appId)                → Steam appdetails / Xbox displaycatalog / Epic catalogOffer /
                                             PlayStation SSR + CTA / Nintendo Algolia-хит + price API

CatalogRequest (единый для всех)
  mode (NEW_RELEASES | SPECIALS), topSellers, onlyFree, sortBy,
  genreTag (Steam), os, language (Steam), xboxGenre, xboxDevice (Xbox), epicGenre (Epic),
  psGenre, psPlatform (PlayStation), nintendoGenre, nintendoPlatform (Nintendo)
```

- **Кэш страниц** у каждого репозитория в памяти: ключ «запрос + страница», TTL 5 минут (`forceRefresh = true` при «Обновить» и pull-to-refresh). При ошибке сети отдаётся последняя сохранённая страница; у Steam первая нефильтрованная страница дублируется в офлайн-кэш `CatalogCache` (SharedPreferences).
- **Префетч**: при открытии поиска «Скидки» и «Новинки» активной площадки начинают грузиться заранее (`MainViewModel.prefetchCatalogs`); следующая страница догружается за 1 экран до конца списка.
- **Модель `Game`** едина: цена, старая цена, скидка, `platform`, `productId`, `supportedPlatforms`, `editions`, `platforms` (ОС/консоли), `reviewPercent`/`reviewLabel`, `subscriptionIncluded` (Game Pass / PS Plus), `subscriptionNote` (тариф PS Plus), `nsoFeatures` (Nintendo Switch Online), `comingSoon`, `regionRestricted`, `storeUrl`, `screenshots`, `ageRating` и т.д.
- **Задел на будущее**: новые площадки подключаются значением в `GamePlatform`, репозиторием по контракту выше и ветками в UI (фильтры, подписи, «Где купить», виджет, уведомления).

## Вкладки 1.4: Раздачи, Бюджет, Steam vs Epic

```
DealsRepository (TTL 10 мин, кэш + fallback на последний снимок)
  ├── Epic  → freeGamesPromotions: активные/будущие раздачи, endDate → таймер, originalPrice → «обычно $…»
  ├── Steam → SteamRepository.getSteamFreePromos() (search/results: specials=1 & maxprice=free)
  └── GOG   → catalog.gog.com/v1/catalog (price=between:0,0, демо и саундтреки отфильтрованы)
DealsViewModel → DealsScreen («Раздачи»: глобальная страница без PlatformSwitcher — сразу все источники,
                                фильтр-чипы Все/Epic/Steam/GOG, таймер раз в минуту, «Забрать»)

RateRepository (курс ЦБ РФ cbr-xml-daily.ru, TTL 6 ч, fallback 83 ₽/$)
BudgetViewModel → BudgetScreen («Бюджет»: глобальная страница без PlatformSwitcher — «Цена до, ₽» и
                                 локальный одиночный фильтр «Все / Steam / Xbox / PS / Epic / Nintendo»;
                                 скидки ≤ суммы, «Сначала дешёвые», кэш 5 мин на площадку, fallback)
  └── getCatalogPage(CatalogRequest(mode = SPECIALS), start = 0, count = 50, platform) по выбранной площадке
      (для «Все» — по всем пяти; уже загруженные площадки берутся из кэша)

CompareViewModel → CompareScreen («Steam vs Epic»: глобальная страница без PlatformSwitcher, только Steam и Epic)
  ├── по умолчанию: «Скидки» Steam (50) + «Скидки» Epic (40), матчинг по нормализованному названию
  ├── поиск: searchGames(query) параллельно в Steam и Epic
  ├── вердикт: EPIC_CHEAPER / STEAM_CHEAPER / SAME / NOT_IN_EPIC / NOT_IN_STEAM / EPIC_REGION
  └── кэш 5 мин на запрос и для списка скидок, fallback на последний снимок

Свои палитры глобальных страниц (PlatformPalette.kt; CompositionLocalProvider(LocalPlatformPalette provides …)):
  ├── DealsPalette   → фиолетовый #8A2BE2 / #9B59B6, onAccent белый
  ├── BudgetPalette  → оранжевый #FF8C00 / #FFA500 / #FFB74D, onAccent #1F1200
  └── comparePalette(phase) → косинусный перелив Steam (#1A9FFF / #66C0F4) ↔ Epic (#FFFFFF / #2A2A2A),
        onAccent #06111E; rememberCompareAccentPhase() — фаза 0→1 за 16 с (шаг 70 мс)
  └── фон «Steam vs Epic» — Box + Canvas с двумя радиальными бликами (Steam сверху, Epic снизу),
        фаза читается в фазе отрисовки (rememberInfiniteTransition 14 с) — без рекомпозиции списка

AppNavigation
  ├── нижняя панель (7 вкладок, всегда): Поиск · Новинки · Скидки · Steam vs Epic · Раздачи · Бюджет · Избранное
  ├── горизонтальный скролл + автопрокрутка к активной вкладке
  ├── PlatformSwitcher (S/X/E/P/N) — только на основных вкладках: Поиск, Новинки, Скидки, Избранное
  ├── на глобальных страницах «Раздачи», «Steam vs Epic», «Бюджет» переключателя площадок нет — своя шапка
  └── активная вкладка — в цвете своей страницы: основные — LocalPlatformPalette (площадка),
        S vs E — comparePalette(фаза), Раздачи — DealsPalette, Бюджет — BudgetPalette
```

### Источники

**Steam**
- `GET /api/storesearch/?term=...&cc=ru&l=russian` — поиск; `GET /api/appdetails?appids=...&filters=...` — детали (запасной `cc=us` для регионально закрытых игр).
- `GET /search/results/?start=&count=&sort_by=&specials=&filter=&tags=&os=&supportedlang=&cc=ru&l=russian&infinite=1` — каталог: `sort_by=Released_DESC|Discount_DESC|Price_ASC|Price_DESC`, `specials=1`, `filter=topsellers`, `tags=<id>`, `os=win|mac|linux`, `supportedlang=russian|english|...`; ответ — HTML в `results_html`, разбор Jsoup (цена, скидка, платформы из `platform_img`, отзывы из `data-tooltip-html`).
- `api.steampowered.com/IWishlistService/GetWishlist/v1` и `steamcommunity.com/id/{vanity}/?xml=1` — импорт вишлиста.

**Xbox / Microsoft Store**
- HTML-ленты `https://www.microsoft.com/ru-ru/store/{new|deals|top-paid|top-free}/games/{xbox|pc}?Category=...&skipitems=...` — JSON `window.__List__` (50 карточек, `totalProducts`). Хоррор — через поисковый API.
- `https://storeedgefd.dsx.mp.microsoft.com/v9.0/search?...&deviceFamily=Windows.Xbox&mediaType=games` — поиск.
- `https://displaycatalog.mp.microsoft.com/v7.0/products?bigIds=...&market=RU&languages=ru-RU` — детали, версии, издания, скриншоты.
- Для лент отключаются `Accept-Encoding` и `Accept-Language` (см. `noCompressionForStoreInterceptor` в `AppContainer.kt`): с ними ответ ~10 с, без них ~1 с.

**Epic Games Store**
- `POST https://store.epicgames.com/graphql` — `Catalog.searchStore` (каталог/поиск: `country`, `locale`, `count` ≤ 40, `start`, `sortBy`, `sortDir`, `category=games/edition/base`, `onSale`, `comingSoon`, `freeGame`, `tag`, `keywords`) и `Catalog.catalogOffer(namespace, id, locale)` (детали + `price(country:)`).
- Жанры — id тегов из `tags { groupName = genre }`: Хоррор 1218, Симуляторы 1393, Экшен 1216, Приключения 1117, RPG 1367, Шутеры 1210, Стратегии 1115, Гонки 1212, Спорт 1283, Файтинги 1344, Платформеры 1151, Инди 1263, Головоломки 1298.
- Картинки CDN уменьшаются через `?w=...&h=...&resize=1&auto=webp` (spt-assets — `?resize=1&w=...&h=...`).

**PlayStation Store**
- GraphQL веб-магазина: `POST https://web.np.playstation.com/api/graphql/v1/op` с persisted query (`extensions.persistedQuery.sha256Hash`), заголовки `x-apollo-operation-name`, `apollo-require-preflight: true`, `apollographql-client-name: @sie-ppr-web-store/app`, `apollographql-client-version: 0.115.0`, `X-PSN-Store-Locale-Override: en-us`; регион `US`.
  - `getSearchResults` — persisted-query хэш `PS_HASH_SEARCH` (из `local.properties` → `BuildConfig`, в исходниках/репозитории не хранится; поиск; в ответе есть `personalizedMeta.media` — запасные обложки);
  - `categoryGridRetrieve` — `PS_HASH_GRID` (каталог; `filterBy`: `productGenres:<KEY>`, `targetPlatforms:PS5|PS4`, `webBasePrice:0-0`; сортировка `sales30` / `productReleaseDate`);
  - `productRetrieveForCtasWithPrice` — `PS_HASH_CTA` (точная цена, скидка `savingTag`/`displayDiscountText` только в формате с `%`, тариф PS Plus).
  - Категории: PS5 — `4cbf39e2-5749-4970-ba81-93a489e4570c`, PS4 — `44d8bb20-653e-431e-8ad0-c0a365f68d2f`, все скидки — `3f772501-f6f8-49b7-abac-874a88ca4897`.
- Детали: SSR-страница `https://store.playstation.com/en-us/product/{id}` — описание, жанры, дата, языки, скриншоты, издания (`mfeUpsell#productEdition`), PS Plus-бейдж.
- Обложки: роли `media` (`SIXTEEN_BY_NINE_BANNER`, `EDITION_KEY_ART`, `GAMEHUB_COVER_ART`, …), затем `personalizedMeta.media`, затем догрузка через поиск (`enrichCovers`), в UI — заглушка-буква **P**. Скриншоты — роли `SCREENSHOT`.
- Цены — в долларах (регион US). Если `displayDiscountText` пришёл суммой (`-$9.99`), процент считается из `basePriceValue`/`discountedValue` — в бейдже всегда `-X%`.

**Nintendo eShop**
- Algolia магазина: `POST https://{ALGOLIA_APP_ID}-dsn.algolia.net/1/indexes/*/queries`, заголовки `X-Algolia-Application-Id` и `X-Algolia-API-Key` — публичный search-only ключ фронтенда nintendo.com берётся из `local.properties` (`sxpne.algoliaAppId` / `sxpne.algoliaApiKey`) → `BuildConfig`, в исходниках и репозитории не хранится; индекс `store_all_products_en_us`.
- Фильтры (`facetFilters`): `productType:Games`, `priceRangeFilter:On sale` (скидки), `availability:New releases` (новинки), `platform:Nintendo Switch` / `platform:Nintendo Switch 2`, `gameGenres.code:<CODE>`; бесплатные — `numericFilters=price.finalPrice=0`.
- Коды жанров: `ACTION`, `ADVENTURE`, `ROLE_PLAYING`, `SHOOTING`, `SIMULATION`, `STRATEGY`, `RACING`, `SPORTS`, `PUZZLE`, `FIGHTING`, `PARTY`, `MUSIC`, `TABLETOP`, `EDUCATION`, `TRAINING`.
- Свежая цена/скидка: `GET https://api.ec.nintendo.com/v1/price?country=US&lang=en&ids=<NSUID>` (`sales_status`, `regular_price`, `discount_price`).
- Обложки и скриншоты: Cloudinary `https://assets.nintendo.com/image/upload/w_320,h_180,c_fill,q_auto,f_auto/<productImage>` (списки), `w_1280,h_720` (детали), `productGallery` (только `resourceType = image`).
- Данные о консолях — `corePlatforms` (`Nintendo Switch`, `Nintendo Switch 2`), о Nintendo Switch Online — `nsoFeatures` (например, `Save Data Cloud`).

**Раздачи, бюджет и сравнение (вкладки 1.4)**
- **Epic Games, недельные раздачи**: `GET https://store-site-backend-static-ipv4.ak.epicgames.com/freeGamesPromotions?locale=en-US&country=US&allowCountries=US` — `data.Catalog.searchStore.elements[]`: `title`, `id`, `keyImages` (`OfferImageWide`), `price.totalPrice` (`originalPrice`, `discountPrice`), `promotions.promotionalOffers` (`startDate`/`endDate` — текущая раздача) и `promotions.upcomingPromotionalOffers` (будущие). Ссылка: `https://store.epicgames.com/en-US/p/<productSlug>` (для «загадок» — `urlSlug` или `/free-games`).
- **Steam, бесплатные предложения**: `GET /search/results/?query&start=0&count=50&specials=1&maxprice=free&cc=ru&l=russian&infinite=1` — HTML в `results_html`, разбор существующим `parseSearchHtml`.
- **GOG, бесплатные игры**: `GET https://catalog.gog.com/v1/catalog?limit=24&order=desc:trending&productType=in:game&price=between:0,0&countryCode=US&locale=en-US&currencyCode=USD` — `products[]`: `title`, `slug`, `storeLink`, `coverHorizontal`, `price.baseMoney/finalMoney`. Демо и саундтреки отфильтрованы.
- **Amazon Prime Gaming, PS Plus, Xbox Game Pass** — не подключены: публичного API без авторизации нет (см. «Ограничения»).
- **Курс USD/RUB**: `GET https://www.cbr-xml-daily.ru/daily_json.js` (`Valute.USD.Value`), кэш 6 часов, при недоступности — фиксированный `83.0 ₽/$`.
- **Steam vs Epic**: данные берутся из существующих `SteamRepository.getCatalogPage` («Скидки» Steam и Epic) и `searchGames(term, STEAM|EPIC)`; сопоставление — по нормализованному названию (нижний регистр, без `™ ® ©` и знаков препинания, пробелы схлопнуты).

## Тема и площадки

- Тёмный фон `#050607`, стеклянные поверхности, зелёные пилюли скидок; акцент берётся из `LocalPlatformPalette`.
- **Steam** — синий `#2F7CF6`; **Xbox** — зелёный `#2BBF55`; **Epic** — белый `#FFFFFF` на тёмно-сером `#2A2A2A/#1F1F1F`; **PlayStation** — яркий электрик-голубой `#00A8FF` (не путать с синим Steam), текст на акценте тёмный; **Nintendo** — фирменный красный `#E60012`, текст на акценте белый.
- Dynamic Color отключён; `minSdk 24`, `targetSdk 35`.

## Структура

```
app/src/main/java/com/kofe/steampricetracker/
├── data/
│   ├── api/          # DTO и Retrofit-клиент Steam (search/results с maxprice, appdetails, поиск, вишлист)
│   ├── local/        # Room v5: избранное, история цен, история поиска (по площадкам); CatalogCache
│   ├── marketplace/  # FunPaySource, PlayerokSource, GgselSource, MarketplaceService
│   └── repository/   # SteamRepository (фасад), XboxRepository, EpicRepository, PlayStationRepository, NintendoRepository,
│                     # DealsRepository (Раздачи, TTL 10 мин), RateRepository (курс ЦБ)
├── domain/           # PriceMonitor; модели Game, GamePlatform, CatalogModels (жанры/фильтры), Money
├── notifications/    # NotificationHelper
├── widget/           # PriceWidgetProvider (стили Steam/Xbox/Epic/PlayStation/Nintendo)
├── work/             # PriceCheckWorker
├── ui/
│   ├── components/   # FilterSheetDialog, GameCard, Glass, PlatformSwitcher, Skeleton, ExtraChip/PlatformToggleChip/ExtraRefreshPill
│   ├── screens/      # Splash (SXPNE: планета + орбита), Search, Catalog, Favorites, Details,
│   │                 # DealsScreen (+DealsViewModel), BudgetScreen (+BudgetViewModel), CompareScreen (+CompareViewModel)
│   ├── navigation/   # NavHost и плавающая нижняя панель (7 вкладок в скролле; «Раздачи», «Steam vs Epic», «Бюджет» — глобальные без PlatformSwitcher)
│   └── theme/        # Палитры площадок (Steam/Xbox/Epic/PlayStation/Nintendo)
├── AppContainer.kt   # DI вручную, миграции Room, интерцептор магазина
├── MainViewModel.kt  # дочерние VM для каждой площадки, прогрев каталогов
└── MainActivity.kt
```

## База данных (Room, версия 5)

- `favorites` — избранное: цены, скидка, регион, `targetPriceCents`, `addedPriceCents`, снимок маркетплейса, `lastNotifiedPriceCents`, `platform` (STEAM/XBOX/EPIC/PLAYSTATION/NINTENDO), `productId` (ProductId Microsoft Store, `namespace:offerId` Epic, productId PlayStation, NSUID Nintendo).
- `price_history` — снимки цен.
- `search_history` — недавние запросы с `platform`.
- Миграции: `1→2`, `2→3`, `3→4`, `4→5` (площадка и productId в избранном, пересоздание истории поиска с platform).

## Сборка и запуск

### Android Studio (рекомендуется)
1. Откройте папку `C:\KOFE` в Android Studio (File → Open).
2. Дождитесь Gradle Sync.
3. Подключите телефон по USB с USB-отладкой или создайте эмулятор.
4. Нажмите **Run ▶**.

### Через консоль (JDK 21)

```powershell
$env:JAVA_HOME='C:\KOFE\tools\jdk21\jdk-21.0.13.1+2'
$env:ANDROID_HOME="$env:LOCALAPPDATA\Android\Sdk"
cd C:\KOFE
.\gradlew.bat :app:assembleDebug --no-daemon --console=plain      # debug
.\gradlew.bat :app:assembleRelease --no-daemon --console=plain    # подписанный release (R8 + shrinkResources)
```

- Debug APK: `app\build\outputs\apk\debug\app-debug.apk`.
- Release APK: `app\build\outputs\apk\release\app-release.apk`; готовый файл для Releases лежит в `release\SXPNE.apk` (вне публичного репозитория) — версия 1.7.0, `versionCode 13`.
- Юнит-тесты: `.\gradlew.bat :app:testDebugUnitTest --no-daemon --console=plain` (31 тест, отчёт — `app\build\reports\tests\testDebugUnitTest\index.html`).
- Release подписывается keystore `sxpne-release.jks` (alias `sxpne`, подпись CN=SXPNE, не debug). Keystore, пароли и публичные ключи магазинов лежат в `local.properties` (файл в `.gitignore`, в Git и публичный репозиторий не попадают): `sxpne.storeFile`, `sxpne.storePassword`, `sxpne.keyAlias`, `sxpne.keyPassword`, `sxpne.algoliaAppId`, `sxpne.algoliaApiKey`, `sxpne.psHashSearch`, `sxpne.psHashGrid`, `sxpne.psHashCta`. В `build.gradle.kts` и коде секретов нет — только чтение этих свойств (`BuildConfig.ALGOLIA_*`, `BuildConfig.PS_HASH_*`).

## Защита релиза

- **R8/ProGuard (release)**: `isMinifyEnabled = true`, `isShrinkResources = true`, `isDebuggable = false`; правила — `app/proguard-rules.pro` (сохраняются только Room, WorkManager, Retrofit/OkHttp/GraphQL, `kotlinx.serialization`, компоненты из манифеста и виджет; остальное обфусцируется, отладочная информация об исходниках и номерах строк вырезана: `-renamesourcefileattribute SourceFile`, без `LineNumberTable`/`SourceFile` в `-keepattributes`). По `mapping.txt`: из 108 классов `com.kofe.steampricetracker.*` 81 обфусцирован (`SteamRepository → n2.G0`, `NintendoRepository → n2.F`, `CompareScreenKt → t2.*` и т. д.), с исходными именами оставлены только `MainActivity`, `SteamTrackerApp`, `PriceWidgetProvider`, `PriceCheckWorker`, Retrofit-интерфейс `SteamApi` и DTO сериализации.
- **AndroidManifest (release)**: `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, `debuggable=false` (подтверждено `aapt2 dump xmltree` и merged-манифестом; `application-debuggable` в badging отсутствует). Весь трафик — только HTTPS; сетевой лог OkHttp включается только в debug (`isDebuggable`/`BuildConfig.DEBUG`) и в release-сборке интерсептор не создаётся.
- **Секреты и ключи**: в коде, ресурсах и `build.gradle.kts` нет паролей, токенов и приватных URL. Пароли keystore и публичные клиентские идентификаторы магазинов (Algolia Nintendo, persisted-query хэши PlayStation) вынесены в `local.properties` (в `.gitignore`) → читаются в `BuildConfig` (`ALGOLIA_*`, `PS_HASH_*`) для сборки; подпись release — keystore `sxpne-release.jks` (CN=SXPNE), не debug.
- **Аудит APK** (`release/SXPNE.apk`, 2,15 МБ, 148 записей): нет `local.properties`, `.hprof`, `build*.log`, исходников `.kt/.java`, `mapping.txt`, путей `C:\KOFE`, `Users\IA`, пароля keystore и имён файлов проекта; `META-INF/README.md` — документация библиотеки jsoup, не исходники приложения. `classes.dex` обфусцирован R8.
- **Публикация**: в публичный репозиторий идут только `README.md`, `LICENSE`, `.gitignore`, `screenshots/` (без исходников, `app/src`, `build.gradle*`, `gradle/`, keystore и логов). APK — только через **GitHub Releases (тег `v1.4.0`, ассет `SXPNE.apk`)**, не в корень репозитория. `.gitignore` исключает `local.properties`, `*.hprof`, `build*.log`, `.gradle/`, `.kotlin/`, `build/`, `*.jks`, `*.keystore`, `keystore.properties`, `/release/`, `*.apk`.
- **Бренд и копирайт**: © 2026 BLACKBOX DEV · SXPNE. Все права защищены. — на сплэше (строка внизу под подписью), в README и в `LICENSE` (проприетарная лицензия «All rights reserved / Proprietary — BLACKBOX DEV / SXPNE», не MIT/Apache). Все скриншоты в `screenshots/` подписаны водяными знаками «SXPNE · BLACKBOX DEV · @mister/dev» (диагональный в центре) и «SXPNE · BLACKBOX DEV» (внизу слева).

## Репозиторий и релиз

- В публичном репозитории лежат только: `README.md`, `LICENSE`, `.gitignore` и `screenshots/` (30 PNG: 28 с водяными знаками + 2 новых 1.7.0 без водяных знаков). Исходники (`app/src`, `app/build.gradle.kts`, `gradle/`, `proguard-rules.pro`) не публикуются. «Исходный код закрыт, публикуется только APK и описание. Копирование/декомпиляция запрещены. © 2026 BLACKBOX DEV · SXPNE».
- APK не хранится в корне репозитория и не коммитится (`*.apk`, `/release/` в `.gitignore`); он публикуется только как ассет **GitHub Releases**: тег **`v1.7.0`**, файл **`SXPNE.apk`** (локальная копия — `C:\KOFE\release\SXPNE.apk`, 6312456 байт, versionCode 13, versionName 1.7.0, CN=SXPNE, SHA-256 `9435EEA55674251B8AA6725771430E5128FA3EF6C52C55826EC39BE6DF9B6D8D`).

## Проверка

Проверено на **TECNO KG5n** (Android 11, 720×1600), release-сборка **1.7.0 (versionCode 13)** и debug во время разработки:

- **1.7.0 · Тесты**: `:app:testDebugUnitTest` — 35 тестов, 0 падений, 0 ошибок (`build60.log`; первый прогон `build50.log` не собрался из-за неисчерпывающего `when` по экранам — исправлено).
- **1.7.0 · Release**: `:app:assembleRelease` — `BUILD SUCCESSFUL` (`build60.log`); подписанный APK 6312456 байт (6.02 МБ, `minifyEnabled` + `shrinkResources`, `isDebuggable = false`, versionName 1.7.0, versionCode 13, minSdk 24, CN=SXPNE) установлен поверх 1.6.5 на TECNO KG5n.
- **1.7.0 · Adaptive-иконки и меню выбора (TECNO KG5n, build60)**: шестерёнка в правом верхнем углу «Поиска» открывает диалог `IconPickerDialog` — тёмная карточка по центру, сетка 4 в ряд (5 рядов), превью 52 dp, подписи читаются, активная иконка подсвечена и с галочкой, подсказка «Иконка обновится на главном экране в течение нескольких секунд». Все 20 вариантов — adaptive-icon: `background` `#0A0A0A`, `foreground` PNG 432×432 с полной плиткой, вписанной в центральные 72 dp из 108 dp (288×288 px), `monochrome` (`ic_appicon_mono.png`) для Android 13+. На главном экране TECNO KG5n SXPNE отображается с иконкой «Мятная» (`.AppIcon12») ровно в том же масштабе и размере, что и превью в меню (не увеличена и не обрезана); ошибок `com.kofe` в crash-буфере нет. Скриншоты: `screenshots/icon-picker-1.7.0.png`, `screenshots/home-icon-1.7.0.png`.
- **1.6.5 · Тесты**: `:app:testDebugUnitTest` — 35 тестов, 0 падений, 0 ошибок (`build49.log`): добавлены `CatalogPersistenceTest` (3 — восстановление всех фильтров, откат неизвестных значений, обрезка запроса) и тест `Money.savingsFromDiscount`.
- **1.6.5 · Release**: `:app:assembleRelease` — `BUILD SUCCESSFUL`; подписанный APK 2313364 байт (2.21 МБ, `minifyEnabled` + `shrinkResources`, `isDebuggable = false`, versionName 1.6.5, versionCode 12, minSdk 24, CN=SXPNE) установлен поверх 1.6.4 на TECNO KG5n; запускается, ошибок `com.kofe` в crash-буфере нет.
- **1.6.5 · Восстановление вкладки и фильтров (TECNO KG5n)**: после `force-stop` и нового запуска приложение открыло «Скидки» → «Топ со скидкой» с сохранёнными жанром «RPG» и поиском `elden`; в шапке — «Найдено 2 из 501 игр» и «Обновлено в 11:02». Ранее при загрузке из кэша Steam показано «Обновлено в 21:27 · из кэша»; при `HTTP 429 Too Many Requests` — экран «Что-то пошло не так» с кнопкой «Повторить». Карточки Steam (ELDEN RING −35%, «экономия 1 259 ₽»; ELDEN RING NIGHTREIGN −30%, «экономия 855 ₽») отрисованы без наездов.
- **1.6.5 · Ограничение проверки**: сводка «Избранного» на непустом списке и кнопка «Наверх» в этот прогон на устройстве не проверены (избранное пусто, Steam вернул 429); пустое «Избранное» открывается корректно.
- **1.6.4 · Тесты**: `:app:testDebugUnitTest` — 31 тест, 0 падений, 0 ошибок (`build48.log`).
- **1.6.4 · Release**: `:app:assembleRelease` — `BUILD SUCCESSFUL`; подписанный APK 2296980 байт (2.19 МБ, `minifyEnabled` + `shrinkResources`, `isDebuggable = false`, versionName 1.6.4, versionCode 11, minSdk 24, CN=SXPNE) установлен поверх 1.6.3 на TECNO KG5n (`versionCode=11 versionName=1.6.4`); приложение запускается, вкладки «Скидки» и лист «Площадка» открываются, `AndroidRuntime:E` в logcat — без ошибок.
- **1.6.4 · Проверка на телефоне ограничена сетью**: в момент проверки телефонный VPN не отвечал (Epic показал «Не удалось найти сервер Epic Games Store», Steam и Xbox — скелетон и таймаут), поэтому живую скорость загрузки лент на устройстве замерить не удалось; оптимизация подтверждена сборкой, тестами и чтением кода.
- **1.6.3 · Тесты**: `:app:testDebugUnitTest` — 31 тест, 0 падений.
- **1.6.3 · Экран загрузки и Epic Games (TECNO KG5n)**: на экране загрузки SXPNE — планета с атмосферой, континентами, облаками и неоновой кромкой, наклонная орбита с передней дугой и спутниками-логотипами площадок (Steam, Xbox, PlayStation, Nintendo, Epic в тёмном бейдже), мерцающие звёзды, логотип SXPNE и копирайт; в переключателе и листе «Площадка» значок Epic Games — белые `EPIC` + `GAMES` на тёмном бейдже, как оригинал; `AndroidRuntime:E` в logcat — без ошибок.
- **1.6.3 · Release**: подписанный APK 2296984 байт (2.19 МБ, `minifyEnabled` + `shrinkResources`, `isDebuggable = false`, versionName 1.6.3, versionCode 10, minSdk 24, CN=SXPNE) установлен поверх 1.6.2 на TECNO KG5n; `AndroidRuntime:E` — без ошибок.
- **1.6.2 · Тесты**: `:app:testDebugUnitTest` — 31 тест, 0 падений.
- **1.6.2 · Логотипы площадок (TECNO KG5n)**: на «Поиске» при активной PlayStation бейдж слева вверху показывает логотипы всех пяти площадок в их цветах (Steam — синий, Xbox — зелёный, Epic — белый, PlayStation — голубой на активной градиентной плашке, Nintendo — красный); лист «Площадка» — те же логотипы на градиентных бейджах (Steam, Xbox, Epic, PlayStation с галочкой, Nintendo), заголовок «SXPNE · PlayStation» на месте; `AndroidRuntime:E` в logcat — без ошибок.
- **1.6.2 · Release**: подписанный APK 2296220 байт (2.19 МБ, `minifyEnabled` + `shrinkResources`, `isDebuggable = false`, versionName 1.6.2, versionCode 9, minSdk 24, CN=SXPNE) установлен поверх 1.6.1 на TECNO KG5n; `AndroidRuntime:E` — без ошибок.
- **1.6.1 · Тесты**: `:app:testDebugUnitTest` — 31 тест, 0 падений (5 классов: `CatalogFilteringTest`, `MoneyTest`, `GamePlatformTest`, `NormalizeTitleTest`, `CatalogModelsTest`).
- **1.6.1 · «Бюджет» (TECNO KG5n)**: холодный запуск, чип «Все» — на 3-й секунде уже 89 игр (PlayStation + Epic) и курс `83,45 ₽` (ЦБ РФ); к 12-й секунде спиннер снят, показано «Не всё загрузилось — Xbox: таймаут», список доступен; Xbox догружается фоном и при ответе дописывается в «Все». После загрузки чипа Xbox («Найдено 18 игр»: Homefront: The Revolution −90% `$1.99`, Tomb Raider: Definitive Edition −90% `$1.99`) возврат на «Все» показывает из кэша «Найдено 107 игр», без предупреждения, Xbox-карточки вверху. «Обновить» показывает старый кэш сразу; `AndroidRuntime:E` в logcat — без ошибок.
- **1.6.1 · «Раздачи» (TECNO KG5n)**: холодный запуск, вкладка «Раздачи» — через 1,2 с уже 6 раздач (Epic Games `1000xRESIST`, Steam: The Holiday Express, Train Sim World 7, Train Simulator Classic и др.) и фиолетовая палитра; к 14-й секунде спиннер снят, показано «Не всё загрузилось — GOG: таймаут», список доступен; `AndroidRuntime:E` в logcat — без ошибок.
- **1.6.1 · Release**: подписанный APK 2273852 байт (2.17 МБ, `minifyEnabled` + `shrinkResources`, `isDebuggable = false`, versionName 1.6.1, versionCode 8, minSdk 24, CN=SXPNE) установлен поверх 1.6 на TECNO KG5n; `AndroidRuntime:E` — без ошибок.
- **1.6 · Тесты**: `:app:testDebugUnitTest` — 31 тест, 0 падений (5 классов: `CatalogFilteringTest`, `MoneyTest`, `GamePlatformTest`, `NormalizeTitleTest`, `CatalogModelsTest`).
- **1.6 · UI**: «Новинки» PlayStation — заголовок «Новинки» и подзаголовок «PlayStation» целиком, справа круглая кнопка «Обновить», строка «Поиск в «Новинках»: название, AppID …», чипы «Жанр / Платформа / Скидка / Цена» и сортировка, «Показано 50 из 9966 игр», карточки с бейджами «Скоро в продаже» и ценами в $; `AndroidRuntime:E` в logcat — без ошибок.
- **1.6 · Release**: подписанный APK 2 273 856 байт (2,17 МБ, `minifyEnabled` + `shrinkResources`, `isDebuggable = false`, versionName 1.6, versionCode 7, CN=SXPNE) установлен поверх 1.5 (та же подпись) на TECNO KG5n; транзакций/отладочных путей и исходников в APK нет.
- **1.6 · Перенос**: изменения перенесены в основной проект `C:\KOFE` из отдельной копии `C:\KOFE-1.6` (файлы совпали по SHA-256), основной проект собран и проверен.

Проверка версии 1.5:

- **1.5 · «Поиск» по всем регионам (Steam, TECNO KG5n)**: запрос «Cyberpunk 2077» — в выдаче `Cyberpunk 2077` и `Cyberpunk 2077: Phantom Liberty` с бейджем «Недоступно в РФ», скидкой −70%, ценой `17,99 $` (старая `59,99 $`) и строкой `≈ 1 501 ₽` по курсу ЦБ РФ; активная площадка — Steam.
- **1.5 · Карточка игры недоступной в РФ игры**: `Cyberpunk 2077` — бейдж «Недоступно в РФ» рядом с −70%, цена `$17.99`, зачёркнутая `$59.99`, `≈ 1 501 ₽ · по курсу ЦБ РФ`, описание «Недоступно в Steam РФ (ограничение издателя)…»; в «Где купить» — Steam `$17.99` с подписью «Недоступно в Steam РФ (ограничение издателя)» полностью, а также альтернативы FunPay, Playerok и GGSell.
- **1.5 · Поиск в «Скидках» (Steam)**: строка «Поиск в «Скидках»: название, AppID или ID» в шапке; запрос `elden` → «Найдено 2 из 299 игр» (ELDEN RING −35% и ELDEN RING NIGHTREIGN −30%), `eldenzzz` → «Ничего не найдено» и кнопка «Сбросить»; «Сбросить (1)» в счётчике. Заглушка поиска в «Новинках» — «Поиск в «Новинках»: название, AppID или ID», список «Показано 50 из 240280 игр» загружается.
- **1.5 · Остальные площадки**: Xbox — поиск «Hogwarts» по RU+US (цены Microsoft Store в $, скидки) и ленты «Скидки»/карточка Path of Exile 2 открываются; Epic — поиск «Cyberpunk 2077» → 600 ₽, −70%; PlayStation «Скидки» — 50 из 4543; Nintendo «Скидки» — 50 из 6337; «Раздачи» (глобальная вкладка) — 9 раздач, фиолетовая палитра, нижняя панель в порядке.
- **1.5 · Release**: подписанный APK 2 273 856 байт (2,17 МБ, `minifyEnabled` + `shrinkResources`, `isDebuggable = false`, versionName 1.5, versionCode 6, CN=SXPNE) установлен поверх 1.4 (та же подпись) на TECNO KG5n; `AndroidRuntime:E` в logcat — без ошибок.

Проверка предыдущих версий (1.4):

- **Нет PlatformSwitcher на новых вкладках**: на «Раздачах», «Steam vs Epic» и «Бюджете» переключателя S/X/E/P/N в шапке нет — только свой заголовок и круглая кнопка «Обновить»; при этом на «Поиске» / «Новинках» / «Скидках» / «Избранном» переключатель площадок на месте (проверено при активной Xbox — зелёная палитра).
- **Вкладка «Раздачи»** (глобальная, все источники сразу): 9 раздач — Epic Games PlateUp! с таймером «осталось 8 ч 22 мин» и кнопкой «Забрать», GOG (Knytt Classic, Lumina Veil, Painkiller RTX), Steam (The Holiday Express — «обычно 169 руб», Train Sim World 7…); чипы «Все / Epic Games / Steam / GOG», счётчик «Бесплатно сейчас: 9», пустое состояние с понятным текстом, кэш 10 минут.
- **Вкладка «Steam vs Epic»** (глобальная): открывается при активной площадке **Xbox** (без переключателя S/X/E/P/N, без условного скрытия); по умолчанию «Скидки обоих магазинов» (86 игр, «Steam: … / Epic: Нет в Epic»); поиск «Cyberpunk 2077» — «Steam: Недоступно в РФ / Epic: 600 ₽» с бейджем «Нет в Steam», «Cyberpunk 2077: Призрачная свобода» — «Нет в Epic»; «Сбросить» возвращает список скидок.
- **Вкладка «Бюджет»** (глобальная): «Цена до 1000 ₽» и локальные чипы «Все / Steam / Xbox / PS / Epic / Nintendo»; «Все» — 107 игр, Steam — 33 игры (PAYDAY 2 −90% 38 ₽, Slime Rancher 79 ₽, ASTRONEER 110 ₽, ICARUS 140 ₽…), PS — 12 игр с пересчётом $ по курсу ЦБ 83,45 ₽/$ («Курс: 1 $ = 83,45 ₽ (ЦБ РФ)»); сортировка «Сначала дешёвые», карточки с ценой, скидкой и площадкой.
- **Свои цвета 3 глобальных страниц** (release 1.4, проверено на TECNO KG5n при активных Epic и Xbox на основных вкладках — при переключении площадки цвета не меняются):
  - **«Steam vs Epic»** — фон и акценты переливаются Steam ↔ Epic: замер по пикселям линии шапки на одном экране с разницей 5 с — `#90CCF1` → `#E4E5E6` (синий → белый), фон `#0C151A` / `#0D171C`; активная вкладка «S vs E» в панели — синяя/белая в такт; текст тёмный/белый читается на всех фазах.
  - **«Раздачи»** — фиолетовая (`bg #120D1B`, линия `#9040D8`), одинакова при активной Epic и Xbox; активная вкладка «Раздачи» в панели фиолетовая.
  - **«Бюджет»** — оранжевая (`bg #1A130C`, линия `#FF9800`), одинакова при активной Epic и Xbox; активная вкладка «Бюджет» в панели оранжевая; контраст текста на оранжевом акценте тёмный `#1F1200`.
  - **Плавность**: `dumpsys gfxinfo` на «Steam vs Epic» за 6 с — 368 кадров (~61 к/с), janky 14 (3,8%), p50 7 мс, p90 14 мс, p99 17 мс, пропущенных vsync и медленных кадров UI/отрисовки — 0.
  - **Основные вкладки** остались в цвете площадки: Epic — белая (активная вкладка «Поиск»), Xbox — зелёная (активная «Скидки»), PlatformSwitcher S/X/E/P/N на месте.
- **Нижняя навигация**: 7 вкладок всегда (Поиск, Новинки, Скидки, S vs E, Раздачи, Бюджет, Избранное), горизонтальный скролл, автопрокрутка к активной вкладке, активная вкладка — в цвете своей страницы (основные — площадка, S vs E — перелив, Раздачи — фиолетовый, Бюджет — оранжевый).
- **Регресс 5 площадок** (release 1.3/1.4): переключатель S/X/E/P/N на основных вкладках, каталоги Steam / Xbox / Epic / PlayStation / Nintendo, единые листы фильтров, карточки, избранное, «Где купить», кэш — без изменений; Room v5, `FilterSheetDialog`, `CatalogRequest`, `PlatformPalette`, `minSdk 24`.
- **Сплэш SXPNE** и экран игры — без изменений (сплэш: планета, орбита, логотип SXPNE, подпись и строка «© 2026 BLACKBOX DEV · SXPNE. Все права защищены.»).
- **Усиленный release 1.4** (R8 + `shrinkResources`, `isDebuggable = false`, подписан keystore CN=SXPNE, 2,15 МБ, versionCode 5) установлен поверх предыдущей сборки 1.4 (та же подпись) на TECNO KG5n; проверено после обфускации:
  - **5 платформ**: Xbox (старт приложения), Steam «Скидки» (обложки, цены, скидки), Epic «Скидки» (50 из 2869), PlayStation «Скидки» (50 из 4543 — GraphQL хэши из `BuildConfig.PS_HASH_*` работают), Nintendo «Скидки» (50 из 6442 — Algolia из `BuildConfig.ALGOLIA_*` работает); все изображения по HTTPS загружаются при `usesCleartextTraffic=false`.
  - **Фильтры и карточка игры**: лист «Жанр» (`FilterSheetDialog`) открывается; экран игры Tomb Raider I–III Remastered (Nintendo) загружает обложку, цены, скидку −90%, метаданные и кнопку магазина — сериализация/Retrofit после R8 работают.
  - **3 глобальные вкладки**: «Раздачи» — 9 раздач (PlateUp! Epic с таймером «осталось 7 ч 37 мин», GOG, Steam), фиолетовая палитра; «Бюджет» — «Цена до 1000 ₽», 108 игр, курс ЦБ 83,45 ₽/$, оранжевая палитра; «Steam vs Epic» — 86 игр, «ELDEN RING — Steam: 2339 руб / Epic: Нет в Epic», перелив Steam↔Epic.
  - **Избранное** (Room v5) и навигация: вкладка открывается, переключатель площадок S/X/E/P/N на основной вкладке «Избранное» на месте; `AndroidRuntime:E` в logcat — без ошибок.
- **Release 1.4**: подписанный APK (2,15 МБ, `minifyEnabled` + `shrinkResources`, versionCode 5), установлен поверх предыдущей сборки 1.4 (та же подпись) на TECNO KG5n.

Фактические скриншоты (папка `screenshots/`; первые 2 строки — новые 1.7.0 без водяных знаков, далее 1.5/1.4/1.3 с водяными знаками «SXPNE · BLACKBOX DEV · @mister/dev»):

| Файл | Что на нём |
|---|---|
| `icon-picker-1.7.0.png` | 1.7.0 · Компактное меню «Иконка приложения»: сетка 4×5 из 20 adaptive-иконок, подписи, галочка на активной, подсказка об обновлении в течение нескольких секунд |
| `home-icon-1.7.0.png` | 1.7.0 · Главный экран TECNO KG5n: SXPNE с иконкой «Мятная» (`.AppIcon12`) — полная фотография (ключ с лупой, свечение) в одном размере с соседними стандартными иконками, масштаб совпадает с превью в меню |
| `search-all-regions.png` | 1.5 · «Поиск» Steam по RU+US: Cyberpunk 2077 и Phantom Liberty — «Недоступно в РФ», `17,99 $`, `≈ 1 501 ₽`, старая цена |
| `details-region-cyberpunk.png` | 1.5 · Карточка Cyberpunk 2077: бейдж «Недоступно в РФ», −70%, `$17.99` / `$59.99`, `≈ 1 501 ₽ · по курсу ЦБ РФ` |
| `details-region-buy.png` | 1.5 · «Где купить»: Steam `$17.99` — «Недоступно в Steam РФ (ограничение издателя)», FunPay, Playerok, GGSell |
| `specials-search.png` | 1.5 · «Скидки» Steam: строка поиска, запрос `elden` → «Найдено 2 из 299 игр», «Сбросить (1)» |
| `specials-search-empty.png` | 1.5 · «Скидки» Steam: `eldenzzz` → «Ничего не найдено» и кнопка «Сбросить» |
| `new-releases-search.png` | 1.5 · «Новинки» Steam: строка «Поиск в «Новинках»: название, AppID или ID», «Показано 50 из 240280 игр» |
| `xbox-search.png` | 1.5 · Xbox: поиск «Hogwarts» по RU+US, цены Microsoft Store в $, скидки |
| `deals.png` | «Раздачи» без PlatformSwitcher: PlateUp! (Epic Games, таймер, «Забрать»), GOG, Steam, чипы источников |
| `budget.png` | «Бюджет» без PlatformSwitcher: «Цена до 1000 ₽», чипы «Все / Steam / Xbox / PS / Epic / Nintendo», курс ЦБ, «107 игр» |
| `budget-steam.png` | «Бюджет» с локальным фильтром Steam: «Найдено 33 игр» (PAYDAY 2 38 ₽, Slime Rancher 79 ₽, ASTRONEER 110 ₽…) |
| `budget-ps.png` | «Бюджет» с локальным фильтром PS: 12 игр в $ с пересчётом по курсу ЦБ 83,45 ₽/$ |
| `compare.png` | «Steam vs Epic» без PlatformSwitcher (активна Xbox): «Скидки обоих магазинов», «Steam: … / Epic: Нет в Epic» |
| `compare-search.png` | «Steam vs Epic»: поиск «Cyberpunk 2077», цены Steam/Epic и бейджи «Нет в Steam» / «Нет в Epic» |
| `compare-page-xbox.png` | «Steam vs Epic» 1.4 при активной Xbox: собственная палитра Steam ↔ Epic (фон-перелив, синяя линия шапки), активная вкладка «S vs E» синяя |
| `compare-page-phase-white.png` | Тот же экран через 5 с: фаза перелива ушла к Epic (линия шапки `#E4E5E6` — белая), цвета не зависят от Xbox |
| `deals-page-xbox.png` | «Раздачи» 1.4 при активной Xbox: фиолетовая страница (`#8A2BE2` / `#9B59B6`), активная вкладка фиолетовая |
| `budget-page-xbox.png` | «Бюджет» 1.4 при активной Xbox: оранжевая страница (`#FF8C00` / `#FFA500`), «Цена до 1000 ₽», 107 игр, активная вкладка оранжевая |
| `splash-sxpne.png` | Экран загрузки SXPNE: планета, орбита, спутники S/X/P/N/E, логотип, подпись, копирайт |
| `steam-specials.png` | Steam «Скидки» |
| `xbox-specials.png` | Xbox «Скидки» |
| `epic-specials.png` | Epic Games «Скидки» (37 из 2283) |
| `ps-specials.png` | PlayStation «Скидки» (50 из 4543) |
| `ps-filter-platform-sheet.png` | PlayStation: лист «Платформа» (Все платформы / PS5 / PS4) |
| `ps-filter-platform.png` | PlayStation: «Хоррор» + PS5, обложки RE4 и S.T.A.L.K.E.R. 2, бейджи без наложения |
| `ps-details.png` | Карточка Resident Evil 4: PS4/PS5, издания, скриншоты, «Где купить → PlayStation Store» |
| `nintendo-specials.png` | Nintendo «Скидки» (50 из 6442) |
| `nintendo-filter-genre-sheet.png` | Nintendo: лист «Жанр» |
| `nintendo-details.png` | Карточка игры Nintendo: обложка, скидка −90%, жанры, платформы, скриншоты |

## Ограничения

- **Раздачи**: Epic — публичный `freeGamesPromotions` без авторизации (недельные раздачи, у активных есть `endDate` → таймер; у «загадок» цена 0/0 — бейдж «Бесплатно» без старой цены); Steam — `search/results` (`specials=1&maxprice=free`, без даты окончания — таймер не показывается); GOG — бесплатные игры каталога (в основном freeware, демо и саундтреки отфильтрованы). **Amazon Prime Gaming, PS Plus и Xbox Game Pass не подключены** — публичного API без авторизации у них нет. Кэш 10 минут; при сбое сети показывается последний снимок с пометкой «сохранённые данные», ошибки источников выводятся отдельной строкой.
- **Steam vs Epic**: вкладка глобальная (доступна всегда, без верхнего переключателя площадок), но сравнивает только Steam и Epic Games Store. Матчинг по точному нормализованному названию (без `™ ® ©`, регистра и знаков препинания) — если названия в магазинах отличаются (издание, подзаголовок, локализация), игра попадёт в список как «Нет в Epic» / «Нет в Steam»; цены сравниваются в рублях (Steam RU и Epic RU), поэтому для регионально закрытых в Steam игр показывается «Steam: Недоступно в РФ» и вердикт по наличию в Epic. Кэш 5 минут на запрос и для списка скидок, fallback — последний снимок.
- **Бюджет**: локальный фильтр «Все / Steam / Xbox / PS / Epic / Nintendo» — одиночный выбор (не верхний `PlatformSwitcher`); в режиме «Все» учитываются первые 50 игр ленты «Скидки» каждой из пяти площадок, в режиме одной площадки — только её 50 игр (кэш 5 минут на площадку, «Обновить» сбрасывает кэш, переключение чипа догружает только нужную площадку); только игры со скидкой > 0 и ценой > 0; для Xbox / PlayStation / Nintendo сумма в ₽ пересчитывается по курсу ЦБ (`cbr-xml-daily.ru`, кэш 6 часов; при недоступности — фиксированный 83 ₽/$), сортировка — по цене в рублях. Смена суммы пересчитывает список без повторной загрузки.
- **Поиск по всем регионам (1.5)**: Steam — объединение выдачи `storesearch` RU (₽) и US ($), статус уточняется через `appdetails` (`cc=ru`, для недоступных — цена `cc=us`, до 5 параллельных запросов, с кэшем); Xbox — RU + US `storeedgefd/search`, доступность в RU проверяется через `displaycatalog` (действие `Purchase`/`PreOrder`); Epic — RU-выдача + для заглушек 99 999 ₽+ цена US через `catalogOffer(country=US)`; PlayStation и Nintendo — регион US. Пересчёт в рубли — по курсу ЦБ РФ (`cbr-xml-daily.ru`, кэш 6 часов, fallback 83 ₽/$). Кэш поиска — TTL 5 минут, при сбое сети возвращается последний удачный результат, pull-to-refresh сбрасывает кэш (`forceRefresh`).
- `storesearch` Steam не отдаёт цену у бесплатных, регионально недоступных и ещё не вышедших игр — они уточняются через `appdetails` (параллельно, до 5 запросов, с кэшем).
- Steam не применяет `maxprice` при `specials=1`, поэтому фильтры «Скидка N%+» и «Цена до …» применяются локально к уже загруженным играм (и к странице, и к списку на экране).
- Xbox: HTML-ленты не поддерживают серверную сортировку — цена/скидка сортируются по загруженной странице; Game Pass доступен только как фильтр по бейджу «Включено» на странице; цены в долларах (регион RU Microsoft Store отдаёт USD).
- Epic: GraphQL отдаёт не более 40 игр за запрос (пагинация `start`), `specials` не поддерживается — «Скидки» это `onSale=true`; региональные заглушки (999 999 ₽+) не выбрасываются: помечаются «Недоступно в РФ», для них запрашивается цена региона US (`catalogOffer` с `country=US`, до 4 параллельных запросов, кэш 5 минут) и пересчёт по ЦБ РФ. Epic GraphQL может быть недоступен из РФ-сетей и через VPN отвечает нестабильно — в приложении понятные сообщения и повтор.
- PlayStation: регион US, цены в долларах; persisted query-хэши публичные, но при их смене Sony часть запросов может отвечать ошибкой (в приложении — понятное сообщение и повтор). `personalizedMeta` приходит только в ответе поиска, поэтому для товаров ленты без обложки она догружается поиском (до 6 карточек на страницу, с кэшем); если обложки нет — заглушка-буква **P**. CDN картинок `image.api.playstation.com` может быть недоступен из некоторых сетей.
- Nintendo: регион US, цены в долларах; Algolia-индекс — публичный поисковый индекс nintendo.com (search-only ключ); жанры фильтруются только по кодам `gameGenres.code`, часть старых игр может не иметь жанра/обложки; «Nintendo Switch Online» — это признак наличия функций NSO (`nsoFeatures`), а не подписка-каталог; сортировка по цене/скидке — по загруженной странице; `api.ec.nintendo.com` и `assets.nintendo.com` могут быть недоступны из отдельных сетей.
- Постраничный поиск Steam отдаёт HTML внутри JSON (`results_html`) — при изменении разметки экран покажет ошибку с кнопкой «Повторить».
- Фоновая проверка WorkManager не гарантирует точное время (Doze/энергосбережение).
- FunPay/Playerok/GGSell — неофициальные источники (парсинг), только для Steam-игр «Недоступно в РФ»; автопокупка и оплата не реализованы.
- Иконка: 20 вариантов из `C:\KOFE\icons` (базовая + 19 цветовых). `drawable-nodpi/ic_appicon_fg_vNN.png` — foreground 432×432: полная плитка вписана в центральные 288×288 (72 dp из 108 dp), `drawable-nodpi/ic_appicon_vNN.png` — превью 192×192 для меню выбора (та же фотография в скруглённой плитке), `drawable-nodpi/ic_appicon_mono.png` — monochrome-слой, `mipmap-anydpi-v26/ic_launcher_vNN.xml` — adaptive-icon (`@color/ic_launcher_background` #0A0A0A), `mipmap-*/ic_launcher_vNN.png` — legacy 48–192 px. Переключение — `activity-alias` `AppIcon00…AppIcon19`, `AppIconManager` (`setComponentEnabledSetting` с `DONT_KILL_APP`); выбор в `SharedPreferences` (`settings.app_icon_variant`).

---

© 2026 BLACKBOX DEV · SXPNE. Все права защищены.
