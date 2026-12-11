import Foundation

// MARK: - Protocol
protocol AppSettingsStoreProtocol: Sendable {
    func load() -> AppSettings
    func save(_ settings: AppSettings)
}

// MARK: - Implementation
final class UserDefaultsAppSettingsStore: AppSettingsStoreProtocol, @unchecked Sendable {
    static let showInMenuBarKey = "settings.showInMenuBar"
    static let showInDockKey = "settings.showInDock"
    static let translateOnDoubleCopyKey = "settings.translateOnDoubleCopy"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Missing values fall back to the defaults; an invalid stored combination (both entries off) is reset.
    func load() -> AppSettings {
        let settings = AppSettings(
            showInMenuBar: defaults.object(forKey: Self.showInMenuBarKey) as? Bool ?? AppSettings.default.showInMenuBar,
            showInDock: defaults.object(forKey: Self.showInDockKey) as? Bool ?? AppSettings.default.showInDock,
            translateOnDoubleCopy: defaults.object(forKey: Self.translateOnDoubleCopyKey) as? Bool
                ?? AppSettings.default.translateOnDoubleCopy
        )
        guard settings.isValid else {
            // Only the unreachable entry combination is reset; the other choices are kept.
            return AppSettings(
                showInMenuBar: AppSettings.default.showInMenuBar,
                showInDock: AppSettings.default.showInDock,
                translateOnDoubleCopy: settings.translateOnDoubleCopy
            )
        }
        return settings
    }

    func save(_ settings: AppSettings) {
        defaults.set(settings.showInMenuBar, forKey: Self.showInMenuBarKey)
        defaults.set(settings.showInDock, forKey: Self.showInDockKey)
        defaults.set(settings.translateOnDoubleCopy, forKey: Self.translateOnDoubleCopyKey)
    }
}
