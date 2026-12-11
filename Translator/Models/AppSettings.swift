import Foundation

struct AppSettings: Equatable, Sendable {
    var showInMenuBar: Bool
    var showInDock: Bool

    static let `default` = AppSettings(showInMenuBar: true, showInDock: true)

    /// At least one entry point must stay visible, otherwise the app becomes unreachable.
    var isValid: Bool {
        showInMenuBar || showInDock
    }
}
