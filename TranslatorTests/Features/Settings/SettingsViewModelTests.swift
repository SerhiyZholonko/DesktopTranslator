import Factory
import Foundation
import Testing
@testable import Translator

extension ContainerDependentTests {
    @MainActor
    @Suite("Settings ViewModel", .serialized)
    struct SettingsViewModelTests {

        // MARK: - Setup
        let defaults: UserDefaults
        let store: UserDefaultsAppSettingsStore
        let dock: MockDockVisibilityService
        let loginItem: MockLaunchAtLoginService
        let monitor: MockDoubleCopyMonitorService
        let screen: MockScreenTextReader

        init() throws {
            Container.shared.reset()
            let suite = "TranslatorTests.\(UUID().uuidString)"
            defaults = try #require(UserDefaults(suiteName: suite))
            defaults.removePersistentDomain(forName: suite)
            let store = UserDefaultsAppSettingsStore(defaults: defaults)
            let dockMock = MockDockVisibilityService()
            Container.shared.appSettingsStore.register { store }
            Container.shared.dockVisibilityService.register { dockMock }
            let loginMock = MockLaunchAtLoginService()
            Container.shared.launchAtLoginService.register { loginMock }
            loginItem = loginMock
            let monitorMock = MockDoubleCopyMonitorService()
            Container.shared.doubleCopyMonitorService.register { monitorMock }
            monitor = monitorMock
            let screenMock = MockScreenTextReader()
            screenMock.hasPermission = false
            Container.shared.screenTextReader.register { screenMock }
            screen = screenMock
            self.store = store
            dock = dockMock
        }

        // MARK: - Translate on hover

        @Test("hover translation is off by default and asks for nothing")
        func hoverOffByDefault() {
            let sut = SettingsViewModel()

            #expect(sut.translateOnHover == false)
            #expect(sut.hoverNeedsScreenRecording == false)
            #expect(sut.hoverNeedsAccessibility == false)
            #expect(screen.permissionRequests == 0)
        }

        @Test("turning it on asks for both missing permissions and flags them")
        func hoverAsksForPermissions() {
            monitor.isTrusted = false
            screen.hasPermission = false
            let sut = SettingsViewModel()

            sut.setTranslateOnHover(true)

            #expect(sut.translateOnHover)
            #expect(screen.permissionRequests == 1)
            #expect(monitor.permissionRequests == 1)
            #expect(sut.hoverNeedsScreenRecording)
            #expect(sut.hoverNeedsAccessibility)
        }

        @Test("turning it on with both permissions does not ask again")
        func hoverWithPermissions() {
            monitor.isTrusted = true
            screen.hasPermission = true
            let sut = SettingsViewModel()

            sut.setTranslateOnHover(true)

            #expect(screen.permissionRequests == 0)
            #expect(monitor.permissionRequests == 0)
            #expect(sut.hoverNeedsScreenRecording == false)
            #expect(sut.hoverNeedsAccessibility == false)
        }

        @Test("only the missing permission is requested")
        func hoverAsksOnlyForMissing() {
            monitor.isTrusted = true
            screen.hasPermission = false
            let sut = SettingsViewModel()

            sut.setTranslateOnHover(true)

            #expect(screen.permissionRequests == 1)
            #expect(monitor.permissionRequests == 0)
            #expect(sut.hoverNeedsScreenRecording)
            #expect(sut.hoverNeedsAccessibility == false)
        }

        @Test("turning it off asks for nothing and clears the flags")
        func hoverOffClearsFlags() {
            let sut = SettingsViewModel()
            sut.setTranslateOnHover(true)

            sut.setTranslateOnHover(false)

            #expect(sut.hoverNeedsScreenRecording == false)
            #expect(sut.hoverNeedsAccessibility == false)
            #expect(screen.permissionRequests == 1)
        }

        @Test("the screen recording flag clears after the user grants it")
        func hoverScreenRecordingRefresh() {
            let sut = SettingsViewModel()
            sut.setTranslateOnHover(true)
            screen.hasPermission = true

            sut.refreshScreenRecording()

            #expect(sut.hoverNeedsScreenRecording == false)
        }

