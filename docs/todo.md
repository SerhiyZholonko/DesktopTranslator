# Todo — Translator (macOS, аналог iOS Translate)

> Створено: 2026-12-10
> Статус: ✅ Реалізовано (ручна перевірка UI — за користувачем)

---

## Plan

- [x] Крок 1: скелет проєкту (XcodeGen), docs, rules, DI
- [x] Крок 2: модель (`TranslationLanguage`, `TranslationResult`) і `TranslationServiceProtocol` + `AppleTranslationService`
- [x] Крок 3: `TranslatorViewModel` + тести (успіх, порожній ввід, помилка, loading)
- [x] Крок 4: головний екран (вибір мов, обмін, ввід, результат, копіювання, автовизначення мови)
- [x] Крок 5a: шар даних історії/вибраного (запис, злиття, Store, сервіс, тести)
- [x] Крок 5b-1: сайдбар (Translate / History / Favorites), `HistoryViewModel`, `HistoryView`, відкриття запису в перекладачі
- [x] Крок 5b-2: інтеграція з перекладачем — запис в історію після успішного перекладу, зірочка на результаті
- [x] Крок 6a: озвучення (AVSpeechSynthesizer)
- [x] Крок 6b: меню й гарячі клавіші (Commands), фінальна збірка, секція Review

---

## Progress Notes

- Мінімум macOS 26, Swift 6 strict concurrency, Factory через SPM.
- Проєкт генерується з `project.yml` (`xcodegen generate`); `.xcodeproj` не редагуємо вручну.

---

### Нотатки кроку 1 (2026-12-10)
- Збірка і тест (`AppErrorTests`) проходять на macOS 26.6.2 / Xcode 27.
- Повідомлення `linkd.autoShortcut` у логах тестів — системний шум, не помилка.

### Нотатки кроку 2 (2026-12-10)
- `TranslationSession(installedSource:target:)` (macOS 26) працює без UI лише для встановлених мов. Для не встановлених сервіс кидає `AppError.languageNotInstalled`; завантаження через `.translationTask` + `prepareTranslation()` робимо в кроці 4.
- Автовизначення мови — `NLLanguageRecognizer`; перевірки: порожній ввід, однакові мови, непідтримувана пара.
- Живий виклик `Translation` ще не перевіряли (юніт-тести без реального сервісу); перша перевірка — у UI на кроці 4.

### Нотатки кроку 3 (2026-12-10)
- `TranslatorViewModel` — `@MainActor @Observable`; захист від застарілих відповідей через `requestID`; `CancellationError` мовчки ігнорується.
- `swapLanguages()` синхронний і лише міняє стан; після нього View має викликати `translate()`.
- `needsLanguageDownload` виставляється при `languageNotInstalled` — для кроку 4 (`.translationTask` + `prepareTranslation()`).
- 14 тестів проходять (11 нових для ViewModel).

### Нотатки кроку 4 (2026-12-10)
- `TranslatorView`: дві панелі (ввід / результат), `LanguagePicker` (меню, «Detect language» для джерела), обмін мов ⇧⌘S, копіювання ⇧⌘C, лічильник символів, очищення.
- Автопереклад із debounce 350 мс через `.task(id: trigger)` — зміна тексту чи мов скасовує попередній запит.
- Завантаження мов: кнопка «Download languages» → `TranslationSession.Configuration` → `.translationTask` → `prepareTranslation()` → повторний `translate()`.
- Swift 6: замикання `translationTask` має бути `@Sendable`, інакше `sending 'session' risks causing data races`; сесію не передаємо в інші методи.
- VM тепер виставляє `detectedLanguage` до запиту (потрібно для завантаження пакета при автовизначенні).
- Тексти інтерфейсу поки англійські (літерали, придатні для String Catalog).
- 15 тестів проходять.

### Нотатки кроку 5a (2026-12-10)
- Крок 5 розбито на 5a (дані) і 5b (UI) за правилом «>3 файлів».
- `TranslationHistoryMerger` (чиста логіка): дубль → нагору; продовження свіжого запису (<60 с, той самий напрям, не вибране) замінює його, щоб автопереклад під час друку не засмічував історію; ліміт 200 не-вибраних, вибрані не обрізаються.
- `TranslationHistoryService` (`@MainActor`) поверх `TranslationHistoryStoreProtocol` (UserDefaults, ключ `translationHistory.v1`). Очищення історії лишає вибране.
- Пошкоджені дані в UserDefaults → `load()` кидає помилку (не губимо мовчки); UI має це показати в 5b.
- 33 тести проходять.

