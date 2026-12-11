import Foundation
@testable import Translator

@MainActor
final class MockDoubleCopyMonitorService: DoubleCopyMonitorServiceProtocol {
    var isTrusted = false
    private(set) var permissionRequests = 0
    private(set) var isRunning = false
    private var handler: (@MainActor () -> Void)?

    func requestPermission() {
        permissionRequests += 1
    }

    func start(onTrigger: @escaping @MainActor () -> Void) {
        handler = onTrigger
        isRunning = true
    }

    func stop() {
        handler = nil
        isRunning = false
    }

    /// Simulates the user pressing ⌘C twice.
    func fire() {
        handler?()
    }
}
