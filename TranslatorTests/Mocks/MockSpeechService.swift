import Foundation
@testable import Translator

@MainActor
final class MockSpeechService: SpeechServiceProtocol {
    var errorToThrow: (any Error)?
    /// When true, `speak` suspends until `stop()` is called (simulates a long utterance).
    var holdsUntilStopped = false
    var onSpeak: (@MainActor () -> Void)?
    private(set) var spokenTexts: [String] = []
    private(set) var spokenLanguages: [TranslationLanguage] = []
    private(set) var stopCallCount = 0
    private(set) var isWaiting = false
    private var continuation: CheckedContinuation<Void, Never>?

    func speak(_ text: String, language: TranslationLanguage) async throws {
        spokenTexts.append(text)
        spokenLanguages.append(language)
        onSpeak?()
        if let errorToThrow { throw errorToThrow }
        guard holdsUntilStopped else { return }
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            isWaiting = true
        }
        isWaiting = false
    }

    func stop() {
        stopCallCount += 1
        continuation?.resume()
        continuation = nil
    }
}
