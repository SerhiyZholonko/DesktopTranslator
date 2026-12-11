import Foundation
@testable import Translator

@MainActor
final class MockOptionHoldMonitorService: OptionHoldMonitorServiceProtocol {
    private(set) var isRunning = false
    private var handler: (@MainActor (OptionHoldChange) -> Void)?

    func start(onChange: @escaping @MainActor (OptionHoldChange) -> Void) {
        handler = onChange
        isRunning = true
    }

    func stop() {
        handler = nil
        isRunning = false
    }

    /// Simulates a gesture change coming from the system.
    func send(_ change: OptionHoldChange) {
        handler?(change)
    }
}
