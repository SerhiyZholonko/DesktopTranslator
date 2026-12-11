import SwiftUI

@main
struct TranslatorApp: App {
    @State private var selection: SidebarSection? = .translate
    @State private var translator = TranslatorViewModel()
    @State private var history = HistoryViewModel()

    var body: some Scene {
        // A single window: menu commands act on one shared translator state.
        Window("Translator", id: "main") {
            ContentView(selection: $selection, translator: translator, history: history)
        }
        .defaultSize(width: 900, height: 600)
        .commands {
            TranslatorCommands(translator: translator, selection: $selection)
        }
    }
}
