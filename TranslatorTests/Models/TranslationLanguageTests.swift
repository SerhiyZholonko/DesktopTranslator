import Foundation
import Testing
@testable import Translator

struct TranslationLanguageTests {
    @Test("same language has the same id")
    func sameLanguageHasSameID() {
        let first = TranslationLanguage(Locale.Language(identifier: "uk"))
        let second = TranslationLanguage(Locale.Language(identifier: "uk"))
        #expect(first == second)
        #expect(first.id == "uk")
    }

    @Test("display name is never empty")
    func displayNameIsNotEmpty() {
        let language = TranslationLanguage(Locale.Language(identifier: "en"))
        #expect(!language.displayName.isEmpty)
    }
}
