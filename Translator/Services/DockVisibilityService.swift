import AppKit

// MARK: - Protocol
@MainActor
protocol DockVisibilityServiceProtocol: AnyObject {
    /// Shows or hides the app icon in the Dock (and the app's own menu bar).
    func setVisible(_ isVisible: Bool)
}

// MARK: - Implementation
@MainActor
final class AppKitDockVisibilityService: DockVisibilityServiceProtocol {
    func setVisible(_ isVisible: Bool) {
        let app = NSApplication.shared
        app.setActivationPolicy(isVisible ? .regular : .accessory)
        // Changing the policy deactivates the app; bring it back so the Settings window stays usable.
        app.activate()
    }
}
