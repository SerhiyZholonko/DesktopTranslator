import AppKit
import SwiftUI
import Translation

struct TranslatorView: View {
    @Bindable var viewModel: TranslatorViewModel
    @State private var downloadConfiguration: TranslationSession.Configuration?

    var body: some View {
        VStack(spacing: 0) {
            languageBar
            Divider()
            HStack(spacing: 0) {
                InputPane(text: $viewModel.inputText, onClear: viewModel.clear)
                Divider()
                ResultPane(
                    result: viewModel.result,
                    isLoading: viewModel.isLoading,
                    errorMessage: viewModel.errorMessage,
                    needsDownload: viewModel.needsLanguageDownload,
                    isFavorite: viewModel.isFavorite,
                    canFavorite: viewModel.currentRecord != nil,
                    isSpeaking: viewModel.isSpeaking,
                    onDownload: requestDownload,
                    onToggleFavorite: viewModel.toggleFavorite,
                    onToggleSpeech: { Task { await viewModel.toggleSpeech() } }
                )
            }
        }
        .frame(minWidth: 560, minHeight: 420)
        .task { await viewModel.loadLanguages() }
        .onAppear { viewModel.refreshCurrentRecord() }
        .task(id: trigger) {
            do { try await Task.sleep(for: .milliseconds(350)) } catch { return }
            await viewModel.translate()
        }
        .translationTask(downloadConfiguration) { @Sendable session in
            let outcome: DownloadOutcome
            do {
                try await session.prepareTranslation()
                outcome = .completed
            } catch is CancellationError {
                outcome = .cancelled
            } catch {
                outcome = .failed(error.localizedDescription)
            }
            await finishDownload(outcome)
        }
    }

    // MARK: - Language bar
    private var languageBar: some View {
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
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }

    private var sourceAutoLabel: LocalizedStringKey {
        if let detected = viewModel.detectedLanguage {
            return "Detected: \(detected.displayName)"
        }
        return "Detect language"
    }

    // MARK: - Auto-translate trigger
    private struct Trigger: Hashable {
        let text: String
        let sourceID: String?
        let targetID: String?
    }

    private var trigger: Trigger {
        Trigger(
            text: viewModel.inputText,
            sourceID: viewModel.sourceLanguage?.id,
            targetID: viewModel.targetLanguage?.id
        )
    }

    // MARK: - Language download
    private func requestDownload() {
        guard let target = viewModel.targetLanguage else { return }
        let source = viewModel.sourceLanguage ?? viewModel.detectedLanguage
        downloadConfiguration = TranslationSession.Configuration(source: source?.language, target: target.language)
    }

    private enum DownloadOutcome: Sendable {
        case completed
        case cancelled
        case failed(String)
    }

    private func finishDownload(_ outcome: DownloadOutcome) async {
        downloadConfiguration = nil
        switch outcome {
        case .completed:
            await viewModel.translate()
        case .cancelled:
            break
        case .failed(let message):
            viewModel.errorMessage = message
        }
    }
}

// MARK: - Input pane
private struct InputPane: View {
    @Binding var text: String
    let onClear: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .font(.title3)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                if text.isEmpty {
                    Text("Enter text")
                        .font(.title3)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
            }
            HStack {
                Text("\(text.count) characters")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Clear", systemImage: "xmark.circle.fill", action: onClear)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .help("Clear")
                    .opacity(text.isEmpty ? 0 : 1)
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Result pane
private struct ResultPane: View {
    let result: TranslationResult?
    let isLoading: Bool
    let errorMessage: String?
    let needsDownload: Bool
    let isFavorite: Bool
    let canFavorite: Bool
    let isSpeaking: Bool
    let onDownload: () -> Void
    let onToggleFavorite: () -> Void
    let onToggleSpeech: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                if let result {
                    ScrollView {
                        Text(result.translatedText)
                            .font(.title3)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                    }
                } else if isLoading {
                    ProgressView().controlSize(.small).padding(16)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            if let errorMessage {
                errorBanner(errorMessage)
            }
            HStack {
                Spacer()
                Button(
                    isSpeaking ? LocalizedStringKey("Stop Reading") : LocalizedStringKey("Read Aloud"),
                    systemImage: isSpeaking ? "stop.fill" : "speaker.wave.2",
                    action: onToggleSpeech
                )
                .labelStyle(.iconOnly)
                .help(isSpeaking
                      ? LocalizedStringKey("Stop reading")
                      : LocalizedStringKey("Read the translation aloud (⇧⌘R)"))
                .disabled(result == nil)
                Button(
                    isFavorite ? LocalizedStringKey("Remove from Favorites") : LocalizedStringKey("Add to Favorites"),
                    systemImage: isFavorite ? "star.fill" : "star",
                    action: onToggleFavorite
                )
                .labelStyle(.iconOnly)
                .foregroundStyle(isFavorite ? Color.yellow : Color.primary)
                .help(isFavorite
                      ? LocalizedStringKey("Remove from favorites (⌘D)")
                      : LocalizedStringKey("Add to favorites (⌘D)"))
                .disabled(!canFavorite)
                Button("Copy", systemImage: "doc.on.doc") {
                    guard let result else { return }
                    NSPasteboard.general.copy(result.translatedText)
                }
                .help("Copy translation (⇧⌘C)")
                .disabled(result == nil)
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background.secondary)
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            Text(message).font(.callout)
            Spacer()
            if needsDownload {
                Button("Download languages", action: onDownload)
            }
        }
        .padding(12)
        .background(.orange.opacity(0.12))
    }
}

#Preview {
    TranslatorView(viewModel: TranslatorViewModel())
}
