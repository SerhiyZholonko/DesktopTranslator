import AppKit
import CoreGraphics
import ScreenCaptureKit
import Vision

// MARK: - Protocol
/// How much text to read around the point.
enum ScreenTextScope: Sendable {
    case paragraph
    case word
}

/// Reads the paragraph or word of on-screen text under a point. Needs the Screen Recording permission.
protocol ScreenTextReaderProtocol: Sendable {
    /// `true` when the user has allowed the app in System Settings → Privacy & Security → Screen Recording.
    var hasPermission: Bool { get }
    /// Shows the system prompt that leads to the Screen Recording settings.
    func requestPermission()
    /// - Parameter point: global screen coordinates with a top-left origin (like `CGEvent.location`).
    /// - Returns: the paragraph or word under the point, or `nil` when there is no text there.
    func text(at point: CGPoint, scope: ScreenTextScope) async throws -> String?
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

    func text(at point: CGPoint, scope: ScreenTextScope) async throws -> String? {
        guard hasPermission else { throw AppError.screenRecordingDenied }
        do {
            let capture = try await captureRegion(around: point)
            let lines = try recognizeLines(in: capture.image, region: capture.region)
            switch scope {
            case .paragraph: return TextRegionGrouper.paragraph(in: lines, at: point)
            case .word: return TextRegionGrouper.word(in: lines, at: point)
            }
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
            guard let candidate = observation.topCandidates(1).first else { return nil }
            return RecognizedTextLine(
                text: candidate.string,
                frame: Self.screenFrame(of: observation.boundingBox, in: region),
                words: Self.words(of: candidate, in: region)
            )
        }
    }

    /// Vision boxes are normalized with a bottom-left origin; screen coordinates are top-left.
    private static func screenFrame(of box: CGRect, in region: CGRect) -> CGRect {
        CGRect(
            x: region.minX + box.minX * region.width,
            y: region.minY + (1 - box.maxY) * region.height,
            width: box.width * region.width,
            height: box.height * region.height
        )
    }

    private static func words(of candidate: VNRecognizedText, in region: CGRect) -> [RecognizedWord] {
        var words: [RecognizedWord] = []
        let text = candidate.string
        text.enumerateSubstrings(in: text.startIndex..., options: .byWords) { substring, range, _, _ in
            guard let substring else { return }
            do {
                guard let box = try candidate.boundingBox(for: range) else { return }
                words.append(RecognizedWord(text: substring, frame: screenFrame(of: box.boundingBox, in: region)))
            } catch {
                // A word without a box cannot be picked by position; the rest of the line still works.
                return
            }
        }
        return words
    }
}