        @Test("the choice is saved and independent of double ⌘C and the entry toggles")
        func hoverPersists() {
            let sut = SettingsViewModel()
            sut.setTranslateOnHover(true)

            sut.setTranslateOnDoubleCopy(true)
            sut.setShowInDock(false)

            let saved = store.load()
            #expect(saved.translateOnHover)
            #expect(saved.translateOnDoubleCopy)
            #expect(SettingsViewModel().translateOnHover)
        }

        // MARK: - Double ⌘C

        @Test("double ⌘C is off by default and asks for nothing")
        func doubleCopyOffByDefault() {
            let sut = SettingsViewModel()

            #expect(sut.translateOnDoubleCopy == false)
            #expect(sut.doubleCopyNeedsPermission == false)
            #expect(monitor.permissionRequests == 0)
        }

        @Test("turning it on without permission asks for it and flags it")
        func doubleCopyAsksForPermission() {
            monitor.isTrusted = false
            let sut = SettingsViewModel()

            sut.setTranslateOnDoubleCopy(true)

            #expect(sut.translateOnDoubleCopy)
            #expect(monitor.permissionRequests == 1)
            #expect(sut.doubleCopyNeedsPermission)
        }

        @Test("turning it on with permission does not ask again")
        func doubleCopyWithPermission() {
            monitor.isTrusted = true
            let sut = SettingsViewModel()

            sut.setTranslateOnDoubleCopy(true)

            #expect(monitor.permissionRequests == 0)
            #expect(sut.doubleCopyNeedsPermission == false)
        }

        @Test("the permission flag clears after the user grants it")
        func doubleCopyPermissionRefresh() {
            let sut = SettingsViewModel()
            sut.setTranslateOnDoubleCopy(true)
            monitor.isTrusted = true

            sut.refreshAccessibility()

            #expect(sut.doubleCopyNeedsPermission == false)
        }

        @Test("the choice is saved and survives other settings changes")
        func doubleCopyPersists() {
            let sut = SettingsViewModel()
            sut.setTranslateOnDoubleCopy(true)

            sut.setShowInDock(false)

            #expect(store.load().translateOnDoubleCopy)
            #expect(SettingsViewModel().translateOnDoubleCopy)
        }

        // MARK: - Launch at login

        @Test("launch at login is off by default")
        func launchAtLoginOffByDefault() {
            let sut = SettingsViewModel()

            #expect(sut.launchAtLogin == false)
            #expect(sut.launchAtLoginError == nil)
        }

        @Test("reflects the system state at launch")
        func launchAtLoginReadsSystemState() {
            loginItem.isEnabled = true

            let sut = SettingsViewModel()

            #expect(sut.launchAtLogin)
        }

        @Test("turning launch at login on and off updates the system")
        func launchAtLoginToggles() {
            let sut = SettingsViewModel()

            sut.setLaunchAtLogin(true)
            #expect(sut.launchAtLogin)
            sut.setLaunchAtLogin(false)

            #expect(sut.launchAtLogin == false)
            #expect(loginItem.calls == [true, false])
        }

        @Test("a registration failure shows the error and keeps the real state")
        func launchAtLoginFailure() {
            let sut = SettingsViewModel()
            loginItem.shouldThrow = true

            sut.setLaunchAtLogin(true)

            #expect(sut.launchAtLogin == false)
            #expect(sut.launchAtLoginError == "Login item failure")
        }

        @Test("a later success clears the previous error")
        func launchAtLoginErrorClears() {
            let sut = SettingsViewModel()
            loginItem.shouldThrow = true
            sut.setLaunchAtLogin(true)
            loginItem.shouldThrow = false

            sut.setLaunchAtLogin(true)

            #expect(sut.launchAtLoginError == nil)
            #expect(sut.launchAtLogin)
        }

        @Test("shows when the system still needs the user's approval")
        func launchAtLoginNeedsApproval() {
            loginItem.requiresApproval = true
            let sut = SettingsViewModel()

            #expect(sut.launchAtLoginNeedsApproval)
        }

