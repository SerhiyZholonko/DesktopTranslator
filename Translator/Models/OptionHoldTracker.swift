import Foundation

/// What happened to an Option gesture.
enum OptionHoldChange: Equatable, Sendable {
    /// Option went down with no other modifier: a hold that translates a paragraph after a delay.
    case started
    /// Option went down right after a quick tap: translate one word at once.
    case startedWord
    /// Option was released.
    case ended
    /// Another modifier, a key or a click arrived while Option was held.
    case interrupted
    /// The cursor moved (the coordinator decides whether that matters).
    case cursorMoved
}

/// Turns modifier-flag changes and other input into gestures. Pure logic, so it is testable.
struct OptionHoldTracker: Sendable {
    /// A press shorter than this counts as a tap.
    static let maxTapDuration: TimeInterval = 0.25
    /// A second press this soon after a tap makes a double tap.
    static let doubleTapWindow: TimeInterval = 0.4

    private(set) var isHolding = false
    /// After an interruption the gesture stays disarmed until all modifiers are released,
    /// so letting go of Shift while Option is still down does not start a new hold.
    private var isArmed = true
    private var pressTime: TimeInterval = 0
    private var isWordPress = false
    private var lastTapEnd: TimeInterval?

    /// - Parameters:
    ///   - optionDown: Option is currently pressed.
    ///   - otherModifiersDown: Command, Control or Shift is pressed too.
    ///   - time: monotonic event time in seconds.
    mutating func modifiersChanged(
        optionDown: Bool,
        otherModifiersDown: Bool,
        at time: TimeInterval
    ) -> OptionHoldChange? {
        if !optionDown && !otherModifiersDown {
            isArmed = true
        }
        if isHolding {
            if !optionDown {
                finishPress(at: time)
                return .ended
            }
            if otherModifiersDown {
                isHolding = false
                isArmed = false
                lastTapEnd = nil
                return .interrupted
            }
            return nil
        }
        guard optionDown, !otherModifiersDown, isArmed else { return nil }
        isHolding = true
        pressTime = time
        if let lastTapEnd, time - lastTapEnd <= Self.doubleTapWindow {
            self.lastTapEnd = nil
            isWordPress = true
            return .startedWord
        }
        isWordPress = false
        return .started
    }

    /// A key press or a click means the user is doing something else: it ends a hold and breaks a double tap.
    mutating func otherInputOccurred() -> OptionHoldChange? {
        lastTapEnd = nil
        guard isHolding else { return nil }
        isHolding = false
        isArmed = false
        return .interrupted
    }

    private mutating func finishPress(at time: TimeInterval) {
        isHolding = false
        // The press that made a double tap never starts another one.
        lastTapEnd = (!isWordPress && time - pressTime <= Self.maxTapDuration) ? time : nil
        isWordPress = false
    }
}
