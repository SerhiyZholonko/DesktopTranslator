import CoreGraphics

/// One word found on screen. `frame` uses a top-left origin.
struct RecognizedWord: Equatable, Sendable {
    let text: String
    let frame: CGRect
}

/// One line of text found on screen. `frame` uses a top-left origin (y grows downward), like screen coordinates.
struct RecognizedTextLine: Equatable, Sendable {
    let text: String
    let frame: CGRect
    let words: [RecognizedWord]

    init(text: String, frame: CGRect, words: [RecognizedWord] = []) {
        self.text = text
        self.frame = frame
        self.words = words
    }
}
