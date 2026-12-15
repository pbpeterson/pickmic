import SwiftUI
import AppKit
import PickmicCore
import PickmicAppKit

/// Popover content. A view of its own, because the `openSettings` action lives in the environment.
private struct MenuContent: View {
    // The Command Line Tools have no SwiftUIMacros plugin: no `@Environment` attribute.
    private let openSettingsAction = Environment(\.openSettings)
    let model: AppModel

    var body: some View {
        MenuPopoverView(
            model: model,
            openSettings: {
                NSApp.activate()
                openSettingsAction.wrappedValue()
                // SwiftUI opens the window without focus when the app has no Dock icon. Focus it.
                Task { @MainActor in await SettingsWindowFocus.bringToFront() }
            },
            openSoundSettings: {
                if let url = URL(string: "x-apple.systempreferences:com.apple.Sound-Settings.extension") {
                    NSWorkspace.shared.open(url)
                }
            },
            quit: { NSApplication.shared.terminate(nil) }
        )
    }
}

@main
struct PickmicApp: App {
    private let model: AppModel

    init() {
        let model = AppModel(
            provider: CoreAudioDeviceProvider(),
            settings: UserDefaultsSettingsStore(),
            notifier: UserNotificationCenterNotifier(),
            loginItem: SMAppServiceLoginItem(),
            // AppModel keeps the updater alive for the whole run.
            updater: SparkleUpdater()
        )
        self.model = model
        NSApplication.shared.setActivationPolicy(.accessory)
        AppAppearance.applyDark(to: NSApplication.shared)
        Task { await model.start() }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: model)
        } label: {
            Image(systemName: model.automaticEnabled ? "mic" : "mic.slash")
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(model: model)
        }
    }
}
