import Foundation

/// Recognizes "the same key pressed twice quickly". Pure logic, so it is testable without real key events.
struct DoubleCopyDetector: Sendable {
    /// Maximum gap between the two presses.
    let interval: TimeInterval
    private var lastPress: TimeInterval?

    init(interval: TimeInterval = 0.5) {
        self.interval = interval
    }

    /// Registers a press at `time` (seconds, monotonic). Returns `true` on the second press of a pair.
    /// A third quick press starts a new pair instead of triggering again.
    mutating func registerPress(at time: TimeInterval) -> Bool {
        defer { lastPress = isDouble(at: time) ? nil : time }
        return isDouble(at: time)
    }

    mutating func reset() {
        lastPress = nil
    }

    private func isDouble(at time: TimeInterval) -> Bool {
        guard let lastPress else { return false }
        let gap = time - lastPress
        return gap >= 0 && gap <= interval
    }
}
