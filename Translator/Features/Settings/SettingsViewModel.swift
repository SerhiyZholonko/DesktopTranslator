import Factory
import Foundation

@MainActor
@Observable
final class SettingsViewModel {
    // MARK: - Public State
    private(set) var showInMenuBar = AppSettings.default.showInMenuBar
    private(set) var showInDock = AppSettings.default.showInDock

    /// Locked only when the menu bar entry is the last visible one (turning it off would hide the app).
    var isMenuBarToggleEnabled: Bool { !showInMenuBar || showInDock }
    /// Locked only when the Dock icon is the last visible one.
    var isDockToggleEnabled: Bool { !showInDock || showInMenuBar }

    private(set) var translateOnDoubleCopy = AppSettings.default.translateOnDoubleCopy
    private(set) var isAccessibilityTrusted = false
    /// The feature is on, but without the Accessibility permission it cannot see the key presses.
    var doubleCopyNeedsPermission: Bool { translateOnDoubleCopy && !isAccessibilityTrusted }

    private(set) var launchAtLogin = false
    /// Registered, but the user still has to allow it in System Settings → Login Items.
    private(set) var launchAtLoginNeedsApproval = false
    private(set) var launchAtLoginError: String?

    // MARK: - Dependencies
    @ObservationIgnored @Injected(\.appSettingsStore) private var store
    @ObservationIgnored @Injected(\.dockVisibilityService) private var dock
    @ObservationIgnored @Injected(\.launchAtLoginService) private var loginItem
    @ObservationIgnored @Injected(\.doubleCopyMonitorService) private var doubleCopyMonitor

    /// Loads the saved settings and applies the Dock state, so it matches from the first moment of the launch.
    init() {
        let settings = store.load()
        showInMenuBar = settings.showInMenuBar
        showInDock = settings.showInDock
        translateOnDoubleCopy = settings.translateOnDoubleCopy
        dock.setVisible(settings.showInDock)
        refreshLaunchAtLogin()
        refreshAccessibility()
    }

    // MARK: - Actions
    func setShowInMenuBar(_ value: Bool) {
        var settings = currentSettings
        settings.showInMenuBar = value
        apply(settings)
    }

    func setShowInDock(_ value: Bool) {
        var settings = currentSettings
        settings.showInDock = value
        apply(settings)
    }

    /// Turning it on asks for the Accessibility permission when it is missing.
    func setTranslateOnDoubleCopy(_ value: Bool) {
        translateOnDoubleCopy = value
        store.save(currentSettings)
        if value && !doubleCopyMonitor.isTrusted {
            doubleCopyMonitor.requestPermission()
        }
        refreshAccessibility()
    }

    /// Re-reads the permission (the user may have just granted it in System Settings).
    func refreshAccessibility() {
        isAccessibilityTrusted = doubleCopyMonitor.isTrusted
    }

    func setLaunchAtLogin(_ value: Bool) {
        launchAtLoginError = nil
        do {
            try loginItem.setEnabled(value)
        } catch {
            launchAtLoginError = error.localizedDescription
        }
        refreshLaunchAtLogin()
    }

    /// Re-reads the system state (it can change in System Settings while the app runs).
    func refreshLaunchAtLogin() {
        launchAtLogin = loginItem.isEnabled
        launchAtLoginNeedsApproval = loginItem.requiresApproval
    }

    // MARK: - Private
    private var currentSettings: AppSettings {
        AppSettings(
            showInMenuBar: showInMenuBar,
            showInDock: showInDock,
            translateOnDoubleCopy: translateOnDoubleCopy
        )
    }

    /// Rejects a change that would hide every entry point.
    private func apply(_ settings: AppSettings) {
        guard settings.isValid else { return }
        let dockChanged = settings.showInDock != showInDock
        showInMenuBar = settings.showInMenuBar
        showInDock = settings.showInDock
        store.save(settings)
        if dockChanged {
            dock.setVisible(settings.showInDock)
        }
    }
}
