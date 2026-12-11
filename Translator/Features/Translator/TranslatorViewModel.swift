import Factory
import Foundation

@MainActor
@Observable
final class TranslatorViewModel {
    // MARK: - Public State
    var inputText = ""
    var sourceLanguage: TranslationLanguage? {
        didSet { saveLanguagePreferences() }
    }
    var targetLanguage: TranslationLanguage? {
        didSet { saveLanguagePreferences() }
    }
    var errorMessage: String?
    private(set) var result: TranslationResult?
    private(set) var languages: [TranslationLanguage] = []
    private(set) var detectedLanguage: TranslationLanguage?
    private(set) var isLoading = false
    private(set) var needsLanguageDownload = false
    /// History entry of the current result; `nil` when there is no result or it could not be saved.
    private(set) var currentRecord: TranslationRecord?
    private(set) var isSpeaking = false

    var isFavorite: Bool { currentRecord?.isFavorite ?? false }

    // MARK: - Dependencies
    @ObservationIgnored @Injected(\.translationService) private var service
    @ObservationIgnored @Injected(\.translationHistoryService) private var history
    @ObservationIgnored @Injected(\.speechService) private var speech
    @ObservationIgnored @Injected(\.languagePreferencesStore) private var preferences

    // MARK: - Private
    @ObservationIgnored private var requestID = 0
    @ObservationIgnored private var isRestoringLanguages = false

    // MARK: - Actions
    func loadLanguages() async {
        guard languages.isEmpty else { return }
        languages = await service.supportedLanguages()
        restoreLanguages()
    }

    /// Restores the saved choice; on the first launch the source is English (detecting a single word is
    /// unreliable) and the target is the system language. Restoring does not write back.
    private func restoreLanguages() {
        isRestoringLanguages = true
        defer { isRestoringLanguages = false }
        let saved = preferences.load()

        if targetLanguage == nil {
            let systemID = Locale.current.language.minimalIdentifier
            targetLanguage = saved.targetID.flatMap { id in languages.first { $0.id == id } }
                ?? languages.first { $0.id == systemID }
                ?? languages.first
        }
        if sourceLanguage == nil {
            switch saved.source {
            case .automatic: break
            case .language(let id): sourceLanguage = languages.first { $0.id == id }
            case .unset: sourceLanguage = languages.first { $0.id == "en" }
            }
        }
        if sourceLanguage?.id == targetLanguage?.id {
            sourceLanguage = nil
        }
    }

    private func saveLanguagePreferences() {
        guard !isRestoringLanguages else { return }
        preferences.save(LanguagePreferences(
            source: sourceLanguage.map { .language($0.id) } ?? .automatic,
            targetID: targetLanguage?.id
        ))
    }

    func translate() async {
        requestID += 1
        let currentID = requestID
        speech.stop()
        errorMessage = nil
        needsLanguageDownload = false

        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            clearResult()
            detectedLanguage = nil
            isLoading = false
            return
        }
        guard let target = targetLanguage else { return }

        if sourceLanguage == nil {
            detectedLanguage = service.detectLanguage(of: trimmed)
        }
        isLoading = true
        defer {
            if currentID == requestID { isLoading = false }
        }

        do {
            let translation = try await service.translate(trimmed, from: sourceLanguage, to: target)
            guard currentID == requestID else { return }
            result = translation
            detectedLanguage = sourceLanguage == nil ? translation.sourceLanguage : nil
            saveToHistory(translation)
        } catch is CancellationError {
            return
        } catch {
            guard currentID == requestID else { return }
            clearResult()
            errorMessage = error.localizedDescription
            if let appError = error as? AppError, case .languageNotInstalled = appError {
                needsLanguageDownload = true
            }
        }
    }

    /// Swaps source and target. The current translation becomes the new input; call `translate()` afterwards.
    func swapLanguages() {
        guard let newTarget = sourceLanguage ?? detectedLanguage, let newSource = targetLanguage else { return }
        if let result {
            inputText = result.translatedText
        }
        sourceLanguage = newSource
        targetLanguage = newTarget
        clearResult()
        detectedLanguage = nil
        errorMessage = nil
        needsLanguageDownload = false
    }

    /// Loads a saved record into the editor; auto-translate in the view then re-runs it.
    func apply(_ record: TranslationRecord) {
        requestID += 1
        sourceLanguage = record.sourceLanguage
        targetLanguage = record.targetLanguage
        inputText = record.sourceText
        clearResult()
        detectedLanguage = nil
        errorMessage = nil
        needsLanguageDownload = false
        isLoading = false
    }

    func clear() {
        requestID += 1
        inputText = ""
        clearResult()
        detectedLanguage = nil
        errorMessage = nil
        needsLanguageDownload = false
        isLoading = false
    }

    /// Reads the translation aloud; calling it again while speaking stops the speech.
    func toggleSpeech() async {
        if isSpeaking {
            speech.stop()
            return
        }
        guard let result else { return }
        isSpeaking = true
        defer { isSpeaking = false }
        do {
            try await speech.speak(result.translatedText, language: result.targetLanguage)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func toggleFavorite() {
        guard let record = currentRecord else { return }
        do {
            try history.setFavorite(!record.isFavorite, for: record.id)
            currentRecord?.isFavorite.toggle()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Re-reads the current entry, since it may have been starred or deleted in the History screen.
    func refreshCurrentRecord() {
        guard let id = currentRecord?.id else { return }
        do {
            currentRecord = try history.allRecords().first { $0.id == id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Private
    private func clearResult() {
        result = nil
        currentRecord = nil
    }

    /// A history failure must not hide a successful translation: keep the result and report the problem.
    private func saveToHistory(_ translation: TranslationResult) {
        do {
            currentRecord = try history.record(translation)
        } catch {
            currentRecord = nil
            errorMessage = String(localized: "Could not save to history: \(error.localizedDescription)")
        }
    }
}
