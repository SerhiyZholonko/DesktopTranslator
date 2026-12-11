import AppKit

// MARK: - Protocol
/// Watches for "Option held alone" in any app. Needs the Accessibility permission.
@MainActor
protocol OptionHoldMonitorServiceProtocol: AnyObject {
    /// Starts watching; `onChange` runs on the main actor. Replaces a previous handler.
    func start(onChange: @escaping @MainActor (OptionHoldChange) -> Void)
    func stop()
}

// MARK: - Implementation
@MainActor
final class NSEventOptionHoldMonitorService: OptionHoldMonitorServiceProtocol {
    private var monitors: [Any] = []
    private var tracker = OptionHoldTracker()

    func start(onChange: @escaping @MainActor (OptionHoldChange) -> Void) {
        stop()
        tracker = OptionHoldTracker()

        let modifiers = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let optionDown = flags.contains(.option)
            let others = !flags.intersection([.command, .control, .shift]).isEmpty
            let time = event.timestamp
            Task { @MainActor [weak self] in
                guard let change = self?.tracker.modifiersChanged(
                    optionDown: optionDown,
                    otherModifiersDown: others,
                    at: time
                ) else { return }
                onChange(change)
            }
        }
        let input = NSEvent.addGlobalMonitorForEvents(
            matching: [.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let change = self?.tracker.otherInputOccurred() else { return }
                onChange(change)
            }
        }
        let movement = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { _ in
            Task { @MainActor in onChange(.cursorMoved) }
        }
        monitors = [modifiers, input, movement].compactMap { $0 }
    }

    func stop() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
    }
}
