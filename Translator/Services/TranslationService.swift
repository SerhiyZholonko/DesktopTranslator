import Foundation
import NaturalLanguage
import Translation

// MARK: - Protocol
protocol TranslationServiceProtocol: Sendable {
    func supportedLanguages() async -> [TranslationLanguage]
    func availability(
        from source: TranslationLanguage,
        to target: TranslationLanguage
    ) async -> LanguageAvailabilityStatus
    func detectLanguage(of text: String) -> TranslationLanguage?
    func translate(_ text: String, from source: TranslationLanguage?, to target: TranslationLanguage) async throws
        -> TranslationResult
}

// MARK: - Implementation
final class AppleTranslationService: TranslationServiceProtocol {
    func supportedLanguages() async -> [TranslationLanguage] {
        let languages = await LanguageAvailability().supportedLanguages.map(TranslationLanguage.init)
        var seen = Set<String>()
        return languages
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.displayName.localizedCompare($1.displayName) == .orderedAscending }
    }

    func availability(
        from source: TranslationLanguage,
        to target: TranslationLanguage
    ) async -> LanguageAvailabilityStatus {
        let status = await LanguageAvailability().status(from: source.language, to: target.language)
        switch status {
        case .installed: return .installed
        case .supported: return .downloadRequired
        case .unsupported: return .unsupported
        @unknown default: return .unsupported
        }
    }

    func detectLanguage(of text: String) -> TranslationLanguage? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let dominant = recognizer.dominantLanguage, dominant != .undetermined else { return nil }
        return TranslationLanguage(Locale.Language(identifier: dominant.rawValue))
    }

    func translate(
        _ text: String,
        from source: TranslationLanguage?,
        to target: TranslationLanguage
    ) async throws -> TranslationResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw AppError.emptyInput }
        guard let resolvedSource = source ?? detectLanguage(of: trimmed) else {
            throw AppError.languageNotDetected
        }
        guard resolvedSource.id != target.id else { throw AppError.sameLanguage }

        switch await availability(from: resolvedSource, to: target) {
        case .installed:
            break
        case .downloadRequired:
            throw AppError.languageNotInstalled("\(resolvedSource.displayName) → \(target.displayName)")
        case .unsupported:
            throw AppError.unsupportedLanguagePair
        }

        let session = TranslationSession(installedSource: resolvedSource.language, target: target.language)
        do {
            let response = try await session.translate(trimmed)
            return TranslationResult(
                sourceText: trimmed,
                translatedText: response.targetText,
                sourceLanguage: resolvedSource,
                targetLanguage: target
            )
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw AppError.unknown(error.localizedDescription)
        }
    }
}
