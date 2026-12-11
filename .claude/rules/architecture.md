# Architecture (Translator)

Дотримуємось `~/.claude/rules/ios-architecture.md` (MVVM + Factory DI, `@Observable`, протокол перед реалізацією).

Відмінності цього проєкту:
- Платформа macOS 26 (не iOS); `NavigationSplitView` із сайдбаром замість TabView.
- Структура: `App/`, `Core/{DI,Models,Extensions,Components}`, `Features/<Name>/`, `Models/`, `Services/`, `Stores/`.
- Переклад: `Translation` framework; `TranslationSession` ізолюємо за `TranslationServiceProtocol`, щоб ViewModel тестувався з моком.
- Проєкт генерується XcodeGen: нові файли в існуючих папках підхоплюються після `xcodegen generate`.