### Нотатки кроку 5b-1 (2026-12-11)
- `ContentView`: `NavigationSplitView`; `TranslatorViewModel` і `HistoryViewModel` живуть у `ContentView`, тому ввід не губиться при перемиканні розділів. `TranslatorView` приймає VM ззовні (`@Bindable`).
- Клік по запису → `TranslatorViewModel.apply(record)` → розділ Translate, автопереклад перезапускає переклад.
- Історія перечитується з сховища при кожній появі екрана (`.task { load() }`); це підхопить записи з 5b-2.
- Очищення історії — через `confirmationDialog`; вибране лишається.
- DI-пастка: `Container.reset()` не скидає кеш `.singleton` інших фабрик → `translationHistoryService` без scope (без стану).
- Усі тести, що чіпають `Container.shared`, вкладені в `ContainerDependentTests` (`.serialized`), щоб набори не скидали реєстрації один одному.
- 41 тест проходить.

### Нотатки кроку 5b-2 (2026-12-11)
- `TranslatorViewModel` пише в історію після кожного успішного перекладу (`saveToHistory`) і тримає `currentRecord`; зірочка (⌘D) викликає `toggleFavorite()`.
- Збій запису в історію не ховає переклад: результат лишається, `errorMessage` = «Could not save to history: …».
- `refreshCurrentRecord()` викликається при появі екрана перекладача — підхоплює зірочку/видалення, зроблені в History.
- Автопереклад під час друку зливається в один запис (перевірено тестом на `Hel` → `Hello`).
- 49 тестів проходять.

### Нотатки кроку 6a (2026-12-11)
- `SpeechServiceProtocol` (`@MainActor`) + `AVSpeechService`: `speak` — async, повертається по завершенню/зупинці (CheckedContinuation). Голос: точний за мовою, інакше перший за `languageCode`; немає голосу → `AppError.speechUnavailable`.
- Пізній `didCancel` старої фрази не завершує нову: порівняння `ObjectIdentifier(utterance)`.
- `TranslatorViewModel.toggleSpeech()`: повторний виклик під час мовлення зупиняє його; новий переклад (`translate()`) теж зупиняє.
- Кнопка динаміка в `ResultPane`. Справжнє мовлення не перевірялось автотестами (мок).
- 55 тестів проходять.

### Нотатки кроку 6b (2026-12-11)
- `Window("Translator", id: "main")` замість `WindowGroup`: одне вікно, бо меню діють на спільний `TranslatorViewModel`. Стан (`selection`, VM-и) піднято в `TranslatorApp`.
- `TranslatorCommands`: меню Translation — ⇧⌘S обмін мов, ⇧⌘C копіювати, ⇧⌘R озвучити/зупинити, ⌘D вибране, ⇧⌘⌫ очистити; у View → ⌘1/⌘2/⌘3 розділи. Команди активні лише на екрані Translate.
- Гарячі клавіші з кнопок у `TranslatorView` прибрано (дубль із меню); `help` лишився.
- Копіювання — `NSPasteboard.copy(_:)` (`Core/Extensions`).
- 55 тестів проходять; меню й вигляд вікна автоматично не перевірялись.

---

## Review

**Що зроблено:**
- Нативний macOS-перекладач (macOS 26, Swift 6, SwiftUI, `Translation` framework): вибір мов + автовизначення, обмін мов, автопереклад з debounce, завантаження мовних пакетів через системний діалог, копіювання, озвучення, історія та вибране (сайдбар), меню й гарячі клавіші.
- Архітектура: MVVM + Factory DI, протокол перед реалізацією; сервіси: переклад, озвучення, історія (+ Store на UserDefaults).

**Edge cases виявлені:**
- Мовний пакет не встановлений → окрема помилка і кнопка завантаження.
- Автопереклад під час друку засмічував би історію → `TranslationHistoryMerger`.
- Застаріла відповідь/скасування запиту → `requestID`, `CancellationError` без помилки.
- Збій запису в історію не повинен ховати переклад.
- Пізній `didCancel` старої фрази не має обривати нову.
- `Container.reset()` не скидає чужі singleton-и (урок у `lessons.md`); `translationTask` вимагає `@Sendable` (урок).

**Тести додані:** 55 (Swift Testing): моделі, злиття історії, Store, сервіс історії, ViewModel-и перекладача та історії (успіх, порожній ввід, помилка, loading, обмін, вибране, озвучення).

**Не перевірено / що можна покращити:**
- Живий переклад, діалог завантаження мов, реальні звуки, вигляд вікна й меню — вручну.
- Інтерфейс англійською; додати String Catalog (uk/en).
- Історія в UserDefaults — при зростанні перенести у файл.
- Іконка застосунку, режим розмови, менюбар-віджет, підпис і нотаризація для поширення.

---

## Локалізація (uk/en)

