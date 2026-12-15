import AppKit

/// Brings the Settings window to the front and makes it the key window.
///
/// Pickmic has no Dock icon, so it is not the active app when SwiftUI opens Settings. The window then
/// opens without focus and the user must click it. This puts the focus on it.
public enum SettingsWindowFocus {
    /// The Settings window among `windows`: a titled window that can be key and is not a panel.
    /// The popover is a panel and the menu bar icon has no title bar, so neither one matches.
    @MainActor
    static func settingsWindow(in windows: [NSWindow]) -> NSWindow? {
        windows.first { !($0 is NSPanel) && $0.styleMask.contains(.titled) && $0.canBecomeKey }
    }

    /// Waits for SwiftUI to create the window (about one second at most), then activates the app and focuses it.
    @MainActor
    public static func bringToFront() async {
        for _ in 0..<20 {
            if let window = settingsWindow(in: NSApp.windows) {
                // `activate()` is cooperative: macOS refuses it while another app, such as a terminal, is in
                // front. Measured: the window stays behind. `ignoringOtherApps` forces it. It is deprecated
                // since macOS 14, but it is the only call that works here.
                NSApp.activate(ignoringOtherApps: true)
                window.makeKeyAndOrderFront(nil)
                return
            }
            try? await Task.sleep(for: .milliseconds(50))
        }
    }
}
