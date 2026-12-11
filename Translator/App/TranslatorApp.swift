import SwiftUI

@main
struct TranslatorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var selection: SidebarSection? = .translate
    @State private var translator = TranslatorViewModel()
    @State private var history = HistoryViewModel()
    @State private var settings = SettingsViewModel()

    var body: some Scene {
        // A single window: menu commands act on one shared translator state.
        Window("Translator", id: "main") {
            ContentView(selection: $selection, translator: translator, history: history)
                .windowMinimizeBehavior(settings.showInDock ? .enabled : .disabled)
        }
        .defaultSize(width: 900, height: 600)
        // Menu-bar-only mode: launch without a window, and no minimizing (there is no Dock to minimize into).
        .defaultLaunchBehavior(settings.showInDock ? .automatic : .suppressed)
        .commands {
            TranslatorCommands(translator: translator, selection: $selection)
        }

        MenuBarExtra(
            "Translator",
            systemImage: "character.bubble",
            isInserted: Binding(
                get: { settings.showInMenuBar },
                set: { settings.setShowInMenuBar($0) }
            )
        ) {
            MenuBarTranslatorView(viewModel: translator)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(viewModel: settings)
        }
    }
}
