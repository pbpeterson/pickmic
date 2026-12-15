import AppKit
import SwiftUI
import Testing
import PickmicCore
@testable import PickmicAppKit

/// The popover shows "⌘," and "⌘Q" next to two items. The keys must work when the popover is the key window.
/// Regression: the labels were only text, so pressing the keys did nothing.
@MainActor
@Suite struct PopoverShortcutTests {
    private final class Calls {
        var settings = 0
        var quit = 0
    }

    private func makeModel() -> AppModel {
        let provider = AppFakeProvider(devices: [AppFixture.builtIn], defaultUID: "builtin")
        let settings = AppFakeSettings(priorityUIDs: ["builtin"], knownDeviceNames: AppFixture.names)
        let model = AppModel(
            provider: provider, settings: settings, notifier: AppFakeNotifier(), loginItem: AppFakeLoginItem()
        )
        model.reload()
        return model
    }

    /// Shows the popover in a real key window, like the menu bar does.
    private func showPopover(_ calls: Calls) -> NSWindow {
        let view = MenuPopoverView(
            model: makeModel(),
            openSettings: { calls.settings += 1 },
            openSoundSettings: {},
            quit: { calls.quit += 1 }
        )
        let host = NSHostingView(rootView: view)
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: host.fittingSize),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        // ARC owns the window. Without this, `close()` releases it a second time and the test crashes.
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.makeKeyAndOrderFront(nil)
        host.layoutSubtreeIfNeeded()
        return window
    }

    private func press(_ key: String, keyCode: UInt16, in window: NSWindow) -> Bool {
        let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [.command], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, characters: key,
            charactersIgnoringModifiers: key, isARepeat: false, keyCode: keyCode
        )!
        return window.performKeyEquivalent(with: event)
    }

    @Test func commandCommaOpensSettings() {
        let calls = Calls()
        let window = showPopover(calls)
        defer { window.close() }
        #expect(press(",", keyCode: 43, in: window))
        #expect(calls.settings == 1)
        #expect(calls.quit == 0)
    }

    @Test func commandQQuits() {
        let calls = Calls()
        let window = showPopover(calls)
        defer { window.close() }
        #expect(press("q", keyCode: 12, in: window))
        #expect(calls.quit == 1)
        #expect(calls.settings == 0)
    }
}
