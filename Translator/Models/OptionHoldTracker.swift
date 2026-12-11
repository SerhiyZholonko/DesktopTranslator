import Foundation

/// What happened to a "hold Option alone" gesture.
enum OptionHoldChange: Equatable, Sendable {
    /// Option went down with no other modifier.
    case started
    /// Option was released.
    case ended
    /// Another modifier, a key or a click arrived while Option was held.
    case interrupted
    /// The cursor moved (the coordinator decides whether that matters).
    case cursorMoved
}

/// Turns modifier-flag changes and other input into hold changes. Pure logic, so it is testable.
struct OptionHoldTracker: Sendable {
    private(set) var isHolding = false
    /// After an interruption the gesture stays disarmed until all modifiers are released,
    /// so letting go of Shift while Option is still down does not start a new hold.
    private var isArmed = true

    /// - Parameters:
    ///   - optionDown: Option is currently pressed.
    ///   - otherModifiersDown: Command, Control or Shift is pressed too.
    mutating func modifiersChanged(optionDown: Bool, otherModifiersDown: Bool) -> OptionHoldChange? {
        if !optionDown && !otherModifiersDown {
            isArmed = true
        }
        if isHolding {
            if !optionDown {
                isHolding = false
                return .ended
            }
            if otherModifiersDown {
                isHolding = false
                isArmed = false
                return .interrupted
            }
            return nil
        }
        guard optionDown, !otherModifiersDown, isArmed else { return nil }
        isHolding = true
        return .started
    }

    /// A key press or a click while Option is held means the user is doing something else.
    mutating func otherInputOccurred() -> OptionHoldChange? {
        guard isHolding else { return nil }
        isHolding = false
        isArmed = false
        return .interrupted
    }
}
