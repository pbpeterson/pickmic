import AppKit
import Foundation
import Testing
import PickmicCore
@testable import PickmicAppKit

/// A notifier whose permission request never returns, like a prompt that nobody answers.
private struct HangingNotifier: Notifying {
    func requestAuthorizationIfNeeded() async {
        try? await Task.sleep(for: .seconds(3600))
    }
    func post(title: String, body: String) async {}
}

@MainActor
@Suite struct AppModelStartTests {
    @Test func startListsDevicesWhileNotificationPermissionIsPending() async {
        let provider = AppFakeProvider(devices: [AppFixture.builtIn, AppFixture.airpods], defaultUID: "builtin")
        let settings = AppFakeSettings(priorityUIDs: ["builtin"], knownDeviceNames: AppFixture.names)
        let model = AppModel(provider: provider, settings: settings, notifier: HangingNotifier(), loginItem: AppFakeLoginItem())

        let task = Task { await model.start() }
        for _ in 0..<50 where model.devices.isEmpty {
            try? await Task.sleep(for: .milliseconds(20))
        }
        task.cancel()

        #expect(model.devices.map(\.id) == ["builtin", "airpods", "webcam"])
        #expect(!model.priorityItems.isEmpty)
    }

    @Test func appForcesTheDarkAppearance() {
        let app = NSApplication.shared
        let before = app.appearance
        defer { app.appearance = before }
        app.appearance = NSAppearance(named: .aqua)

        AppAppearance.applyDark(to: app)

        #expect(app.appearance?.name == .darkAqua)
    }
}
