import AppKit

/// Keeps the app alive (and its menu bar icon visible) after the last window is closed.
/// The app quits only explicitly: ⌘Q or the "Quit" button in the menu bar popover.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Stop the system from terminating an idle app that has no visible windows.
        ProcessInfo.processInfo.disableAutomaticTermination("Menu bar translator stays available")
        ProcessInfo.processInfo.disableSuddenTermination()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
