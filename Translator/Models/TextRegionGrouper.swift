import CoreGraphics
import Foundation

/// Picks the paragraph under a point from recognized text lines. Pure geometry, so it is testable.
enum TextRegionGrouper {
    /// Lines closer than this fraction of a line height belong to the same paragraph.
    private static let maxLineGap: CGFloat = 0.6
    /// How far from a line (in line heights) the point may be and still pick that line.
    private static let pointTolerance: CGFloat = 0.8
    /// How far from a word (in line heights) the point may be and still pick that word.
    private static let wordTolerance: CGFloat = 0.4
    /// Lines must share at least this fraction of the narrower line's width to count as one column.
    private static let minHorizontalOverlap: CGFloat = 0.4

    /// - Returns: the paragraph's text in reading order, or `nil` when no text is near `point`.
    static func paragraph(in lines: [RecognizedTextLine], at point: CGPoint) -> String? {
        let usable = lines.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty && !$0.frame.isEmpty }
        guard let anchor = anchorIndex(in: usable, at: point) else { return nil }

        var group: Set<Int> = [anchor]
        var grew = true
        while grew {
            grew = false
            for index in usable.indices where !group.contains(index) {
                if group.contains(where: { areNeighbors(usable[$0], usable[index]) }) {
                    group.insert(index)
                    grew = true
                }
            }
        }
        let ordered = group
            .map { usable[$0] }
            .sorted { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }
        return join(ordered.map(\.text))
    }

    /// - Returns: the word under `point` (punctuation trimmed), or `nil` when no word is close enough.
    static func word(in lines: [RecognizedTextLine], at point: CGPoint) -> String? {
        let candidates = lines.flatMap(\.words).compactMap { word -> (text: String, distance: CGFloat)? in
            let text = word.text.trimmingCharacters(in: .punctuationCharacters.union(.whitespacesAndNewlines))
            guard !text.isEmpty, !word.frame.isEmpty else { return nil }
            let distance = distance(from: point, to: word.frame)
            return distance <= word.frame.height * wordTolerance ? (text, distance) : nil
        }
        return candidates.min { $0.distance < $1.distance }?.text
    }

    // MARK: - Private
    private static func anchorIndex(in lines: [RecognizedTextLine], at point: CGPoint) -> Int? {
        let candidates = lines.indices.compactMap { index -> (index: Int, distance: CGFloat)? in
            let frame = lines[index].frame
            let distance = distance(from: point, to: frame)
            return distance <= frame.height * pointTolerance ? (index, distance) : nil
        }
        return candidates.min { $0.distance < $1.distance }?.index
    }

    private static func distance(from point: CGPoint, to frame: CGRect) -> CGFloat {
        let dx = max(frame.minX - point.x, 0, point.x - frame.maxX)
        let dy = max(frame.minY - point.y, 0, point.y - frame.maxY)
        return (dx * dx + dy * dy).squareRoot()
    }

    private static func areNeighbors(_ first: RecognizedTextLine, _ second: RecognizedTextLine) -> Bool {
        let a = first.frame
        let b = second.frame
        let verticalGap = max(a.minY, b.minY) - min(a.maxY, b.maxY)
        guard verticalGap <= min(a.height, b.height) * maxLineGap else { return false }
        let overlap = min(a.maxX, b.maxX) - max(a.minX, b.minX)
        return overlap >= min(a.width, b.width) * minHorizontalOverlap
    }

    /// Joins lines with spaces; a hyphen at a line end followed by a lowercase letter is a word break.
    private static func join(_ texts: [String]) -> String {
        var result = ""
        for text in texts.map({ $0.trimmingCharacters(in: .whitespaces) }) {
            if result.isEmpty {
                result = text
            } else if result.hasSuffix("-"), text.first?.isLowercase == true {
                result.removeLast()
                result += text
            } else {
                result += " " + text
            }
        }
        return result
    }
}
