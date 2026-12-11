import AppKit

extension NSPasteboard {
    /// Replaces the pasteboard contents with a plain string.
    func copy(_ string: String) {
        clearContents()
        setString(string, forType: .string)
    }
}
