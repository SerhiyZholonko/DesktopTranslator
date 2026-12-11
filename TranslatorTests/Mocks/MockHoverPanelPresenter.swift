import CoreGraphics
import Foundation
@testable import Translator

@MainActor
final class MockHoverPanelPresenter: HoverPanelPresenterProtocol {
    private(set) var isVisible = false
    private(set) var shown: [(content: HoverPanelContent, mouse: CGPoint)] = []
    private(set) var hideCount = 0

    var lastContent: HoverPanelContent? { shown.last?.content }

    func show(_ content: HoverPanelContent, near mouse: CGPoint) {
        shown.append((content, mouse))
        isVisible = true
    }

    func hide() {
        hideCount += 1
        isVisible = false
    }
}
