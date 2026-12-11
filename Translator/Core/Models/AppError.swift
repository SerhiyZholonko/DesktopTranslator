import Foundation

enum AppError: LocalizedError, Equatable {
    case emptyInput
    case sameLanguage
    case languageNotDetected
    case languageNotInstalled(String)
    case unsupportedLanguagePair
    case speechUnavailable(String)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .emptyInput: "Enter some text to translate."
        case .sameLanguage: "Source and target languages are the same."
        case .languageNotDetected: "Could not detect the language of the text."
        case .languageNotInstalled(let pair): "Language pack is not downloaded: \(pair)."
        case .unsupportedLanguagePair: "This language pair is not supported."
        case .speechUnavailable(let language): "No voice is installed for \(language)."
        case .unknown(let message): message
        }
    }
}
