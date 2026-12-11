import CoreGraphics
import Foundation
@testable import Translator

final class MockScreenTextReader: ScreenTextReaderProtocol, @unchecked Sendable {
    var hasPermission = true
    var paragraphToReturn: String?
    var errorToThrow: AppError?
    private(set) var requestedPoints: [CGPoint] = []
    private(set) var permissionRequests = 0

    func requestPermission() {
        permissionRequests += 1
    }

    func paragraph(at point: CGPoint) async throws -> String? {
        requestedPoints.append(point)
        if let errorToThrow { throw errorToThrow }
        return paragraphToReturn
    }
}
