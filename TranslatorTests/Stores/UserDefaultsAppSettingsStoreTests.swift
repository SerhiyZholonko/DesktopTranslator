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

    // MARK: - Translate on double ⌘C

    @Test("double ⌘C is off by default")
    func doubleCopyOffByDefault() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(UserDefaultsAppSettingsStore(defaults: defaults).load().translateOnDoubleCopy == false)
    }

    @Test("double ⌘C round-trips on and off", arguments: [true, false])
    func doubleCopyRoundTrips(_ isOn: Bool) throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsAppSettingsStore(defaults: defaults)

        store.save(AppSettings(showInMenuBar: true, showInDock: true, translateOnDoubleCopy: isOn))

        #expect(store.load().translateOnDoubleCopy == isOn)
        #expect(defaults.object(forKey: UserDefaultsAppSettingsStore.translateOnDoubleCopyKey) as? Bool == isOn)
    }

    @Test("saving other settings does not change the double ⌘C choice")
    func doubleCopyIndependentOfEntries() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsAppSettingsStore(defaults: defaults)
        store.save(AppSettings(showInMenuBar: true, showInDock: true, translateOnDoubleCopy: true))

        var settings = store.load()
        settings.showInDock = false
        store.save(settings)

        #expect(store.load() == AppSettings(showInMenuBar: true, showInDock: false, translateOnDoubleCopy: true))
    }

    @Test("resetting an invalid entry combination keeps the double ⌘C choice")
    func invalidCombinationKeepsDoubleCopy() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(false, forKey: UserDefaultsAppSettingsStore.showInMenuBarKey)
        defaults.set(false, forKey: UserDefaultsAppSettingsStore.showInDockKey)
        defaults.set(true, forKey: UserDefaultsAppSettingsStore.translateOnDoubleCopyKey)

        let settings = UserDefaultsAppSettingsStore(defaults: defaults).load()

        #expect(settings == AppSettings(showInMenuBar: true, showInDock: true, translateOnDoubleCopy: true))
    }

    @Test("a non-boolean stored value is treated as off")
    func nonBooleanValueIsOff() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("yes", forKey: UserDefaultsAppSettingsStore.translateOnDoubleCopyKey)

        #expect(UserDefaultsAppSettingsStore(defaults: defaults).load().translateOnDoubleCopy == false)
    }

    // MARK: - Translate on hover

    @Test("hover translation is off by default")
    func hoverOffByDefault() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(UserDefaultsAppSettingsStore(defaults: defaults).load().translateOnHover == false)
    }

    @Test("hover translation round-trips on and off", arguments: [true, false])
    func hoverRoundTrips(_ isOn: Bool) throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsAppSettingsStore(defaults: defaults)

        store.save(AppSettings(showInMenuBar: true, showInDock: true, translateOnHover: isOn))

        #expect(store.load().translateOnHover == isOn)
        #expect(defaults.object(forKey: UserDefaultsAppSettingsStore.translateOnHoverKey) as? Bool == isOn)
    }

    @Test("hover and double ⌘C are stored independently")
    func hoverIndependentOfDoubleCopy() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsAppSettingsStore(defaults: defaults)

        store.save(AppSettings(
            showInMenuBar: true, showInDock: true, translateOnDoubleCopy: true, translateOnHover: false
        ))
        #expect(store.load().translateOnDoubleCopy)
        #expect(store.load().translateOnHover == false)

        store.save(AppSettings(
            showInMenuBar: true, showInDock: true, translateOnDoubleCopy: false, translateOnHover: true
        ))
        #expect(store.load().translateOnDoubleCopy == false)
        #expect(store.load().translateOnHover)
    }

    @Test("resetting an invalid entry combination keeps the hover choice")
    func invalidCombinationKeepsHover() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(false, forKey: UserDefaultsAppSettingsStore.showInMenuBarKey)
        defaults.set(false, forKey: UserDefaultsAppSettingsStore.showInDockKey)
        defaults.set(true, forKey: UserDefaultsAppSettingsStore.translateOnHoverKey)

        let settings = UserDefaultsAppSettingsStore(defaults: defaults).load()

        #expect(settings.showInMenuBar && settings.showInDock)
        #expect(settings.translateOnHover)
    }

    @Test("a non-boolean stored hover value is treated as off")
    func nonBooleanHoverIsOff() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("yes", forKey: UserDefaultsAppSettingsStore.translateOnHoverKey)

        #expect(UserDefaultsAppSettingsStore(defaults: defaults).load().translateOnHover == false)
    }
}
