import CoreGraphics

/// One line of text found on screen. `frame` uses a top-left origin (y grows downward), like screen coordinates.
struct RecognizedTextLine: Equatable, Sendable {
    let text: String
    let frame: CGRect
}
