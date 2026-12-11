import SwiftUI

@main
struct TranslatorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var selection: SidebarSection? = .translate
    @State private var translator: TranslatorViewModel
    @State private var history = HistoryViewModel()
    @State private var settings: SettingsViewModel
    @State private var doubleCopy: DoubleCopyCoordinator
    @State private var hover: HoverTranslationCoordinator

    init() {
        let translator = TranslatorViewModel()
        let settings = SettingsViewModel()
        let doubleCopy = DoubleCopyCoordinator { translator.inputText = $0 }
        doubleCopy.observe(settings)
        let hover = HoverTranslationCoordinator(
            targetLanguage: {
                if translator.targetLanguage == nil { await translator.loadLanguages() }
                return translator.targetLanguage
            },
            sourceLanguage: { translator.sourceLanguage }
        )
        hover.observe(settings)
        _hover = State(initialValue: hover)
        _translator = State(initialValue: translator)
        _settings = State(initialValue: settings)
        _doubleCopy = State(initialValue: doubleCopy)
    }

    var body: some Scene {
        // A single window: menu commands act on one shared translator state.
        Window("Translator", id: "main") {
            ContentView(selection: $selection, translator: translator, history: history)
                .windowMinimizeBehavior(settings.showInDock ? .enabled : .disabled)
                .attachDoubleCopyWindow(to: doubleCopy)
                .onChange(of: doubleCopy.requestCount) { selection = .translate }
        }
        .defaultSize(width: 900, height: 600)
        // Menu-bar-only mode: launch without a window, and no minimizing (there is no Dock to minimize into).
        .defaultLaunchBehavior(settings.showInDock ? .automatic : .suppressed)
        .commands {
            TranslatorCommands(translator: translator, selection: $selection)
        }

        MenuBarExtra(
            isInserted: Binding(
                get: { settings.showInMenuBar },
                set: { settings.setShowInMenuBar($0) }
            )
        ) {
            MenuBarTranslatorView(viewModel: translator)
        } label: {
            Label("Translator", systemImage: "character.bubble")
                .attachDoubleCopyWindow(to: doubleCopy)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(viewModel: settings)
        }
    }
}
