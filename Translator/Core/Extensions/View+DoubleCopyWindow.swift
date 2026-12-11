import SwiftUI

extension View {
    /// Gives the coordinator a way to open the main window (`openWindow` is only available inside views).
    func attachDoubleCopyWindow(to coordinator: DoubleCopyCoordinator) -> some View {
        modifier(DoubleCopyWindowModifier(coordinator: coordinator))
    }
}

private struct DoubleCopyWindowModifier: ViewModifier {
    let coordinator: DoubleCopyCoordinator
    @Environment(\.openWindow) private var openWindow

    func body(content: Content) -> some View {
        content.task {
            coordinator.attach { openWindow(id: "main") }
        }
    }
}
