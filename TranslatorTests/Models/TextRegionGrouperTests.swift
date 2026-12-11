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
}
