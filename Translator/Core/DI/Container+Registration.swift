import Factory

// MARK: - Registrations
// One registration per Service / Store, exposed through its protocol.
extension Container {
    var translationService: Factory<any TranslationServiceProtocol> {
        self { AppleTranslationService() }.singleton
    }

    var speechService: Factory<any SpeechServiceProtocol> {
        self { @MainActor in AVSpeechService() }.singleton
    }

    var dockVisibilityService: Factory<any DockVisibilityServiceProtocol> {
        self { @MainActor in AppKitDockVisibilityService() }.singleton
    }

    var doubleCopyMonitorService: Factory<any DoubleCopyMonitorServiceProtocol> {
        self { @MainActor in NSEventDoubleCopyMonitorService() }.singleton
    }

    var screenTextReader: Factory<any ScreenTextReaderProtocol> {
        self { ScreenCaptureTextReader() }.singleton
    }

    var optionHoldMonitorService: Factory<any OptionHoldMonitorServiceProtocol> {
        self { @MainActor in NSEventOptionHoldMonitorService() }.singleton
    }

    var hoverPanelPresenter: Factory<any HoverPanelPresenterProtocol> {
        self { @MainActor in NSPanelHoverPresenter() }.singleton
    }

    var launchAtLoginService: Factory<any LaunchAtLoginServiceProtocol> {
        self { SMAppLaunchAtLoginService() }.singleton
    }

    var languagePreferencesStore: Factory<any LanguagePreferencesStoreProtocol> {
        self { UserDefaultsLanguagePreferencesStore() }.singleton
    }

    var appSettingsStore: Factory<any AppSettingsStoreProtocol> {
        self { UserDefaultsAppSettingsStore() }.singleton
    }

    var translationHistoryStore: Factory<any TranslationHistoryStoreProtocol> {
        self { UserDefaultsTranslationHistoryStore() }.singleton
    }

    var translationHistoryService: Factory<any TranslationHistoryServiceProtocol> {
        // Stateless (reads the store on every call), so no singleton scope: a cached instance would keep a stale store.
        self { @MainActor in TranslationHistoryService() }
    }
}
