import Foundation
import Testing
@testable import Translator

struct UserDefaultsAppSettingsStoreTests {
    private func makeDefaults() throws -> (UserDefaults, String) {
        let suite = "TranslatorTests.\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: suite)), suite)
    }

    @Test("both entries are shown by default")
    func defaultsToBothShown() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(UserDefaultsAppSettingsStore(defaults: defaults).load() == .default)
    }

    @Test("round-trips every valid combination", arguments: [
        AppSettings(showInMenuBar: true, showInDock: true),
        AppSettings(showInMenuBar: true, showInDock: false),
        AppSettings(showInMenuBar: false, showInDock: true)
    ])
    func roundTrips(_ settings: AppSettings) throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsAppSettingsStore(defaults: defaults)

        store.save(settings)

        #expect(store.load() == settings)
    }

    @Test("an invalid stored combination is reset to the defaults")
    func resetsInvalidCombination() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(false, forKey: UserDefaultsAppSettingsStore.showInMenuBarKey)
        defaults.set(false, forKey: UserDefaultsAppSettingsStore.showInDockKey)

        #expect(UserDefaultsAppSettingsStore(defaults: defaults).load() == .default)
    }

    @Test("a single missing key falls back to its default")
    func missingKeyUsesDefault() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(false, forKey: UserDefaultsAppSettingsStore.showInMenuBarKey)

        let settings = UserDefaultsAppSettingsStore(defaults: defaults).load()

        #expect(settings == AppSettings(showInMenuBar: false, showInDock: true))
    }
}
