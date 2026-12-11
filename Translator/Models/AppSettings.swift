import Foundation

struct AppSettings: Equatable, Sendable {
    var showInMenuBar: Bool
    var showInDock: Bool
    /// Translate the selection when ⌘C is pressed twice in a row (needs the Accessibility permission).
    var translateOnDoubleCopy: Bool = false

    static let `default` = AppSettings(showInMenuBar: true, showInDock: true, translateOnDoubleCopy: false)

    /// At least one entry point must stay visible, otherwise the app becomes unreachable.
    var isValid: Bool {
        showInMenuBar || showInDock
    }
}