- [x] 7a: `Translator/Resources/Localizable.xcstrings` (47 ключів, en — базова, uk — переклад, плюрали для `%lld characters`); `developmentLanguage: en`, `LOCALIZATION_PREFERS_STRING_CATALOGS`, `SWIFT_EMIT_LOC_STRINGS`; `AppError` і повідомлення VM через `String(localized:)`; `SidebarSection.title` → `LocalizedStringResource`; `LocalizationTests` (присутність `uk.lproj`, ключі, плейсхолдери). 58 тестів проходять.
- [x] 7b: в'ю й меню — рядки, що SwiftUI не локалізує автоматично: тернарні заголовки (`isSpeaking ? "…" : "…"`), `LanguagePicker.title/autoLabel` (`String` → `LocalizedStringKey`), `sourceAutoLabel`, `.navigationTitle(… ? … : …)`, `.help(… ? … : …)`, заголовки в `TranslatorCommands`.

### Нотатки 7b (2026-12-11)
- Тернарні заголовки/підказки загорнуто в `LocalizedStringKey(...)` (інакше `cond ? "A" : "B"` стає `String` і не локалізується); `LanguagePicker.title/autoLabel` і `sourceAutoLabel` → `LocalizedStringKey`.
- Запуск з `-AppleLanguages "(uk)"`: вікно «Перекладач», сайдбар, пікери, плейсхолдер, лічильник («0 символів») і кнопки — українською (перевірено скріншотом головного екрана). Історія/Вибране, меню, діалоги й алерти візуально не перевірені.
- 58 тестів проходять.

---

## Рядок меню + Dock (за побажанням користувача)

Рішення: спільний стан із головним вікном; за замовчуванням увімкнено обидва місця; глобальної гарячої клавіші немає. Іконку малює користувач (потрібен слот `AppIcon` в `Assets.xcassets`).

- [x] 8.1: `AppSettings` + `AppSettingsStore` (UserDefaults) + `SettingsViewModel` + тести. Не можна вимкнути обидва місця; зіпсована комбінація зі сховища скидається до «обидва». 70 тестів.
- [x] 8.2: вікно Settings (⌘,) з двома перемикачами; керування Dock через `NSApp.setActivationPolicy(.regular/.accessory)`.
- [x] 8.3: `MenuBarExtra(isInserted:)` з компактним перекладачем (спільний `TranslatorViewModel`), кнопки «Відкрити Translator» / «Вийти».
- [x] 8.4: `Assets.xcassets` зі слотом `AppIcon`, локалізація нових рядків (uk), збірка Release, оновлення в `/Applications`.

### Нотатки 8.1 (2026-12-11)
- Перемикач заблоковано (`isMenuBarToggleEnabled` / `isDockToggleEnabled`) лише коли він останній видимий; вимкнений перемикач завжди можна ввімкнути назад (перша версія прапорців `canDisable…` це ламала — виявлено тестом).

### Нотатки 8.2 (2026-12-11)
- `DockVisibilityServiceProtocol` / `AppKitDockVisibilityService`: `NSApplication.setActivationPolicy(.regular/.accessory)` + `activate()` (інакше після зміни політики вікно налаштувань втрачає фокус). `SettingsViewModel` застосовує стан Dock при створенні та при зміні лише Dock-перемикача.
- `Settings { SettingsView }` у `TranslatorApp` (⌘, / меню «Параметри…»); локалізовано (50 ключів у каталозі).
- Перевірено запуском: вікно «Параметри програми» показує обидва перемикачі й підпис українською; меню «Переклад» повністю українською. Перемикання Dock вручну НЕ перевірялось.
- ⚠️ Не встановлювати в `/Applications` до 8.3: без значка в рядку меню вимкнення Dock залишає лише вікно, яке не відкрити після закриття. 74 тести.

### Нотатки 8.3 (2026-12-11)
- `MenuBarExtra("Translator", systemImage: "character.bubble", isInserted:)` (стиль `.window`), `isInserted` прив'язано до `SettingsViewModel`; відхилена зміна (остання точка входу) повертає значок.
- `MenuBarTranslatorView`: компактний перекладач зі спільним `TranslatorViewModel`; кнопки «Відкрити Translator» (`openWindow(id: "main")` + `activate()`), «Параметри…» (`SettingsLink`), «Вийти». Завантаження мовного пакета з попапа не працює (`.translationTask` потребує головного вікна) — є кнопка «Відкрийте Translator…».
- Винесено спільне: `LanguageBar`, `View.autoTranslate(_:)` (debounce 350 мс) — використовують головне вікно й попап.
- Перевірено: збірка, 74 тести. НЕ перевірено: чи з'являється значок у рядку меню, вигляд попапа, відкриття вікна/параметрів з режиму «тільки рядок меню», справжнє зникнення Dock.
- Ризик: якщо відкриті одночасно попап і головне вікно, обидва запускають `autoTranslate` → дубль виклику перекладу (результат той самий, історія зливає дублі).

