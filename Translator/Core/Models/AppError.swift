import Foundation

enum AppError: LocalizedError, Equatable {
    case emptyInput
    case sameLanguage
    case languageNotDetected
    case languageNotInstalled(String)
    case unsupportedLanguagePair
    case speechUnavailable(String)
    case screenRecordingDenied
    case screenReadFailed(String)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .emptyInput: String(localized: "Enter some text to translate.")
        case .sameLanguage: String(localized: "Source and target languages are the same.")
        case .languageNotDetected: String(localized: "Could not detect the language of the text.")
        case .languageNotInstalled(let pair): String(localized: "Language pack is not downloaded: \(pair).")
        case .unsupportedLanguagePair: String(localized: "This language pair is not supported.")
        case .speechUnavailable(let language): String(localized: "No voice is installed for \(language).")
        case .screenRecordingDenied:
            String(localized: "Allow Translator in Privacy & Security → Screen Recording.")
        case .screenReadFailed(let reason): String(localized: "Could not read text from the screen: \(reason)")
        case .unknown(let message): message
        }
    }
}
