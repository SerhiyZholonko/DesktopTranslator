import Foundation

/// What the floating hover panel shows.
enum HoverPanelContent: Equatable, Sendable {
    case loading
    case translation(String)
    case message(String)
}
