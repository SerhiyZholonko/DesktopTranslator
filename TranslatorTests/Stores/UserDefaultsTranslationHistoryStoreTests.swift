import Foundation
import Testing
@testable import Translator

struct UserDefaultsTranslationHistoryStoreTests {
    private func makeDefaults() throws -> (UserDefaults, String) {
        let suite = "TranslatorTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        return (defaults, suite)
    }

    @Test("loads an empty list when nothing is saved")
    func loadsEmptyByDefault() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(try UserDefaultsTranslationHistoryStore(defaults: defaults).load().isEmpty)
    }

    @Test("round-trips records")
    func roundTrips() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsTranslationHistoryStore(defaults: defaults)
        let records = [TranslationRecord.fixture(isFavorite: true), .fixture(source: "Bye", translated: "Бувай")]

        try store.save(records)

        #expect(try store.load() == records)
    }

    @Test("throws on corrupted data instead of silently dropping it")
    func throwsOnCorruptedData() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(Data("not json".utf8), forKey: UserDefaultsTranslationHistoryStore.key)

        #expect(throws: (any Error).self) {
            try UserDefaultsTranslationHistoryStore(defaults: defaults).load()
        }
    }
}
