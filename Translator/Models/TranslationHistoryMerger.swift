import Foundation

/// Pure rules for adding a record to the history. The affected record always ends up at index 0.
enum TranslationHistoryMerger {
    /// Max number of non-favorite records kept.
    static let limit = 200
    /// A record this recent that the new text extends (or shortens) is treated as the same typing session.
    static let recentWindow: TimeInterval = 60

    static func merge(_ new: TranslationRecord, into records: [TranslationRecord]) -> [TranslationRecord] {
        var records = records

        // 1. Same text and language pair: refresh it and move to the top.
        if let index = records.firstIndex(where: { isSamePair($0, new) && $0.sourceText == new.sourceText }) {
            var existing = records.remove(at: index)
            existing.translatedText = new.translatedText
            existing.date = new.date
            records.insert(existing, at: 0)
            return trimmed(records)
        }

        // 2. Auto-translate fires while typing: replace the latest partial entry instead of piling up new ones.
        if var latest = records.first,
           !latest.isFavorite,
           isSamePair(latest, new),
           new.date.timeIntervalSince(latest.date) < recentWindow,
           new.sourceText.hasPrefix(latest.sourceText) || latest.sourceText.hasPrefix(new.sourceText) {
            latest.sourceText = new.sourceText
            latest.translatedText = new.translatedText
            latest.date = new.date
            records[0] = latest
            return trimmed(records)
        }

        // 3. Otherwise a new entry.
        records.insert(new, at: 0)
        return trimmed(records)
    }

    private static func isSamePair(_ lhs: TranslationRecord, _ rhs: TranslationRecord) -> Bool {
        lhs.sourceLanguageID == rhs.sourceLanguageID && lhs.targetLanguageID == rhs.targetLanguageID
    }

    private static func trimmed(_ records: [TranslationRecord]) -> [TranslationRecord] {
        var nonFavorites = 0
        return records.filter { record in
            if record.isFavorite { return true }
            nonFavorites += 1
            return nonFavorites <= limit
        }
    }
}
