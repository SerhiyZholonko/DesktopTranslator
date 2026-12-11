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
| Історія / Вибране | `Features/History/HistoryView.swift` | `Features/History/HistoryViewModel.swift` |

## Services & Stores

All registered in `Translator/Core/DI/Container+Registration.swift`.

| Name | Key Detail |
|------|-----------|
| `TranslationHistoryStoreProtocol` / `UserDefaultsTranslationHistoryStore` | Зберігає `[TranslationRecord]` як JSON у UserDefaults |
| `TranslationHistoryServiceProtocol` / `TranslationHistoryService` | `@MainActor`; запис результату (через `TranslationHistoryMerger`), вибране, видалення, очищення (вибране лишається) |
| `SpeechServiceProtocol` / `AVSpeechService` | `@MainActor` singleton; озвучення перекладу, async `speak` (завершується при кінці/зупинці) |
| `TranslationServiceProtocol` / `AppleTranslationService` | Переклад через `Translation`, автовизначення мови (`NaturalLanguage`), перевірка наявності мовних пакетів. Singleton у DI |

## UserDefaults Keys

| Key | Type | Purpose |
|-----|------|---------|
| `translationHistory.v1` | Data (JSON `[TranslationRecord]`) | Історія та вибране |

## Hotkeys (`App/TranslatorCommands.swift`)

⇧⌘S обмін мов · ⇧⌘C копіювати · ⇧⌘R озвучити · ⌘D вибране · ⇧⌘⌫ очистити · ⌘1/2/3 розділи.
Застосунок має одне вікно (`Window`), стан VM-ів живе в `TranslatorApp`.

## Localization

en (базова) + uk у `Translator/Resources/Localizable.xcstrings` (ключ = англійський рядок). SwiftUI-літерали локалізуються автоматично; рядки типу `String` — через `String(localized:)`; тернарні заголовки — `LocalizedStringKey("…")`. Нові рядки додавати в каталог із перекладом uk. Перевірка: `open -n Translator.app --args -AppleLanguages "(uk)"`.

## Planned

- Іконка, менюбар-віджет, режим розмови
