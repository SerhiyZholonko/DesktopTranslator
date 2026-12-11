import AppKit
import Factory
import Observation

/// Holding Option over text translates the paragraph under the cursor, and double-tapping Option translates
/// the word, into a floating panel.
/// Runs only while the feature is on and both permissions (Accessibility, Screen Recording) are granted.
@MainActor
final class HoverTranslationCoordinator {
    /// The hold that is waiting for its delay or reading/translating; `nil` when idle.
    private(set) var activeTask: Task<Void, Never>?

    @ObservationIgnored @Injected(\.optionHoldMonitorService) private var monitor
    @ObservationIgnored @Injected(\.screenTextReader) private var reader
    @ObservationIgnored @Injected(\.translationService) private var translation
    @ObservationIgnored @Injected(\.hoverPanelPresenter) private var panel

    /// The cursor may drift this far (in points) from where the translation started before the panel closes.
    private static let moveTolerance: CGFloat = 60

    private let holdDelay: Duration
    private let targetLanguage: @MainActor () async -> TranslationLanguage?
    private let sourceLanguage: @MainActor () -> TranslationLanguage?
    private let mouseLocation: @MainActor () -> CGPoint
    private let primaryScreenHeight: @MainActor () -> CGFloat
    private var anchor: CGPoint?
    private var activationTask: Task<Void, Never>?

    /// - Parameters:
    ///   - holdDelay: how long Option must stay down before the translation starts.
    ///   - targetLanguage: the language to translate into (the main translator's current target).
    ///   - sourceLanguage: the language chosen in the main translator, or `nil` for automatic detection.
    ///     With automatic detection English is assumed, because detecting a single word is unreliable.
    init(
        holdDelay: Duration = .milliseconds(400),
        targetLanguage: @escaping @MainActor () async -> TranslationLanguage?,
        sourceLanguage: @escaping @MainActor () -> TranslationLanguage? = { nil },
        mouseLocation: @escaping @MainActor () -> CGPoint = { NSEvent.mouseLocation },
        primaryScreenHeight: @escaping @MainActor () -> CGFloat = { NSScreen.screens.first?.frame.height ?? 0 }
    ) {
        self.holdDelay = holdDelay
        self.targetLanguage = targetLanguage
        self.sourceLanguage = sourceLanguage
        self.mouseLocation = mouseLocation
        self.primaryScreenHeight = primaryScreenHeight
    }

    deinit {
        activationTask?.cancel()
        activeTask?.cancel()
    }

    // MARK: - Setup
    /// Starts or stops the monitor now and again whenever the settings change.
    /// Permissions can be granted in System Settings, so they are re-read when the app becomes active.
    func observe(_ settings: SettingsViewModel) {
        update(isEnabled: Self.isActive(settings))
        withObservationTracking {
            _ = Self.isActive(settings)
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
                settings?.refreshScreenRecording()
            }
        }
    }

    func update(isEnabled: Bool) {
        if isEnabled {
            monitor.start { [weak self] change in
                self?.handle(change)
            }
        } else {
            monitor.stop()
            cancelAndHide()
        }
    }

    // MARK: - Handling
    func handle(_ change: OptionHoldChange) {
        switch change {
        case .started:
            activeTask?.cancel()
            activeTask = Task { [weak self] in
                guard let self else { return }
                do {
                    try await Task.sleep(for: self.holdDelay)
                } catch {
                    return
                }
                await self.translateUnderCursor()
            }
        case .startedWord:
            // A double tap is deliberate, so there is no delay.
            activeTask?.cancel()
            activeTask = Task { [weak self] in
                await self?.translateUnderCursor(scope: .word)
            }
        case .ended, .interrupted:
            cancelAndHide()
        case .cursorMoved:
            guard panel.isVisible, let anchor else { return }
            let mouse = mouseLocation()
            if hypot(mouse.x - anchor.x, mouse.y - anchor.y) > Self.moveTolerance {
                cancelAndHide()
            }
        }
    }

    func translateUnderCursor(scope: ScreenTextScope = .paragraph) async {
        let mouse = mouseLocation()
        anchor = mouse
        // Vision and ScreenCaptureKit use a top-left origin; AppKit's mouse position has a bottom-left one.
        let screenPoint = CGPoint(x: mouse.x, y: primaryScreenHeight() - mouse.y)
        guard let target = await targetLanguage() else { return }
        do {
            guard let text = try await reader.text(at: screenPoint, scope: scope) else { return }
            guard !Task.isCancelled else { return }
            panel.show(.loading, near: mouse)
            let result = try await translation.translate(text, from: source(for: target), to: target)
            guard !Task.isCancelled else { return }
            panel.show(.translation(result.translatedText), near: mouse)
        } catch {
            guard !Task.isCancelled, !(error is CancellationError) else { return }
            panel.show(.message(error.localizedDescription), near: mouse)
        }
    }

    // MARK: - Private
    /// The language chosen in the main translator, else English; `nil` (detect) only when the target is English,
    /// since translating English into English is pointless.
    private func source(for target: TranslationLanguage) -> TranslationLanguage? {
        if let selected = sourceLanguage() { return selected }
        let english = TranslationLanguage(Locale.Language(identifier: "en"))
        return english.id == target.id ? nil : english
    }

    private static func isActive(_ settings: SettingsViewModel) -> Bool {
        settings.translateOnHover && settings.isAccessibilityTrusted && settings.hasScreenRecordingPermission
    }

    private func cancelAndHide() {
        activeTask?.cancel()
        activeTask = nil
        anchor = nil
        panel.hide()
    }
}