        @Test("refresh picks up a change made in System Settings")
        func launchAtLoginRefresh() {
            let sut = SettingsViewModel()
            loginItem.isEnabled = true

            sut.refreshLaunchAtLogin()

            #expect(sut.launchAtLogin)
        }

        // MARK: - Dock

        @Test("applies the saved Dock state at launch")
        func appliesDockOnInit() {
            store.save(AppSettings(showInMenuBar: true, showInDock: false))

            _ = SettingsViewModel()

            #expect(dock.calls == [false])
        }

        @Test("turning the Dock icon off or on updates the Dock")
        func dockChangesAreApplied() {
            let sut = SettingsViewModel()

            sut.setShowInDock(false)
            sut.setShowInDock(true)

            #expect(dock.calls == [true, false, true])
        }

        @Test("changing only the menu bar entry does not touch the Dock")
        func menuBarChangeDoesNotTouchDock() {
            let sut = SettingsViewModel()

            sut.setShowInMenuBar(false)

            #expect(dock.calls == [true])
        }

        @Test("a rejected change does not touch the Dock")
        func rejectedChangeDoesNotTouchDock() {
            let sut = SettingsViewModel()
            sut.setShowInMenuBar(false)

            sut.setShowInDock(false)

            #expect(sut.showInDock)
            #expect(dock.calls == [true])
        }

        // MARK: - Tests

        @Test("shows both entries by default")
        func defaultsToBoth() {
            let sut = SettingsViewModel()

            #expect(sut.showInMenuBar)
            #expect(sut.showInDock)
        }

        @Test("loads saved settings")
        func loadsSavedSettings() {
            store.save(AppSettings(showInMenuBar: true, showInDock: false))

            let sut = SettingsViewModel()

            #expect(sut.showInMenuBar)
            #expect(sut.showInDock == false)
        }

        @Test("turning the Dock icon off persists")
        func disablingDockPersists() {
            let sut = SettingsViewModel()

            sut.setShowInDock(false)

            #expect(sut.showInDock == false)
            #expect(store.load() == AppSettings(showInMenuBar: true, showInDock: false))
        }

        @Test("turning the menu bar entry off persists")
        func disablingMenuBarPersists() {
            let sut = SettingsViewModel()

            sut.setShowInMenuBar(false)

            #expect(sut.showInMenuBar == false)
            #expect(store.load() == AppSettings(showInMenuBar: false, showInDock: true))
        }

        @Test("the last visible entry cannot be turned off")
        func lastEntryCannotBeDisabled() {
            let sut = SettingsViewModel()
            sut.setShowInDock(false)

            sut.setShowInMenuBar(false)

            #expect(sut.showInMenuBar)
            #expect(sut.showInDock == false)
            #expect(store.load() == AppSettings(showInMenuBar: true, showInDock: false))
        }

        @Test("both toggles are enabled when both entries are shown")
        func togglesEnabledWhenBothShown() {
            let sut = SettingsViewModel()

            #expect(sut.isMenuBarToggleEnabled)
            #expect(sut.isDockToggleEnabled)
        }

        @Test("only the last visible entry's toggle is locked")
        func lastEntryToggleIsLocked() {
            let sut = SettingsViewModel()

            sut.setShowInMenuBar(false)
            #expect(sut.isMenuBarToggleEnabled, "the hidden entry must stay switchable back on")
            #expect(sut.isDockToggleEnabled == false)

            sut.setShowInMenuBar(true)
            sut.setShowInDock(false)
            #expect(sut.isDockToggleEnabled)
            #expect(sut.isMenuBarToggleEnabled == false)
        }

        @Test("an entry can be turned back on")
        func canReEnable() {
            let sut = SettingsViewModel()
            sut.setShowInDock(false)

            sut.setShowInDock(true)

            #expect(sut.showInDock)
            #expect(sut.isMenuBarToggleEnabled)
            #expect(sut.isDockToggleEnabled)
        }
    }
}
