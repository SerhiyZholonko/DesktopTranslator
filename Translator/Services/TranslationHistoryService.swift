import Factory
import Foundation

// MARK: - Protocol
@MainActor
protocol TranslationHistoryServiceProtocol {
    /// Newest first.
    func allRecords() throws -> [TranslationRecord]
    /// Adds the result to history (merging with a recent partial entry) and returns the stored record.
    @discardableResult
    func record(_ result: TranslationResult) throws -> TranslationRecord
    func setFavorite(_ isFavorite: Bool, for id: UUID) throws
    func delete(id: UUID) throws
    /// Removes everything except favorites.
    func clearHistory() throws
}

// MARK: - Implementation
@MainActor
final class TranslationHistoryService: TranslationHistoryServiceProtocol {
    @Injected(\.translationHistoryStore) private var store
    private let now: @Sendable () -> Date

    init(now: @escaping @Sendable () -> Date = { Date() }) {
        self.now = now
    }

    func allRecords() throws -> [TranslationRecord] {
        try store.load()
    }

    @discardableResult
    func record(_ result: TranslationResult) throws -> TranslationRecord {
        let new = TranslationRecord(result: result, date: now())
        let merged = TranslationHistoryMerger.merge(new, into: try store.load())
        try store.save(merged)
        return merged.first ?? new
    }

    func setFavorite(_ isFavorite: Bool, for id: UUID) throws {
        var records = try store.load()
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        records[index].isFavorite = isFavorite
        try store.save(records)
    }

    func delete(id: UUID) throws {
        let records = try store.load()
        try store.save(records.filter { $0.id != id })
    }

    func clearHistory() throws {
        let records = try store.load()
        try store.save(records.filter(\.isFavorite))
    }
}
