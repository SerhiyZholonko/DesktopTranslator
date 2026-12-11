import AppKit
import SwiftUI

// MARK: - Protocol
/// Shows a small floating panel with a translation next to the cursor.
@MainActor
protocol HoverPanelPresenterProtocol: AnyObject {
    var isVisible: Bool { get }
    /// - Parameter mouse: the cursor in AppKit screen coordinates (bottom-left origin).
    func show(_ content: HoverPanelContent, near mouse: CGPoint)
    func hide()
}

// MARK: - Implementation
@MainActor
final class NSPanelHoverPresenter: HoverPanelPresenterProtocol {
    private static let width: CGFloat = 420
    private static let offset: CGFloat = 14

    private var panel: NSPanel?
    private var hostingView: NSHostingView<HoverTranslationView>?

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    func show(_ content: HoverPanelContent, near mouse: CGPoint) {
        let panel = panel ?? makePanel()
        hostingView?.rootView = HoverTranslationView(content: content)
        let size = hostingView?.fittingSize ?? CGSize(width: Self.width, height: 60)
        panel.setFrame(frame(for: size, near: mouse), display: true)
        // The panel never takes focus: the app being read stays active.
        panel.orderFrontRegardless()
    }

    func hide() {
        panel?.orderOut(nil)
    }

    // MARK: - Private
    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: CGRect(x: 0, y: 0, width: Self.width, height: 60),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        let hosting = NSHostingView(rootView: HoverTranslationView(content: .loading))
        panel.contentView = hosting
        hostingView = hosting
        self.panel = panel
        return panel
    }

    /// Below and to the right of the cursor, moved back inside the screen when it would overflow.
    private func frame(for size: CGSize, near mouse: CGPoint) -> CGRect {
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        var origin = CGPoint(x: mouse.x + Self.offset, y: mouse.y - Self.offset - size.height)
        if origin.x + size.width > visible.maxX { origin.x = mouse.x - Self.offset - size.width }
        if origin.y < visible.minY { origin.y = mouse.y + Self.offset }
        origin.x = min(max(origin.x, visible.minX), visible.maxX - size.width)
        origin.y = min(max(origin.y, visible.minY), visible.maxY - size.height)
        return CGRect(origin: origin, size: size)
    }
}
