import Foundation
@testable import Translator

final class MockLaunchAtLoginService: LaunchAtLoginServiceProtocol, @unchecked Sendable {
    struct Failure: LocalizedError {
        var errorDescription: String? { "Login item failure" }
    }

    var isEnabled = false
    var requiresApproval = false
    var shouldThrow = false
    private(set) var calls: [Bool] = []

    func setEnabled(_ isEnabled: Bool) throws {
        calls.append(isEnabled)
        if shouldThrow { throw Failure() }
        self.isEnabled = isEnabled
    }
}
