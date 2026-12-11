import Foundation

enum LanguageAvailabilityStatus: Equatable, Sendable {
    case installed
    case downloadRequired
    case unsupported
}
