import Factory
import Foundation
import Testing
@testable import Translator

extension ContainerDependentTests {
    @MainActor
    private final class LoadingRecorder {
        var values: [Bool] = []
    }

    @MainActor
    @Suite("Translator ViewModel", .serialized)
    struct TranslatorViewModelTests {

        // MARK: - Setup
        let mockService: MockTranslationService
        let historyStore: MockTranslationHistoryStore
        let speech: MockSpeechService
        let sut: TranslatorViewModel

        init() {
            Container.shared.reset()
            let mock = MockTranslationService()
            let store = MockTranslationHistoryStore()
            let speechMock = MockSpeechService()
            Container.shared.translationService.register { mock }
            Container.shared.translationHistoryStore.register { store }
            Container.shared.speechService.register { speechMock }
            mockService = mock
            historyStore = store
            speech = speechMock
            sut = TranslatorViewModel()
        }

        // MARK: - Languages

        @Test("loads languages and picks a target")
        func loadsLanguagesAndPicksTarget() async {
            await sut.loadLanguages()

            #expect(sut.languages.count == 3)
            let target = sut.targetLanguage
            #expect(target != nil)
            #expect(target.map(sut.languages.contains) == true)
        }

        // MARK: - Translate

        @Test("translates text successfully")
        func translatesSuccessfully() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "  Hello  "

            await sut.translate()

            #expect(sut.result?.translatedText == "translated: Hello")
            #expect(sut.detectedLanguage == .fixture("en"))
            #expect(sut.isLoading == false)
            #expect(sut.errorMessage == nil)
        }

        @Test("empty input clears result without calling the service")
        func emptyInputClearsResult() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            await sut.translate()

            sut.inputText = "   \n"
            await sut.translate()

