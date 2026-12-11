import AppKit
import SwiftUI

/// Menu bar commands. They act on the shared view model and are only enabled on the Translate screen.
struct TranslatorCommands: Commands {
    let translator: TranslatorViewModel
    @Binding var selection: SidebarSection?

    private var isTranslating: Bool { selection == .translate }

    var body: some Commands {
        CommandMenu("Translation") {
            Button("Swap Languages") { translator.swapLanguages() }
                .keyboardShortcut("s", modifiers: [.command, .shift])
                .disabled(!isTranslating || (translator.sourceLanguage == nil && translator.detectedLanguage == nil))

            Button("Copy Translation") {
                if let text = translator.result?.translatedText {
                    NSPasteboard.general.copy(text)
                }
            }
            .keyboardShortcut("c", modifiers: [.command, .shift])
            .disabled(!isTranslating || translator.result == nil)

            Button(translator.isSpeaking ? LocalizedStringKey("Stop Reading") : LocalizedStringKey("Read Aloud")) {
                Task { await translator.toggleSpeech() }
            }
            .keyboardShortcut("r", modifiers: [.command, .shift])
            .disabled(!isTranslating || (translator.result == nil && !translator.isSpeaking))

            Button(
                translator.isFavorite
                    ? LocalizedStringKey("Remove from Favorites")
                    : LocalizedStringKey("Add to Favorites")
            ) {
                translator.toggleFavorite()
            }
            .keyboardShortcut("d", modifiers: .command)
            .disabled(!isTranslating || translator.currentRecord == nil)

            Divider()

            Button("Clear Text") { translator.clear() }
                .keyboardShortcut(.delete, modifiers: [.command, .shift])
                .disabled(!isTranslating || translator.inputText.isEmpty)
        }

        CommandGroup(after: .sidebar) {
            ForEach(Array(SidebarSection.allCases.enumerated()), id: \.element) { index, section in
                Button(section.title) { selection = section }
                    .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
            }
        }
    }
}
