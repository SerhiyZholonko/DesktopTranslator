import Foundation
@testable import Translator

final class MockTranslationService: TranslationServiceProtocol, @unchecked Sendable {
    var languages: [TranslationLanguage] = [.fixture("en"), .fixture("uk"), .fixture("de")]
    var detectedLanguage: TranslationLanguage? = .fixture("en")
    var errorToThrow: (any Error)?
    var onTranslate: (@MainActor @Sendable () -> Void)?
    private(set) var translateCallCount = 0

    func supportedLanguages() async -> [TranslationLanguage] {
        languages
    }

    func availability(
        from source: TranslationLanguage,
        to target: TranslationLanguage
    ) async -> LanguageAvailabilityStatus {
        .installed
    }

    func detectLanguage(of text: String) -> TranslationLanguage? {
        detectedLanguage
    }

    func translate(
        _ text: String,
        from source: TranslationLanguage?,
        to target: TranslationLanguage
    ) async throws -> TranslationResult {
        translateCallCount += 1
        await onTranslate?()
        if let errorToThrow { throw errorToThrow }
        guard let resolvedSource = source ?? detectedLanguage else { throw AppError.languageNotDetected }
        return TranslationResult(
            sourceText: text,
            translatedText: "translated: \(text)",
            sourceLanguage: resolvedSource,
            targetLanguage: target
        )
    }
}
