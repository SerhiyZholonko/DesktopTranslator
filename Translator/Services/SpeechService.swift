import AVFoundation
import Foundation

// MARK: - Protocol
@MainActor
protocol SpeechServiceProtocol: AnyObject {
    /// Returns when the speech finishes or is stopped. Throws if no voice exists for the language.
    func speak(_ text: String, language: TranslationLanguage) async throws
    func stop()
}

// MARK: - Implementation
@MainActor
final class AVSpeechService: NSObject, SpeechServiceProtocol {
    private let synthesizer = AVSpeechSynthesizer()
    private var continuation: CheckedContinuation<Void, Never>?
    private var currentUtterance: ObjectIdentifier?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, language: TranslationLanguage) async throws {
        stop()
        guard let voice = Self.voice(for: language) else {
            throw AppError.speechUnavailable(language.displayName)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        currentUtterance = ObjectIdentifier(utterance)
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            synthesizer.speak(utterance)
        }
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        finish(ifMatching: nil)
    }

    // MARK: - Private
    /// Resumes the waiting `speak`. A late delegate callback of an older utterance must not end a newer one.
    fileprivate func finish(ifMatching utterance: ObjectIdentifier?) {
        if let utterance, utterance != currentUtterance { return }
        currentUtterance = nil
        continuation?.resume()
        continuation = nil
    }

    private static func voice(for language: TranslationLanguage) -> AVSpeechSynthesisVoice? {
        if let exact = AVSpeechSynthesisVoice(language: language.id) { return exact }
        let code = language.language.languageCode
        return AVSpeechSynthesisVoice.speechVoices().first {
            Locale.Language(identifier: $0.language).languageCode == code
        }
    }
}

// MARK: - AVSpeechSynthesizerDelegate
extension AVSpeechService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.finish(ifMatching: id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.finish(ifMatching: id) }
    }
}
