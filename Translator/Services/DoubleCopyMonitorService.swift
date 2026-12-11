import AppKit
import ApplicationServices

// MARK: - Protocol
/// Watches for ⌘C pressed twice in any app. Needs the Accessibility permission.
@MainActor
protocol DoubleCopyMonitorServiceProtocol: AnyObject {
    /// `true` when the user has allowed the app in System Settings → Privacy & Security → Accessibility.
    var isTrusted: Bool { get }
    /// Shows the system prompt that leads to the Accessibility settings.
    func requestPermission()
    /// Starts watching; `onTrigger` runs on the main actor after each double ⌘C. Replaces a previous handler.
    func start(onTrigger: @escaping @MainActor () -> Void)
    func stop()
}

// MARK: - Implementation
@MainActor
final class NSEventDoubleCopyMonitorService: DoubleCopyMonitorServiceProtocol {
    private static let cKeyCode: UInt16 = 8

    private var monitor: Any?
    private var detector = DoubleCopyDetector()

    var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    func requestPermission() {
        // The literal is kAXTrustedCheckOptionPrompt; the global constant is not concurrency-safe in Swift 6.
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    func start(onTrigger: @escaping @MainActor () -> Void) {
        stop()
        detector.reset()
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let isPlainCommandC = event.keyCode == Self.cKeyCode
                && event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command
                && !event.isARepeat
            guard isPlainCommandC else { return }
            let time = event.timestamp
            Task { @MainActor [weak self] in
                guard let self, self.detector.registerPress(at: time) else { return }
                onTrigger()
            }
        }
    }

    func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
    }
}
