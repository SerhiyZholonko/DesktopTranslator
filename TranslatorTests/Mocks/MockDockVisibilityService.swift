import Foundation
@testable import Translator

@MainActor
final class MockDockVisibilityService: DockVisibilityServiceProtocol {
    private(set) var calls: [Bool] = []

    func setVisible(_ isVisible: Bool) {
        calls.append(isVisible)
    }
}
