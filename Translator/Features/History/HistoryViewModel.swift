import Factory
import Foundation

@MainActor
@Observable
final class HistoryViewModel {
    // MARK: - Public State
    var errorMessage: String?
    private(set) var records: [TranslationRecord] = []

    var favorites: [TranslationRecord] {
        records.filter(\.isFavorite)
    }

    // MARK: - Dependencies
    @ObservationIgnored @Injected(\.translationHistoryService) private var service

    // MARK: - Actions
    func load() {
        do {
            records = try service.allRecords()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func toggleFavorite(_ record: TranslationRecord) {
        perform { try service.setFavorite(!record.isFavorite, for: record.id) }
    }

    func delete(_ record: TranslationRecord) {
        perform { try service.delete(id: record.id) }
    }

    /// Removes everything except favorites.
    func clearHistory() {
        perform { try service.clearHistory() }
    }

    // MARK: - Private
    private func perform(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            errorMessage = error.localizedDescription
        }
        load()
    }
}
