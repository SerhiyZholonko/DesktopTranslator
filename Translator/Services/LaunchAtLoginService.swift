import ServiceManagement

// MARK: - Protocol
/// Registers the app as a login item. The system is the source of truth: the user can also change it
/// in System Settings → General → Login Items, so the state is always read back, never cached.
protocol LaunchAtLoginServiceProtocol {
    /// `true` when the app is registered and will start at login.
    var isEnabled: Bool { get }
    /// `true` when the app is registered but the user still has to approve it in System Settings.
    var requiresApproval: Bool { get }
    func setEnabled(_ isEnabled: Bool) throws
}

// MARK: - Implementation
struct SMAppLaunchAtLoginService: LaunchAtLoginServiceProtocol {
    var isEnabled: Bool { SMAppService.mainApp.status == .enabled }
    var requiresApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    func setEnabled(_ isEnabled: Bool) throws {
        if isEnabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
