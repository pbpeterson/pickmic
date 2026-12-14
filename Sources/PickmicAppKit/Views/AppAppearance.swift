import AppKit

/// The Figma design has one theme: dark. White text on a light window cannot be read,
/// so the whole app uses the dark appearance, whatever the system setting is.
public enum AppAppearance {
    /// Makes every window and popover of `app` use the dark appearance.
    @MainActor
    public static func applyDark(to app: NSApplication) {
        app.appearance = NSAppearance(named: .darkAqua)
    }
}
