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

    var translationHistoryStore: Factory<any TranslationHistoryStoreProtocol> {
        self { UserDefaultsTranslationHistoryStore() }.singleton
    }

    var translationHistoryService: Factory<any TranslationHistoryServiceProtocol> {
        // Stateless (reads the store on every call), so no singleton scope: a cached instance would keep a stale store.
        self { @MainActor in TranslationHistoryService() }
    }
}
