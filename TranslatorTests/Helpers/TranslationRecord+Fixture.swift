import Foundation
@testable import Translator

extension TranslationRecord {
    static func fixture(
        id: UUID = UUID(),
        source: String = "Hello",
        translated: String = "Привіт",
        from: String = "en",
        to: String = "uk",
        date: Date = Date(timeIntervalSince1970: 1_000),
        isFavorite: Bool = false
    ) -> TranslationRecord {
        TranslationRecord(
            id: id,
            sourceText: source,
            translatedText: translated,
            sourceLanguageID: from,
            targetLanguageID: to,
            date: date,
            isFavorite: isFavorite
        )
    }
}
