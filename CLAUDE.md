# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

> Загальний iOS-стандарт (MVVM + Factory DI, code style, testing) — у `~/.claude/CLAUDE.md` і `~/.claude/rules/ios-*.md`.
> Цей файл містить лише специфіку застосунку. **Платформа тут macOS 26, не iOS.**

## Project Info

- **App:** Translator — нативний перекладач для macOS (аналог Apple Translate з iPhone) на фреймворку `Translation`
- **Bundle ID:** com.serhii.Translator
- **Dependencies:** Factory DI (SPM)
- **Project generation:** XcodeGen (`project.yml`). Після зміни структури — `xcodegen generate`.

## Build Commands

```bash
xcodegen generate
xcodebuild -project Translator.xcodeproj -scheme Translator -destination 'platform=macOS' build
xcodebuild test -project Translator.xcodeproj -scheme Translator -destination 'platform=macOS'
xcodebuild test -project Translator.xcodeproj -scheme Translator -destination 'platform=macOS' -only-testing:TranslatorTests/SomeTests
```

## App Structure

Сайдбар: Переклад / Історія / Вибране.

| Screen | View | ViewModel |
|--------|------|-----------|
| Переклад | `Features/Translator/TranslatorView.swift` | `Features/Translator/TranslatorViewModel.swift` |
| Рядок меню (попап) | `Features/MenuBar/MenuBarTranslatorView.swift` | спільний `TranslatorViewModel` |
| Параметри | `Features/Settings/SettingsView.swift` | `SettingsViewModel.swift` |
| Історія / Вибране | `Features/History/HistoryView.swift` | `Features/History/HistoryViewModel.swift` |

## Services & Stores

All registered in `Translator/Core/DI/Container+Registration.swift`.

| Name | Key Detail |
|------|-----------|
| `TranslationHistoryStoreProtocol` / `UserDefaultsTranslationHistoryStore` | Зберігає `[TranslationRecord]` як JSON у UserDefaults |
| `TranslationHistoryServiceProtocol` / `TranslationHistoryService` | `@MainActor`; запис результату (через `TranslationHistoryMerger`), вибране, видалення, очищення (вибране лишається) |
| `AppSettingsStoreProtocol` / `UserDefaultsAppSettingsStore` | Налаштування «показувати в рядку меню / Dock»; `load()` скидає невалідну комбінацію (обидва вимкнені) |
| `DockVisibilityServiceProtocol` / `AppKitDockVisibilityService` | `@MainActor` singleton; `setVisible(_:)` перемикає `.regular/.accessory` |
| `LaunchAtLoginServiceProtocol` / `SMAppLaunchAtLoginService` | `SMAppService.mainApp`; стан завжди читається з системи (не в UserDefaults) |
| `DoubleCopyMonitorServiceProtocol` / `NSEventDoubleCopyMonitorService` | `@MainActor` singleton; глобальний монітор ⌘C двічі (`DoubleCopyDetector`), потрібен дозвіл Accessibility; sandbox вимкнено |
| `ScreenTextReaderProtocol` / `ScreenCaptureTextReader` | ScreenCaptureKit + Vision OCR; абзац або слово під точкою через `TextRegionGrouper` (`ScreenTextScope`); потрібен дозвіл «Запис екрана» |
| `OptionHoldMonitorServiceProtocol` / `NSEventOptionHoldMonitorService` | `@MainActor` singleton; глобальний монітор «Option сам» (`OptionHoldTracker`), клавіші/кліки/рух миші; потрібен Accessibility |
| `HoverPanelPresenterProtocol` / `NSPanelHoverPresenter` | `@MainActor` singleton; плаваюча NSPanel без фокусу з перекладом біля курсора |
| `SpeechServiceProtocol` / `AVSpeechService` | `@MainActor` singleton; озвучення перекладу, async `speak` (завершується при кінці/зупинці) |
| `TranslationServiceProtocol` / `AppleTranslationService` | Переклад через `Translation`, автовизначення мови (`NaturalLanguage`), перевірка наявності мовних пакетів. Singleton у DI |

## UserDefaults Keys

| Key | Type | Purpose |
|-----|------|---------|
| `settings.showInMenuBar` | Bool (default true) | Показувати значок у рядку меню |
| `settings.showInDock` | Bool (default true) | Показувати значок у Dock |
| `settings.translateOnDoubleCopy` | Bool (default false) | Переклад подвійним ⌘C |
| `settings.translateOnHover` | Bool (default false) | Утримання ⌥ — абзац під курсором, подвійне натискання ⌥ — слово |
| `translator.sourceLanguage` | String (`auto` або код мови; немає = перший запуск → англійська) | Остання мова-джерело |
| `translator.targetLanguage` | String | Остання цільова мова |
| `translationHistory.v1` | Data (JSON `[TranslationRecord]`) | Історія та вибране |

## Hotkeys (`App/TranslatorCommands.swift`)

⇧⌘S обмін мов · ⇧⌘C копіювати · ⇧⌘R озвучити · ⌘D вибране · ⇧⌘⌫ очистити · ⌘1/2/3 розділи.
Закриття вікна не завершує застосунок (`AppDelegate`); вихід — ⌘Q або «Вийти» в попапі. Застосунок має одне вікно (`Window`), стан VM-ів живе в `TranslatorApp`.

## Localization

en (базова) + uk у `Translator/Resources/Localizable.xcstrings` (ключ = англійський рядок). SwiftUI-літерали локалізуються автоматично; рядки типу `String` — через `String(localized:)`; тернарні заголовки — `LocalizedStringKey("…")`. Нові рядки додавати в каталог із перекладом uk. Перевірка: `open -n Translator.app --args -AppleLanguages "(uk)"`.

## Install / app icon

```bash
xcodebuild -project Translator.xcodeproj -scheme Translator -configuration Release -destination 'platform=macOS' -derivedDataPath build build
# Install build is signed with the Apple Development cert (stable Accessibility grant): add
#   CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Apple Development: Serhii Zholonko (8AY84PRN66)" DEVELOPMENT_TEAM=FUF7HHD92K
rm -rf /Applications/Translator.app && cp -R build/Build/Products/Release/Translator.app /Applications/
scripts/set-app-icon.sh path/to/icon-1024.png   # fill AppIcon from one square PNG (>=1024)
swift scripts/generate-placeholder-icon.swift out.png   # temporary icon; the current AppIcon is this placeholder
```

## Planned

- Власна монохромна іконка для рядка меню, режим розмови, глобальна гаряча клавіша
