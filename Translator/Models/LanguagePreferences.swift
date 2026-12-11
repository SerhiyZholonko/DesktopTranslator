import Foundation

/// The languages the user last chose in the translator, restored at the next launch.
struct LanguagePreferences: Equatable, Sendable {
    enum Source: Equatable, Sendable {
        /// Nothing saved yet: the first launch picks a default.
        case unset
        /// The user chose "Detect language".
        case automatic
        case language(String)
    }

    var source: Source = .unset
    var targetID: String?
}
