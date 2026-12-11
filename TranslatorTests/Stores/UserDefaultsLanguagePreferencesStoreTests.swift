import Foundation
import Testing
@testable import Translator

struct UserDefaultsLanguagePreferencesStoreTests {
    private func makeDefaults() throws -> (UserDefaults, String) {
        let suite = "TranslatorTests.\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: suite)), suite)
    }

    @Test("nothing saved means unset")
    func emptyIsUnset() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let loaded = UserDefaultsLanguagePreferencesStore(defaults: defaults).load()

        #expect(loaded == LanguagePreferences(source: .unset, targetID: nil))
    }

    @Test("round-trips every kind of source", arguments: [
        LanguagePreferences.Source.automatic, .language("en"), .language("pt-BR")
    ])
    func roundTrips(_ source: LanguagePreferences.Source) throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsLanguagePreferencesStore(defaults: defaults)

        store.save(LanguagePreferences(source: source, targetID: "uk"))

        #expect(store.load() == LanguagePreferences(source: source, targetID: "uk"))
    }

    @Test("automatic is stored under a marker value")
    func automaticMarker() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        UserDefaultsLanguagePreferencesStore(defaults: defaults)
            .save(LanguagePreferences(source: .automatic, targetID: nil))

        #expect(defaults.string(forKey: UserDefaultsLanguagePreferencesStore.sourceKey) == "auto")
    }

    @Test("saving unset or no target removes the stored values")
    func savingUnsetClears() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsLanguagePreferencesStore(defaults: defaults)
        store.save(LanguagePreferences(source: .language("en"), targetID: "uk"))

        store.save(LanguagePreferences(source: .unset, targetID: nil))

        #expect(store.load() == LanguagePreferences(source: .unset, targetID: nil))
    }
}
