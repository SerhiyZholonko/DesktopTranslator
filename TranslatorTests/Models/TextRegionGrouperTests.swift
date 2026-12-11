import CoreGraphics
import Testing
@testable import Translator

@Suite("Text region grouper")
struct TextRegionGrouperTests {
    /// A 20 pt tall line starting at `y`, 300 pt wide, in the left column.
    private func line(_ text: String, y: CGFloat, x: CGFloat = 0, width: CGFloat = 300) -> RecognizedTextLine {
        RecognizedTextLine(text: text, frame: CGRect(x: x, y: y, width: width, height: 20))
    }

    @Test("a point on a single line returns that line")
    func singleLine() {
        let lines = [line("Hello world", y: 100)]

        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 50, y: 110)) == "Hello world")
    }

    @Test("lines of one paragraph are joined in reading order")
    func paragraphJoined() {
        let lines = [line("second line", y: 124), line("first line", y: 100), line("third line", y: 148)]

        let result = TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 50, y: 126))

        #expect(result == "first line second line third line")
    }

    @Test("a larger gap starts a new paragraph")
    func paragraphsSeparated() {
        let lines = [
            line("one a", y: 100), line("one b", y: 124),
            line("two a", y: 180), line("two b", y: 204)
        ]

        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 50, y: 110)) == "one a one b")
        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 50, y: 190)) == "two a two b")
    }

    @Test("lines in another column are not merged")
    func columnsSeparated() {
        let lines = [
            line("left a", y: 100, x: 0, width: 200), line("left b", y: 124, x: 0, width: 200),
            line("right a", y: 100, x: 400, width: 200), line("right b", y: 124, x: 400, width: 200)
        ]

        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 50, y: 110)) == "left a left b")
        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 450, y: 110)) == "right a right b")
    }

    @Test("a short last line stays in its paragraph")
    func shortLastLine() {
        let lines = [line("long enough line of text", y: 100), line("end.", y: 124, width: 40)]

        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 20, y: 110)) == "long enough line of text end.")
    }

    @Test("a point far from any text returns nil")
    func farFromText() {
        let lines = [line("Hello", y: 100)]

        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 50, y: 400)) == nil)
        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 900, y: 110)) == nil)
    }

    @Test("a point just outside a line still picks it")
    func nearALine() {
        let lines = [line("Hello", y: 100)]

        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 50, y: 128)) == "Hello")
    }

    @Test("between two paragraphs the nearer one wins")
    func nearestWins() {
        let lines = [line("upper", y: 100), line("lower", y: 160)]

        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 50, y: 124)) == "upper")
        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 50, y: 156)) == "lower")
    }

    @Test("a hyphen at a line end followed by a lowercase letter joins the word")
    func hyphenatedWord() {
        let lines = [line("trans-", y: 100), line("lation works", y: 124)]

        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 20, y: 110)) == "translation works")
    }

    @Test("a hyphen before an uppercase letter is kept")
    func hyphenKeptBeforeUppercase() {
        let lines = [line("well-", y: 100), line("Known fact", y: 124)]

        #expect(TextRegionGrouper.paragraph(in: lines, at: CGPoint(x: 20, y: 110)) == "well- Known fact")
    }

    @Test("empty input and blank lines return nil")
    func emptyInput() {
        #expect(TextRegionGrouper.paragraph(in: [], at: .zero) == nil)
        #expect(TextRegionGrouper.paragraph(in: [line("   ", y: 100)], at: CGPoint(x: 10, y: 110)) == nil)
    }

    // MARK: - Word

    /// A line whose words are laid out left to right, 60 pt wide each, starting at `x`.
    private func lineWithWords(_ words: [String], y: CGFloat, x: CGFloat = 0) -> RecognizedTextLine {
        let recognized = words.enumerated().map { index, text in
            RecognizedWord(text: text, frame: CGRect(x: x + CGFloat(index) * 70, y: y, width: 60, height: 20))
        }
        return RecognizedTextLine(
            text: words.joined(separator: " "),
            frame: CGRect(x: x, y: y, width: CGFloat(words.count) * 70, height: 20),
            words: recognized
        )
    }

    @Test("a point on a word returns that word")
    func wordUnderPoint() {
        let lines = [lineWithWords(["alpha", "beta", "gamma"], y: 100)]

        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 100, y: 110)) == "beta")
        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 10, y: 110)) == "alpha")
        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 200, y: 110)) == "gamma")
    }

    @Test("a point in the gap between words picks the nearer word")
    func wordInGap() {
        let lines = [lineWithWords(["alpha", "beta"], y: 100)]

        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 63, y: 110)) == "alpha")
        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 67, y: 110)) == "beta")
    }

    @Test("surrounding punctuation is trimmed from the word")
    func wordPunctuationTrimmed() {
        let lines = [lineWithWords(["“Hello,", "world!”"], y: 100)]

        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 10, y: 110)) == "Hello")
        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 100, y: 110)) == "world")
    }

    @Test("a point far from any word returns nil")
    func wordFarAway() {
        let lines = [lineWithWords(["alpha"], y: 100)]

        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 500, y: 110)) == nil)
        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 10, y: 300)) == nil)
    }

    @Test("lines without word boxes give no word")
    func wordWithoutBoxes() {
        #expect(TextRegionGrouper.word(in: [line("Hello", y: 100)], at: CGPoint(x: 10, y: 110)) == nil)
        #expect(TextRegionGrouper.word(in: [], at: .zero) == nil)
    }

    @Test("a word made only of punctuation is ignored")
    func wordPunctuationOnly() {
        let lines = [lineWithWords(["—"], y: 100)]

        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 10, y: 110)) == nil)
    }

    @Test("the word on the nearest line wins")
    func wordNearestLine() {
        let lines = [lineWithWords(["upper"], y: 100), lineWithWords(["lower"], y: 124)]

        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 10, y: 118)) == "upper")
        #expect(TextRegionGrouper.word(in: lines, at: CGPoint(x: 10, y: 128)) == "lower")
    }
}
