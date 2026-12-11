import Foundation

struct TranslationRecord: Codable, Identifiable, Equatable, Sendable {
    let id: UUID
    var sourceText: String
    var translatedText: String
    var sourceLanguageID: String
    var targetLanguageID: String
    var date: Date
    var isFavorite: Bool

    var sourceLanguage: TranslationLanguage {
        TranslationLanguage(Locale.Language(identifier: sourceLanguageID))
    }

    var targetLanguage: TranslationLanguage {
        TranslationLanguage(Locale.Language(identifier: targetLanguageID))
    }

    init(
        id: UUID = UUID(),
        sourceText: String,
        translatedText: String,
        sourceLanguageID: String,
        targetLanguageID: String,
        date: Date,
        isFavorite: Bool = false
    ) {
        self.id = id
        self.sourceText = sourceText
        self.translatedText = translatedText
        self.sourceLanguageID = sourceLanguageID
        self.targetLanguageID = targetLanguageID
        self.date = date
        self.isFavorite = isFavorite
    }

    init(result: TranslationResult, date: Date) {
        self.init(
            sourceText: result.sourceText,
            translatedText: result.translatedText,
            sourceLanguageID: result.sourceLanguage.id,
            targetLanguageID: result.targetLanguage.id,
            date: date
        )
    }
}
