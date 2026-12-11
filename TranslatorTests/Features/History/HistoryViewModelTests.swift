import Factory
import Foundation
import Testing
@testable import Translator

extension ContainerDependentTests {
    @MainActor
    @Suite("History ViewModel", .serialized)
    struct HistoryViewModelTests {

        // MARK: - Setup
        let store: MockTranslationHistoryStore
        let sut: HistoryViewModel

        init() {
            Container.shared.reset()
            let mock = MockTranslationHistoryStore()
            Container.shared.translationHistoryStore.register { mock }
            store = mock
            sut = HistoryViewModel()
        }

        // MARK: - Tests

        @Test("loads records")
        func loadsRecords() {
            store.records = [.fixture(source: "A"), .fixture(source: "B")]

            sut.load()

            #expect(sut.records.map(\.sourceText) == ["A", "B"])
            #expect(sut.errorMessage == nil)
        }

        @Test("empty state when there is no history")
        func emptyState() {
            sut.load()

            #expect(sut.records.isEmpty)
            #expect(sut.favorites.isEmpty)
            #expect(sut.errorMessage == nil)
        }

        @Test("favorites contains only favorite records")
        func favoritesFiltered() {
            store.records = [.fixture(source: "A"), .fixture(source: "B", isFavorite: true)]

            sut.load()

            #expect(sut.favorites.map(\.sourceText) == ["B"])
        }

        @Test("toggling a favorite updates the list")
        func togglesFavorite() throws {
            let record = TranslationRecord.fixture()
            store.records = [record]
            sut.load()

            sut.toggleFavorite(record)
            #expect(sut.favorites.count == 1)

            let updated = try #require(sut.records.first)
            sut.toggleFavorite(updated)
            #expect(sut.favorites.isEmpty)
        }

        @Test("deletes a record")
        func deletesRecord() {
            let record = TranslationRecord.fixture()
            store.records = [record, .fixture(source: "Other")]
            sut.load()

            sut.delete(record)

            #expect(sut.records.map(\.sourceText) == ["Other"])
        }

        @Test("clearing history keeps favorites")
        func clearKeepsFavorites() {
            store.records = [.fixture(source: "Drop"), .fixture(source: "Keep", isFavorite: true)]
            sut.load()

            sut.clearHistory()

            #expect(sut.records.map(\.sourceText) == ["Keep"])
        }

        @Test("shows an error when the store fails")
        func showsErrorOnFailure() {
            store.loadError = AppError.unknown("disk")

            sut.load()

            #expect(sut.errorMessage == "disk")
            #expect(sut.records.isEmpty)
        }
    }
}
