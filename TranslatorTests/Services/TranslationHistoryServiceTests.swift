import Factory
import Foundation
import Testing
@testable import Translator

extension ContainerDependentTests {
    @MainActor
    @Suite("TranslationHistoryService", .serialized)
    struct TranslationHistoryServiceTests {

        // MARK: - Setup
        let store: MockTranslationHistoryStore
        let sut: TranslationHistoryService

        init() {
            Container.shared.reset()
            let mock = MockTranslationHistoryStore()
            Container.shared.translationHistoryStore.register { mock }
            store = mock
            sut = TranslationHistoryService(now: { Date(timeIntervalSince1970: 5_000) })
        }

        private func makeResult(_ text: String = "Hello") -> TranslationResult {
            TranslationResult(
                sourceText: text,
                translatedText: "translated: \(text)",
                sourceLanguage: .fixture("en"),
                targetLanguage: .fixture("uk")
            )
        }

        // MARK: - Tests

        @Test("starts empty")
        func startsEmpty() throws {
            #expect(try sut.allRecords().isEmpty)
        }

        @Test("records a result and persists it")
        func recordsResult() throws {
            let record = try sut.record(makeResult())

            #expect(record.sourceText == "Hello")
            #expect(record.sourceLanguageID == "en")
            #expect(record.targetLanguageID == "uk")
            #expect(record.date == Date(timeIntervalSince1970: 5_000))
            #expect(record.isFavorite == false)
            #expect(store.records == [record])
        }

        @Test("recording the same text twice keeps one record")
        func recordingTwiceKeepsOne() throws {
            let first = try sut.record(makeResult())
            let second = try sut.record(makeResult())

            #expect(first.id == second.id)
            #expect(try sut.allRecords().count == 1)
        }

        @Test("sets and clears a favorite")
        func togglesFavorite() throws {
            let record = try sut.record(makeResult())

            try sut.setFavorite(true, for: record.id)
            #expect(try sut.allRecords().first?.isFavorite == true)

            try sut.setFavorite(false, for: record.id)
            #expect(try sut.allRecords().first?.isFavorite == false)
        }

        @Test("favorite for an unknown id changes nothing")
        func unknownFavoriteIsNoOp() throws {
            try sut.record(makeResult())
            let savesBefore = store.saveCallCount

            try sut.setFavorite(true, for: UUID())

            #expect(store.saveCallCount == savesBefore)
        }

        @Test("deletes a record")
        func deletesRecord() throws {
            let record = try sut.record(makeResult())

            try sut.delete(id: record.id)

            #expect(try sut.allRecords().isEmpty)
        }

        @Test("clearing history keeps favorites")
        func clearKeepsFavorites() throws {
            let keep = try sut.record(makeResult("Keep"))
            try sut.record(makeResult("Drop"))
            try sut.setFavorite(true, for: keep.id)

            try sut.clearHistory()

            #expect(try sut.allRecords().map(\.id) == [keep.id])
        }

        @Test("propagates store failures")
        func propagatesStoreFailure() {
            store.loadError = AppError.unknown("disk")

            #expect(throws: AppError.self) { try sut.allRecords() }
            #expect(throws: AppError.self) { try sut.record(makeResult()) }
        }
    }
}
