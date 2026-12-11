import AppKit
import SwiftUI

/// Compact translator shown in the menu bar popover. It shares its state with the main window.
struct MenuBarTranslatorView: View {
    @Bindable var viewModel: TranslatorViewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            LanguageBar(viewModel: viewModel)
            TextEditor(text: $viewModel.inputText)
                .scrollContentBackground(.hidden)
                .padding(6)
                .frame(height: 84)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))
                .overlay(alignment: .topTrailing) { clearButton }
            resultSection
            Divider()
            footer
        }
        .padding(12)
        .frame(width: 420)
        .task { await viewModel.loadLanguages() }
        .onAppear { viewModel.refreshCurrentRecord() }
        .autoTranslate(viewModel)
    }

    // MARK: - Clear
    @ViewBuilder
    private var clearButton: some View {
        if !viewModel.inputText.isEmpty {
            Button(action: viewModel.clear) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Clear")
            .padding(6)
        }
    }

    // MARK: - Result
    @ViewBuilder
    private var resultSection: some View {
        if let result = viewModel.result {
            // A bare ScrollView collapses to zero height in the popover, so short text is shown as is
            // and only text taller than the limit scrolls.
            ViewThatFits(in: .vertical) {
                resultText(result)
                ScrollView { resultText(result) }
            }
            .frame(maxHeight: 160)
            resultActions(for: result)
        } else if viewModel.isLoading {
            ProgressView().controlSize(.small)
        }
        if let message = viewModel.errorMessage {
            Text(message).font(.caption).foregroundStyle(.orange)
            if viewModel.needsLanguageDownload {
                Button("Open Translator to download languages", action: openApp)
            }
        }
    }

    private func resultText(_ result: TranslationResult) -> some View {
        Text(result.translatedText)
            .font(.body)
            .foregroundStyle(.primary)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func resultActions(for result: TranslationResult) -> some View {
        HStack {
            Spacer()
            Button(
                viewModel.isSpeaking ? LocalizedStringKey("Stop Reading") : LocalizedStringKey("Read Aloud"),
                systemImage: viewModel.isSpeaking ? "stop.fill" : "speaker.wave.2"
            ) {
                Task { await viewModel.toggleSpeech() }
            }
            Button(
                viewModel.isFavorite
                    ? LocalizedStringKey("Remove from Favorites")
                    : LocalizedStringKey("Add to Favorites"),
                systemImage: viewModel.isFavorite ? "star.fill" : "star",
                action: viewModel.toggleFavorite
            )
            .foregroundStyle(viewModel.isFavorite ? Color.yellow : Color.primary)
            .disabled(viewModel.currentRecord == nil)
            Button("Copy", systemImage: "doc.on.doc") {
                NSPasteboard.general.copy(result.translatedText)
            }
        }
        .labelStyle(.iconOnly)
    }

    // MARK: - Footer
    private var footer: some View {
        HStack {
            Button("Open Translator", action: openApp)
            Spacer()
            SettingsLink { Text("Settings…") }
                .simultaneousGesture(TapGesture().onEnded { NSApplication.shared.activate() })
            Button("Quit") { NSApplication.shared.terminate(nil) }
        }
    }

    private func openApp() {
        openWindow(id: "main")
        NSApplication.shared.activate()
    }
}
