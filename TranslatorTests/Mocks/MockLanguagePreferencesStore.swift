import Foundation
@testable import Translator

final class MockLanguagePreferencesStore: LanguagePreferencesStoreProtocol, @unchecked Sendable {
    var stored: LanguagePreferences
    private(set) var saveCount = 0

    /// Most tests want the old behaviour (automatic detection), so that is the default here.
    init(stored: LanguagePreferences = LanguagePreferences(source: .automatic, targetID: nil)) {
        self.stored = stored
    }

    func load() -> LanguagePreferences {
        stored
    }

    func save(_ preferences: LanguagePreferences) {
        saveCount += 1
        stored = preferences
    }
}