### Нотатки 8.4 (2026-12-11)
- `Translator/Resources/Assets.xcassets/AppIcon.appiconset` — порожній слот (10 розмірів macOS); поки іконка стандартна.
- `scripts/set-app-icon.sh <icon.png> [appiconset]` — з одного квадратного PNG ≥1024×1024 генерує всі розміри через `sips` і записує `Contents.json`. Перевірено на тимчасовій копії (10 слотів, відхиляє неквадратні й малі), `actool` компілює заповнений набір в `AppIcon.icns`.
- Іконку в рядку меню (зараз SF Symbol `character.bubble`) замінити окремо: монохромний шаблонний ассет + `MenuBarExtra(…, image:)`.
- Release зібрано (`build/`, у .gitignore), встановлено в `/Applications` (старий бандл видалено й замінено), підпис ad-hoc дійсний. 74 тести.

### Тимчасова іконка (2026-12-11)
- Порожній слот `AppIcon` давав білу іконку в Dock. `scripts/generate-placeholder-icon.swift` малює тимчасову (градієнтний квадрат + значок `character.bubble`), `scripts/set-app-icon.sh` заповнює нею слот. Release перезібрано й перевстановлено; у бандлі є `AppIcon.icns`/`Assets.car`.
- Власну іконку користувача підставити тим самим `set-app-icon.sh` — вона замінить тимчасову.

### Крок 9: закріплення в рядку меню (2026-12-11)
- [x] 9.1 `AppDelegate`: `applicationShouldTerminateAfterLastWindowClosed = false`, вимкнено автозавершення/раптове завершення; без Dock — `windowMinimizeBehavior(.disabled)` і `defaultLaunchBehavior(.suppressed)` (старт без вікна; діє з наступного запуску).
- [x] 9.2 `LaunchAtLoginServiceProtocol` / `SMAppLaunchAtLoginService` (`SMAppService.mainApp`); стан читається з системи, не зберігається. Перемикач «Запускати при вході» в Параметрах, помилка/«потрібен дозвіл» у підписі. 81 тест.
- Не перевірено в роботі: справжній автозапуск після входу, зникнення значка після закриття вікна (до/після).

### Крок 10: переклад подвійним ⌘C (2026-12-11)
- [x] 10.1 Sandbox вимкнено (`ENABLE_APP_SANDBOX: NO`, hardened runtime лишився) — глобальні клавіші. `DoubleCopyDetector` (чиста логіка, вікно 0,5 с, третє натискання = нова пара), `DoubleCopyMonitorServiceProtocol` / `NSEventDoubleCopyMonitorService` (`NSEvent.addGlobalMonitorForEvents`, лише ⌘C без повтору; потрібен дозвіл Accessibility), налаштування `translateOnDoubleCopy` (за замовч. вимкнено), перемикач у Параметрах із запитом дозволу. 94 тести.
- [x] 10.2 Підключити: запуск монітора при старті (якщо ввімкнено й є дозвіл), після спрацювання ~0,1 с чекати буфер, підставити текст у `TranslatorViewModel.inputText`, показати головне вікно; стежити за зміною перемикача/дозволу; тест на логіку обробника.
- Тести для ключа `settings.translateOnDoubleCopy` в `UserDefaultsAppSettingsStoreTests` ще не додані (покрито лише через SettingsViewModelTests).
- Нотатки 10.2: `DoubleCopyCoordinator` (`@Observable`, створюється в `TranslatorApp.init`): стежить через `withObservationTracking` за `translateOnDoubleCopy` + `isAccessibilityTrusted`, запускає/зупиняє монітор; при `didBecomeActive` перечитує дозвіл; після спрацювання чекає 100 мс, бере текст із буфера (trim, порожнє/не-текст ігнорує), ставить у `translator.inputText`, відкриває головне вікно (`openWindow` передається через `attachDoubleCopyWindow` з вікна й з мітки MenuBarExtra), перемикає на «Переклад». 103 тести.
- ⚠️ Ad-hoc підпис: після кожного перезбирання macOS може скинути дозвіл Універсального доступу — перемкнути його вимкнути/увімкнути в Системних параметрах (стабільний підпис вирішить; потрібен Apple Developer-сертифікат).
- Не перевірено в роботі: реальне подвійне ⌘C в іншій програмі, показ вікна з режиму «тільки рядок меню».
- Підпис для Accessibility (2026-12-11): ad-hoc підпис давав `AXIsProcessTrusted() == false` навіть після дозволу (дозвіл прив'язаний до cdhash). Release для встановлення збирати з сертифікатом Apple Development (стабільна designated requirement, дозвіл переживає перезбирання):
  `xcodebuild ... -configuration Release -derivedDataPath build CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Apple Development: Serhii Zholonko (8AY84PRN66)" DEVELOPMENT_TEAM=FUF7HHD92K build`. Сертифікат дійсний до 2027-09-25. `project.yml` лишається на ad-hoc (тести).
