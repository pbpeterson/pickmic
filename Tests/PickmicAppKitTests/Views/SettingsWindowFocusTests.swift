import AppKit
import Testing
@testable import PickmicAppKit

@MainActor
@Suite struct SettingsWindowFocusTests {
    private func window(_ style: NSWindow.StyleMask) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                              styleMask: style, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        return window
    }

    @Test func picksTheTitledWindow() {
        let settings = window([.titled, .closable])
        #expect(SettingsWindowFocus.settingsWindow(in: [window(.borderless), settings]) === settings)
    }

    @Test func ignoresPanelsLikeThePopover() {
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                            styleMask: [.titled], backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        #expect(SettingsWindowFocus.settingsWindow(in: [panel]) == nil)
    }

    @Test func returnsNilWhenThereIsNoSettingsWindow() {
        #expect(SettingsWindowFocus.settingsWindow(in: [window(.borderless)]) == nil)
        #expect(SettingsWindowFocus.settingsWindow(in: []) == nil)
    }
}