            #expect(sut.result == nil)
            #expect(sut.errorMessage == nil)
            #expect(sut.isLoading == false)
            #expect(mockService.translateCallCount == 1)
        }

        @Test("shows error when the service fails")
        func showsErrorOnFailure() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            mockService.errorToThrow = AppError.unsupportedLanguagePair

            await sut.translate()

            #expect(sut.result == nil)
            #expect(sut.errorMessage == AppError.unsupportedLanguagePair.errorDescription)
            #expect(sut.needsLanguageDownload == false)
            #expect(sut.isLoading == false)
        }

        @Test("flags a missing language pack")
        func flagsMissingLanguagePack() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            mockService.errorToThrow = AppError.languageNotInstalled("English → Ukrainian")

            await sut.translate()

            #expect(sut.needsLanguageDownload == true)
            #expect(sut.errorMessage != nil)
        }

        @Test("keeps the detected language when the pack is missing")
        func keepsDetectedLanguageWhenPackMissing() async {
            await sut.loadLanguages()
            sut.sourceLanguage = nil
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            mockService.errorToThrow = AppError.languageNotInstalled("English → Ukrainian")

            await sut.translate()

            #expect(sut.detectedLanguage == .fixture("en"))
            #expect(sut.needsLanguageDownload == true)
        }

        @Test("cancellation does not show an error")
        func cancellationIsSilent() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            mockService.errorToThrow = CancellationError()

            await sut.translate()

            #expect(sut.errorMessage == nil)
            #expect(sut.isLoading == false)
        }

        @Test("isLoading is true while translating and false after")
        func loadingToggles() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            let recorder = LoadingRecorder()
            mockService.onTranslate = { [sut, recorder] in recorder.values.append(sut.isLoading) }

            await sut.translate()

            #expect(recorder.values == [true])
            #expect(sut.isLoading == false)
        }

        // MARK: - Swap & clear

        @Test("swap exchanges languages and moves the translation to the input")
        func swapExchangesLanguages() async {
            await sut.loadLanguages()
            sut.sourceLanguage = .fixture("en")
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            await sut.translate()

            sut.swapLanguages()

            #expect(sut.sourceLanguage == .fixture("uk"))
            #expect(sut.targetLanguage == .fixture("en"))
            #expect(sut.inputText == "translated: Hello")
            #expect(sut.result == nil)
        }

        @Test("swap with auto-detect uses the detected language")
        func swapUsesDetectedLanguage() async {
            await sut.loadLanguages()
            sut.sourceLanguage = nil
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            await sut.translate()

            sut.swapLanguages()

            #expect(sut.sourceLanguage == .fixture("uk"))
            #expect(sut.targetLanguage == .fixture("en"))
        }

        @Test("swap without a known source does nothing")
        func swapWithoutSourceDoesNothing() async {
            await sut.loadLanguages()
            sut.sourceLanguage = nil
            sut.targetLanguage = .fixture("uk")

            sut.swapLanguages()

            #expect(sut.sourceLanguage == nil)
            #expect(sut.targetLanguage == .fixture("uk"))
        }

        @Test("apply loads a saved record into the editor")
        func applyLoadsRecord() async {
            await sut.loadLanguages()
            sut.inputText = "old"
            await sut.translate()

            sut.apply(.fixture(source: "Bye", from: "en", to: "de"))

            #expect(sut.inputText == "Bye")
            #expect(sut.sourceLanguage == .fixture("en"))
            #expect(sut.targetLanguage == .fixture("de"))
            #expect(sut.result == nil)
            #expect(sut.errorMessage == nil)
        }

        // MARK: - Speech

        private func translateHello() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            await sut.translate()
        }

        @Test("speaks the translation in the target language")
        func speaksTranslation() async {
            await translateHello()

            await sut.toggleSpeech()

            #expect(speech.spokenTexts == ["translated: Hello"])
            #expect(speech.spokenLanguages == [.fixture("uk")])
            #expect(sut.isSpeaking == false)
            #expect(sut.errorMessage == nil)
        }

        @Test("isSpeaking is true while speaking")
        func isSpeakingDuringSpeech() async {
            await translateHello()
            let recorder = LoadingRecorder()
            speech.onSpeak = { [sut, recorder] in recorder.values.append(sut.isSpeaking) }

            await sut.toggleSpeech()

            #expect(recorder.values == [true])
            #expect(sut.isSpeaking == false)
        }

        @Test("nothing is spoken without a result")
        func noSpeechWithoutResult() async {
            await sut.toggleSpeech()

            #expect(speech.spokenTexts.isEmpty)
            #expect(sut.isSpeaking == false)
        }

        @Test("shows an error when no voice is available")
        func speechErrorIsShown() async {
            await translateHello()
            speech.errorToThrow = AppError.speechUnavailable("Ukrainian")

            await sut.toggleSpeech()

            #expect(sut.errorMessage == AppError.speechUnavailable("Ukrainian").errorDescription)
            #expect(sut.isSpeaking == false)
        }

        @Test("toggling during speech stops it")
        func togglingStopsSpeech() async {
            await translateHello()
            let stopsBefore = speech.stopCallCount
            speech.holdsUntilStopped = true

            let speaking = Task { await sut.toggleSpeech() }
            while !speech.isWaiting { await Task.yield() }
            #expect(sut.isSpeaking)

            await sut.toggleSpeech()
            await speaking.value

            #expect(sut.isSpeaking == false)
            #expect(speech.stopCallCount == stopsBefore + 1)
        }

        @Test("a new translation stops ongoing speech")
        func translatingStopsSpeech() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"

            await sut.translate()

            #expect(speech.stopCallCount == 1)
        }

        // MARK: - History

        @Test("saves a successful translation to history")
        func savesToHistory() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"

            await sut.translate()

            #expect(historyStore.records.count == 1)
            #expect(historyStore.records.first?.sourceText == "Hello")
            #expect(sut.currentRecord?.id == historyStore.records.first?.id)
        }

        @Test("does not save empty input or failures")
        func doesNotSaveEmptyOrFailed() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")

            sut.inputText = "  "
            await sut.translate()
            sut.inputText = "Hello"
            mockService.errorToThrow = AppError.unsupportedLanguagePair
            await sut.translate()

            #expect(historyStore.records.isEmpty)
            #expect(sut.currentRecord == nil)
        }

        @Test("typing that extends the last entry updates it instead of adding another")
        func typingMergesEntries() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")

            sut.inputText = "Hel"
            await sut.translate()
            sut.inputText = "Hello"
            await sut.translate()

            #expect(historyStore.records.count == 1)
            #expect(historyStore.records.first?.sourceText == "Hello")
        }

        @Test("a history failure keeps the translation and reports the problem")
        func historyFailureKeepsResult() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            historyStore.saveError = AppError.unknown("disk")

            await sut.translate()

            #expect(sut.result?.translatedText == "translated: Hello")
            #expect(sut.currentRecord == nil)
            #expect(sut.errorMessage?.contains("disk") == true)
        }

        @Test("toggles the favorite and persists it")
        func togglesFavorite() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            await sut.translate()

            sut.toggleFavorite()
            #expect(sut.isFavorite)
            #expect(historyStore.records.first?.isFavorite == true)

            sut.toggleFavorite()
            #expect(sut.isFavorite == false)
            #expect(historyStore.records.first?.isFavorite == false)
        }

        @Test("favorite without a result does nothing")
        func favoriteWithoutResult() {
            sut.toggleFavorite()

            #expect(sut.isFavorite == false)
            #expect(historyStore.saveCallCount == 0)
        }

        @Test("refresh picks up a favorite set elsewhere")
        func refreshPicksUpExternalFavorite() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            await sut.translate()
            historyStore.records[0].isFavorite = true

            sut.refreshCurrentRecord()

            #expect(sut.isFavorite)
        }

        @Test("refresh drops the record deleted elsewhere")
        func refreshDropsDeletedRecord() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            await sut.translate()
            historyStore.records = []

            sut.refreshCurrentRecord()

            #expect(sut.currentRecord == nil)
            #expect(sut.result != nil)
        }

        @Test("clear resets input, result and error")
        func clearResetsState() async {
            await sut.loadLanguages()
            sut.targetLanguage = .fixture("uk")
            sut.inputText = "Hello"
            await sut.translate()

            sut.clear()

            #expect(sut.inputText.isEmpty)
            #expect(sut.result == nil)
            #expect(sut.detectedLanguage == nil)
            #expect(sut.errorMessage == nil)
        }
    }
}
