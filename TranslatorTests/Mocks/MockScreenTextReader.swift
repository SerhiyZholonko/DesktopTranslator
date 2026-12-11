import CoreGraphics
import Foundation
@testable import Translator

final class MockScreenTextReader: ScreenTextReaderProtocol, @unchecked Sendable {
    var hasPermission = true
    var paragraphToReturn: String?
    var errorToThrow: AppError?
    private(set) var requestedPoints: [CGPoint] = []
    private(set) var requestedScopes: [ScreenTextScope] = []
    private(set) var permissionRequests = 0

    func requestPermission() {
        permissionRequests += 1
    }

    func text(at point: CGPoint, scope: ScreenTextScope) async throws -> String? {
        requestedPoints.append(point)
        requestedScopes.append(scope)
        if let errorToThrow { throw errorToThrow }
        return paragraphToReturn
    }
}
