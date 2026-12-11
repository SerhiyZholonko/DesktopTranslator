import AppKit
import ApplicationServices
import os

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
    private static let log = Logger(subsystem: "com.serhii.Translator", category: "doubleCopy")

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
                guard let self else { return }
                guard self.detector.registerPress(at: time) else { return }
                onTrigger()
            }
        }
        let installed = monitor != nil
        let trusted = isTrusted
        Self.log.notice("monitor started: installed \(installed, privacy: .public), trusted \(trusted, privacy: .public)")
    }

    func stop() {
        if monitor != nil { Self.log.notice("monitor stopped") }
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
    }
}
