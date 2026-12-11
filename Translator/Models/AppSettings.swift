import Foundation

struct AppSettings: Equatable, Sendable {
    var showInMenuBar: Bool
    var showInDock: Bool
    /// Translate the selection when ⌘C is pressed twice in a row (needs the Accessibility permission).
    var translateOnDoubleCopy: Bool = false
    /// Translate the paragraph under the cursor while Option is held (needs Screen Recording and Accessibility).
    var translateOnHover: Bool = false

    static let `default` = AppSettings(
        showInMenuBar: true,
        showInDock: true,
        translateOnDoubleCopy: false,
        translateOnHover: false
    )

    /// At least one entry point must stay visible, otherwise the app becomes unreachable.
    var isValid: Bool {
        showInMenuBar || showInDock
    }
}
