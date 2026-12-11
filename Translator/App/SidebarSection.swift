import Foundation

enum SidebarSection: String, CaseIterable, Identifiable {
    case translate
    case history
    case favorites

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .translate: "Translate"
        case .history: "History"
        case .favorites: "Favorites"
        }
    }

    var systemImage: String {
        switch self {
        case .translate: "character.bubble"
        case .history: "clock"
        case .favorites: "star"
        }
    }
}
