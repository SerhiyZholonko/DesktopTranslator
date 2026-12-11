import Foundation

struct TranslationLanguage: Identifiable, Hashable, Sendable {
    let language: Locale.Language

    var id: String { language.minimalIdentifier }

    var displayName: String {
        Locale.current.localizedString(forIdentifier: id)?.localizedCapitalized ?? id
    }

    init(_ language: Locale.Language) {
        self.language = language
    }
}
