import AppKit
import CoreGraphics
import ScreenCaptureKit
import Vision

// MARK: - Protocol
/// Reads the paragraph of on-screen text under a point. Needs the Screen Recording permission.
protocol ScreenTextReaderProtocol: Sendable {
    /// `true` when the user has allowed the app in System Settings → Privacy & Security → Screen Recording.
    var hasPermission: Bool { get }
    /// Shows the system prompt that leads to the Screen Recording settings.
    func requestPermission()
    /// - Parameter point: global screen coordinates with a top-left origin (like `CGEvent.location`).
    /// - Returns: the paragraph under the point, or `nil` when there is no text there.
    func paragraph(at point: CGPoint) async throws -> String?
}

// MARK: - Implementation
/// Captures a region around the point with ScreenCaptureKit and recognizes its text with Vision.
struct ScreenCaptureTextReader: ScreenTextReaderProtocol {
    /// Area around the point that is captured and read, in points.
    private static let captureSize = CGSize(width: 900, height: 500)

    var hasPermission: Bool {
        CGPreflightScreenCaptureAccess()
    }

    func requestPermission() {
        _ = CGRequestScreenCaptureAccess()
    }

    func paragraph(at point: CGPoint) async throws -> String? {
        guard hasPermission else { throw AppError.screenRecordingDenied }
        do {
            let capture = try await captureRegion(around: point)
            let lines = try recognizeLines(in: capture.image, region: capture.region)
            return TextRegionGrouper.paragraph(in: lines, at: point)
        } catch let error as AppError {
            throw error
        } catch {
            throw AppError.screenReadFailed(error.localizedDescription)
        }
    }

    // MARK: - Capture
    private struct Capture {
        let image: CGImage
        /// The captured area in global screen coordinates (top-left origin).
        let region: CGRect
    }

    private func captureRegion(around point: CGPoint) async throws -> Capture {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let display = content.displays.first(where: { $0.frame.contains(point) }) else {
            throw AppError.screenReadFailed(String(localized: "no screen under the cursor"))
        }
        let ownApps = content.applications.filter { $0.bundleIdentifier == Bundle.main.bundleIdentifier }
        let filter = SCContentFilter(display: display, excludingApplications: ownApps, exceptingWindows: [])

        let size = Self.captureSize
        let wanted = CGRect(
            x: point.x - size.width / 2 - display.frame.minX,
            y: point.y - size.height / 2 - display.frame.minY,
            width: size.width,
            height: size.height
        )
        let local = wanted.intersection(CGRect(x: 0, y: 0, width: display.frame.width, height: display.frame.height))
        guard !local.isEmpty else {
            throw AppError.screenReadFailed(String(localized: "nothing to capture"))
        }

        let scale = CGFloat(filter.pointPixelScale)
        let configuration = SCStreamConfiguration()
        configuration.sourceRect = local
        configuration.width = Int(local.width * scale)
        configuration.height = Int(local.height * scale)
        configuration.showsCursor = false

        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
        let region = local.offsetBy(dx: display.frame.minX, dy: display.frame.minY)
        return Capture(image: image, region: region)
    }

    // MARK: - Recognition
    private func recognizeLines(in image: CGImage, region: CGRect) throws -> [RecognizedTextLine] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        try VNImageRequestHandler(cgImage: image).perform([request])

        return (request.results ?? []).compactMap { observation in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            // Vision boxes are normalized with a bottom-left origin; screen coordinates are top-left.
            let box = observation.boundingBox
            let frame = CGRect(
                x: region.minX + box.minX * region.width,
                y: region.minY + (1 - box.maxY) * region.height,
                width: box.width * region.width,
                height: box.height * region.height
            )
            return RecognizedTextLine(text: text, frame: frame)
        }
    }
}
