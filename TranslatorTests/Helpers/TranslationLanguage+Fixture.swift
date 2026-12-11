import Foundation
@testable import Translator

extension TranslationLanguage {
    static func fixture(_ code: String = "en") -> TranslationLanguage {
        TranslationLanguage(Locale.Language(identifier: code))
    }
}
