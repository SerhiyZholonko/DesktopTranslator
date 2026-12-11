import AppKit
import Factory
import Observation

/// Turns a double ⌘C into "show the translator with the copied text".
/// Watches the settings: the monitor runs only while the feature is on and the permission is granted.
@MainActor
@Observable
final class DoubleCopyCoordinator {
    /// Incremented on every handled double copy, so views can react (e.g. switch to the Translate screen).
    private(set) var requestCount = 0

    @ObservationIgnored @Injected(\.doubleCopyMonitorService) private var monitor
    @ObservationIgnored private let readClipboard: @MainActor () -> String?
    @ObservationIgnored private let settleDelay: Duration
    @ObservationIgnored private let onText: @MainActor (String) -> Void
    @ObservationIgnored private var showWindow: (@MainActor () -> Void)?
    @ObservationIgnored private var activationTask: Task<Void, Never>?

    /// - Parameters:
    ///   - settleDelay: pause between the second ⌘C and reading the clipboard, so the copy has landed.
    ///   - onText: receives the copied text (already trimmed, never empty).
    init(
        settleDelay: Duration = .milliseconds(100),
        readClipboard: @escaping @MainActor () -> String? = { NSPasteboard.general.string(forType: .string) },
        onText: @escaping @MainActor (String) -> Void
    ) {
        self.settleDelay = settleDelay
        self.readClipboard = readClipboard
        self.onText = onText
    }

    deinit {
        activationTask?.cancel()
    }

    // MARK: - Setup
    /// The way to open the main window; set from a view, because only views can read `openWindow`.
    func attach(showWindow: @escaping @MainActor () -> Void) {
        self.showWindow = showWindow
    }

    /// Starts or stops the monitor now and again whenever the settings change.
    /// The permission can be granted in System Settings, so it is re-read when the app becomes active.
    func observe(_ settings: SettingsViewModel) {
        update(isEnabled: settings.translateOnDoubleCopy && settings.isAccessibilityTrusted)
        withObservationTracking {
            _ = settings.translateOnDoubleCopy
            _ = settings.isAccessibilityTrusted
        } onChange: { [weak self, weak settings] in
            Task { @MainActor [weak self, weak settings] in
                guard let self, let settings else { return }
                self.observe(settings)
            }
        }
        guard activationTask == nil else { return }
        activationTask = Task { @MainActor [weak settings] in
            let center = NotificationCenter.default
            for await _ in center.notifications(named: NSApplication.didBecomeActiveNotification) {
                settings?.refreshAccessibility()
            }
        }
    }

    func update(isEnabled: Bool) {
        if isEnabled {
            monitor.start { [weak self] in
                Task { [weak self] in await self?.handleDoubleCopy() }
            }
        } else {
            monitor.stop()
        }
    }

    // MARK: - Handling
    func handleDoubleCopy() async {
        do {
            try await Task.sleep(for: settleDelay)
        } catch {
            return
        }
        guard let text = readClipboard()?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
            return
        }
        onText(text)
        requestCount += 1
        showWindow?()
        NSApplication.shared.activate()
    }
}
