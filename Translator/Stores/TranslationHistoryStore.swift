import Foundation

// MARK: - Protocol
protocol TranslationHistoryStoreProtocol: Sendable {
    func load() throws -> [TranslationRecord]
    func save(_ records: [TranslationRecord]) throws
}

// MARK: - Implementation
final class UserDefaultsTranslationHistoryStore: TranslationHistoryStoreProtocol, @unchecked Sendable {
    static let key = "translationHistory.v1"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() throws -> [TranslationRecord] {
        guard let data = defaults.data(forKey: Self.key) else { return [] }
        return try JSONDecoder().decode([TranslationRecord].self, from: data)
    }

    func save(_ records: [TranslationRecord]) throws {
        defaults.set(try JSONEncoder().encode(records), forKey: Self.key)
    }
}
