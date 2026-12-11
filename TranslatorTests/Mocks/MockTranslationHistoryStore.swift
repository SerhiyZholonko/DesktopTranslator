import Foundation
@testable import Translator

final class MockTranslationHistoryStore: TranslationHistoryStoreProtocol, @unchecked Sendable {
    var records: [TranslationRecord] = []
    var loadError: (any Error)?
    var saveError: (any Error)?
    private(set) var saveCallCount = 0

    func load() throws -> [TranslationRecord] {
        if let loadError { throw loadError }
        return records
    }

    func save(_ records: [TranslationRecord]) throws {
        if let saveError { throw saveError }
        saveCallCount += 1
        self.records = records
    }
}
