import Foundation
import Testing
@testable import Translator

struct TranslationHistoryMergerTests {
    private let base = Date(timeIntervalSince1970: 10_000)

    @Test("inserts a new record at the top")
    func insertsNewRecord() {
        let old = TranslationRecord.fixture(source: "Good morning", date: base)
        let new = TranslationRecord.fixture(source: "Hello", date: base.addingTimeInterval(500))

        let result = TranslationHistoryMerger.merge(new, into: [old])

        #expect(result.map(\.sourceText) == ["Hello", "Good morning"])
    }

    @Test("same text moves to the top, keeping id and favorite")
    func duplicateMovesToTop() {
        let target = TranslationRecord.fixture(source: "Hello", date: base, isFavorite: true)
        let other = TranslationRecord.fixture(source: "Bye", date: base.addingTimeInterval(100))
        let new = TranslationRecord.fixture(
            source: "Hello",
            translated: "Вітаю",
            date: base.addingTimeInterval(900)
        )

        let result = TranslationHistoryMerger.merge(new, into: [other, target])

        #expect(result.count == 2)
        #expect(result[0].id == target.id)
        #expect(result[0].isFavorite)
        #expect(result[0].translatedText == "Вітаю")
        #expect(result[0].date == new.date)
    }

    @Test("extending a recent entry replaces it instead of adding another")
    func extendingRecentEntryReplaces() {
        let partial = TranslationRecord.fixture(source: "Hel", date: base)
        let new = TranslationRecord.fixture(source: "Hello", date: base.addingTimeInterval(5))

        let result = TranslationHistoryMerger.merge(new, into: [partial])

        #expect(result.count == 1)
        #expect(result[0].id == partial.id)
        #expect(result[0].sourceText == "Hello")
    }

    @Test("a favorite is never replaced by typing")
    func favoriteIsNotReplaced() {
        let favorite = TranslationRecord.fixture(source: "Hel", date: base, isFavorite: true)
        let new = TranslationRecord.fixture(source: "Hello", date: base.addingTimeInterval(5))

        let result = TranslationHistoryMerger.merge(new, into: [favorite])

        #expect(result.count == 2)
    }

    @Test("an old entry is not replaced")
    func oldEntryIsNotReplaced() {
        let old = TranslationRecord.fixture(source: "Hel", date: base)
        let new = TranslationRecord.fixture(source: "Hello", date: base.addingTimeInterval(600))

        let result = TranslationHistoryMerger.merge(new, into: [old])

        #expect(result.count == 2)
    }

    @Test("a different language pair is not replaced")
    func differentPairIsNotReplaced() {
        let other = TranslationRecord.fixture(source: "Hel", to: "de", date: base)
        let new = TranslationRecord.fixture(source: "Hello", to: "uk", date: base.addingTimeInterval(5))

        let result = TranslationHistoryMerger.merge(new, into: [other])

        #expect(result.count == 2)
    }

    @Test("trims non-favorites over the limit but keeps favorites")
    func trimsOverLimitKeepingFavorites() {
        var records = (0..<TranslationHistoryMerger.limit).map { index in
            TranslationRecord.fixture(source: "text \(index)", date: base.addingTimeInterval(Double(index) * 1_000))
        }
        let favorite = TranslationRecord.fixture(
            source: "keep me",
            date: base.addingTimeInterval(-5_000),
            isFavorite: true
        )
        records.reverse()
        records.append(favorite)
        let new = TranslationRecord.fixture(source: "brand new", date: base.addingTimeInterval(999_999))

        let result = TranslationHistoryMerger.merge(new, into: records)

        #expect(result.filter { !$0.isFavorite }.count == TranslationHistoryMerger.limit)
        #expect(result.contains { $0.id == favorite.id })
        #expect(result.first?.sourceText == "brand new")
    }
}
