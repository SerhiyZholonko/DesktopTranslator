import SwiftUI

/// Source picker, swap button and target picker, shared by the main window and the menu bar popover.
struct LanguageBar: View {
    @Bindable var viewModel: TranslatorViewModel

    var body: some View {
        HStack(spacing: 12) {
            LanguagePicker(
                title: "From",
                languages: viewModel.languages,
                autoLabel: sourceAutoLabel,
                selection: $viewModel.sourceLanguage
            )
            Button {
                viewModel.swapLanguages()
            } label: {
                Image(systemName: "arrow.left.arrow.right")
            }
            .help("Swap languages (⇧⌘S)")
            .disabled(viewModel.sourceLanguage == nil && viewModel.detectedLanguage == nil)
            LanguagePicker(
                title: "To",
                languages: viewModel.languages,
                selection: $viewModel.targetLanguage
            )
        }
    }

    private var sourceAutoLabel: LocalizedStringKey {
        if let detected = viewModel.detectedLanguage {
            return "Detected: \(detected.displayName)"
        }
        return "Detect language"
    }
}
