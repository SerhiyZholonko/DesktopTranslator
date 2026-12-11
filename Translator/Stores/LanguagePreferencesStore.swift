import Foundation

// MARK: - Protocol
protocol LanguagePreferencesStoreProtocol: Sendable {
    func load() -> LanguagePreferences
    func save(_ preferences: LanguagePreferences)
}

// MARK: - Implementation
final class UserDefaultsLanguagePreferencesStore: LanguagePreferencesStoreProtocol, @unchecked Sendable {
    static let sourceKey = "translator.sourceLanguage"
    static let targetKey = "translator.targetLanguage"
    /// Stored in place of a language code when the user picked "Detect language".
    static let automaticValue = "auto"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> LanguagePreferences {
        let source: LanguagePreferences.Source
        switch defaults.string(forKey: Self.sourceKey) {
        case nil: source = .unset
        case Self.automaticValue?: source = .automatic
        case let id?: source = .language(id)
        }
        return LanguagePreferences(source: source, targetID: defaults.string(forKey: Self.targetKey))
    }

    func save(_ preferences: LanguagePreferences) {
        switch preferences.source {
        case .unset: defaults.removeObject(forKey: Self.sourceKey)
        case .automatic: defaults.set(Self.automaticValue, forKey: Self.sourceKey)
        case .language(let id): defaults.set(id, forKey: Self.sourceKey)
        }
        if let targetID = preferences.targetID {
            defaults.set(targetID, forKey: Self.targetKey)
        } else {
            defaults.removeObject(forKey: Self.targetKey)
        }
    }
}
