import Foundation
import Testing
import PickmicCore
import PickmicL10n
@testable import PickmicAppKit

// These tests drive the real `SwitchEngine`. Tests marked `needs agent-engine` fail until
// the engine and `restoreSystemChoice()` exist in PickmicCore.
@MainActor
@Suite struct AppModelTests {
    private func makeModel(
        devices: [AudioDevice] = [AppFixture.builtIn, AppFixture.airpods],
        defaultUID: String? = "builtin",
        settings: AppFakeSettings = AppFakeSettings(priorityUIDs: ["builtin"], knownDeviceNames: AppFixture.names),
        loginItem: AppFakeLoginItem = AppFakeLoginItem()
    ) -> (AppModel, AppFakeProvider, AppFakeSettings, AppFakeNotifier, AppFakeLoginItem) {
        let provider = AppFakeProvider(devices: devices, defaultUID: defaultUID)
        let notifier = AppFakeNotifier()
        let model = AppModel(provider: provider, settings: settings, notifier: notifier, loginItem: loginItem)
        return (model, provider, settings, notifier, loginItem)
    }

    @Test func reloadBuildsTheDeviceList() {
        let (model, _, _, _, _) = makeModel()
        model.reload()
        #expect(model.devices.map(\.id) == ["builtin", "airpods", "webcam"])
        #expect(model.devices.first?.status == .inUse)
    }

    @Test func reloadRemembersConnectedNames() {
        let (model, _, settings, _, _) = makeModel(settings: AppFakeSettings(priorityUIDs: ["builtin"]))
        model.reload()
        #expect(settings.knownDeviceNames["airpods"] == "AirPods de Pedro")
    }

    @Test func devicesStayListedAfterDisconnect() {
        let (model, provider, _, _, _) = makeModel()
        model.reload()
        provider.disconnect(uid: "airpods")
        model.reload()
        #expect(model.devices.count == 3)
        #expect(model.devices.first { $0.id == "airpods" }?.status == .disconnected)
    }

    @Test func priorityItemsIncludeDisconnectedKnownDevices() {
        let (model, _, _, _, _) = makeModel()
        model.reload()
        #expect(model.priorityItems.map(\.position) == [1, 2, 3])
        #expect(model.priorityItems.map(\.id) == ["builtin", "airpods", "webcam"])
        #expect(model.priorityItems.map(\.isConnected) == [true, true, false])
        #expect(model.priorityItems.first?.subtitle == L10n.string(.subtitleBuiltIn))
    }

    @Test func movePriorityWritesTheFullOrder() async {
        let (model, _, settings, _, _) = makeModel()
        model.reload()
        await model.movePriority(from: IndexSet(integer: 2), to: 0) // needs agent-engine (reconcile)
        #expect(settings.priorityUIDs == ["webcam", "builtin", "airpods"])
        #expect(model.priorityItems.map(\.id) == ["webcam", "builtin", "airpods"])
    }

    @Test func selectMovesDeviceToFrontOfPriority() async {
        let (model, _, settings, _, _) = makeModel(settings: AppFakeSettings(
            priorityUIDs: ["builtin", "airpods"], knownDeviceNames: AppFixture.names
        ))
        model.reload()
        await model.select(deviceID: "airpods") // needs agent-engine (reconcile)
        #expect(settings.priorityUIDs == ["airpods", "builtin"])
    }

    @Test func selectIgnoresDisconnectedDevices() async {
        let (model, provider, settings, _, _) = makeModel()
        model.reload()
        await model.select(deviceID: "webcam")
        #expect(settings.priorityUIDs == ["builtin"])
        #expect(provider.setCalls.isEmpty)
    }

    @Test func selectWithAutomaticOffSetsDefaultDirectlyAndKeepsPriority() async {
        let settings = AppFakeSettings(
            priorityUIDs: ["builtin"], automaticEnabled: false, knownDeviceNames: AppFixture.names
        )
        let (model, provider, _, _, _) = makeModel(settings: settings)
        model.reload()
        await model.select(deviceID: "airpods")
        #expect(provider.setCalls == ["airpods"])
        #expect(settings.priorityUIDs == ["builtin"])
        #expect(model.devices.first { $0.id == "airpods" }?.status == .inUse)
    }

    @Test func automaticOffNeverSwitches() async {
        let settings = AppFakeSettings(
            priorityUIDs: ["builtin"], automaticEnabled: false, knownDeviceNames: AppFixture.names
        )
        let (model, provider, _, _, _) = makeModel(defaultUID: "airpods", settings: settings)
        await model.start() // needs agent-engine
        provider.emitChange()
        try? await Task.sleep(for: .milliseconds(100))
        #expect(provider.setCalls.isEmpty)
        #expect(provider.currentDefaultUID == "airpods")
    }

    @Test func turningAutomaticOffWritesSettingAndRestoresOnlyWhenAsked() async {
        let (model, _, settings, _, _) = makeModel()
        await model.setAutomatic(false) // needs agent-engine (restoreSystemChoice)
        #expect(settings.automaticEnabled == false)
        #expect(model.automaticEnabled == false)
    }

    @Test func turningAutomaticOnReconciles() async {
        let settings = AppFakeSettings(
            priorityUIDs: ["builtin"], automaticEnabled: false, knownDeviceNames: AppFixture.names
        )
        let (model, provider, _, _, _) = makeModel(defaultUID: "airpods", settings: settings)
        await model.setAutomatic(true) // needs agent-engine
        #expect(settings.automaticEnabled)
        #expect(provider.currentDefaultUID == "builtin")
    }

    @Test(arguments: [true, false])
    func keepingSameMicrophoneOnConnectPostsNoNotification(macOSStealsDefault: Bool) async {
        let (model, provider, _, notifier, _) = makeModel(
            devices: [AppFixture.builtIn], defaultUID: "builtin"
        )
        await model.start()
        #expect(await appWaitUntil { provider.defaultInputCallCount >= 2 })
        provider.connect(AppFixture.airpods, becomesDefault: macOSStealsDefault)
        if macOSStealsDefault {
            #expect(await appWaitUntil { provider.currentDefaultUID == "builtin" })
        } else {
            #expect(await appWaitUntil { provider.defaultInputCallCount >= 3 })
        }
        try? await Task.sleep(for: .milliseconds(100))
        #expect(notifier.posts.isEmpty)
    }

    @Test func switchingToDifferentMicrophonePostsNotificationWhenEnabled() async {
        let settings = AppFakeSettings(priorityUIDs: ["webcam", "airpods"], knownDeviceNames: AppFixture.names)
        let (model, provider, _, notifier, _) = makeModel(
            devices: [AppFixture.airpods], defaultUID: "airpods", settings: settings
        )
        await model.start()
        #expect(await appWaitUntil { provider.defaultInputCallCount >= 2 })
        provider.connect(AppFixture.webcam, becomesDefault: false)
        let posted = await appWaitUntil { !notifier.posts.isEmpty }
        #expect(posted)
        #expect(provider.currentDefaultUID == "webcam")
        #expect(notifier.posts.first?.title == L10n.string(.notificationSwitchedTitle))
        #expect(notifier.posts.first?.body == L10n.format(.notificationSwitchedBody, AppFixture.webcam.name))
    }

    @Test func airPodsPutAwayPostsDisconnectedNotification() async {
        let settings = AppFakeSettings(priorityUIDs: ["airpods", "builtin"], knownDeviceNames: AppFixture.names)
        let (model, provider, _, notifier, _) = makeModel(defaultUID: "airpods", settings: settings)
        await model.start()
        // Read 1 = reload() in start(). Read 2 = the first engine pass: it now knows AirPods are the input.
        #expect(await appWaitUntil { provider.defaultInputCallCount >= 2 })
        provider.disconnect(uid: "airpods", fallbackUID: "builtin") // macOS already picks the built-in mic
        let posted = await appWaitUntil { !notifier.posts.isEmpty }
        #expect(posted)
        #expect(notifier.posts.first?.title == L10n.string(.notificationSwitchedTitle))
        #expect(notifier.posts.first?.body == L10n.format(.notificationDisconnectedBody, "AirPods de Pedro", "MacBook Air"))
        #expect(provider.setCalls.isEmpty)
    }

    @Test func airPodsTakenOutPostsConnectedNotification() async {
        let settings = AppFakeSettings(priorityUIDs: ["airpods", "builtin"], knownDeviceNames: AppFixture.names)
        let (model, provider, _, notifier, _) = makeModel(
            devices: [AppFixture.builtIn], defaultUID: "builtin", settings: settings)
        await model.start()
        // Read 1 = reload() in start(). Read 2 = the first engine pass: it now knows the built-in mic is the input.
        #expect(await appWaitUntil { provider.defaultInputCallCount >= 2 })
        provider.connect(AppFixture.airpods, becomesDefault: true) // macOS already picks the AirPods
        let posted = await appWaitUntil { !notifier.posts.isEmpty }
        #expect(posted)
        #expect(notifier.posts.first?.title == L10n.string(.notificationSwitchedTitle))
        #expect(notifier.posts.first?.body == L10n.format(.notificationConnectedBody, "AirPods de Pedro"))
        #expect(provider.setCalls.isEmpty)
    }

    @Test func noNotificationWhenDisabled() async {
        let settings = AppFakeSettings(
            priorityUIDs: ["webcam", "airpods"], notifyOnSwitch: false, knownDeviceNames: AppFixture.names
        )
        let (model, provider, _, notifier, _) = makeModel(
            devices: [AppFixture.airpods], defaultUID: "airpods", settings: settings
        )
        await model.start()
        #expect(await appWaitUntil { provider.defaultInputCallCount >= 2 })
        provider.connect(AppFixture.webcam, becomesDefault: false)
        #expect(await appWaitUntil { provider.currentDefaultUID == "webcam" })
        try? await Task.sleep(for: .milliseconds(100))
        #expect(notifier.posts.isEmpty)
    }

    @Test func settingsMirrorsWriteThrough() {
        let (model, _, settings, _, _) = makeModel()
        model.notifyOnSwitch = false
        model.restoreSystemDefaultOnDisable = true
        #expect(settings.notifyOnSwitch == false)
        #expect(settings.restoreSystemDefaultOnDisable)
        #expect(model.notifyOnSwitch == false)
        #expect(model.restoreSystemDefaultOnDisable)
    }

    @Test func openAtLoginAppliesAndStores() {
        let (model, _, settings, _, loginItem) = makeModel()
        model.setOpenAtLogin(true)
        #expect(loginItem.calls == [true])
        #expect(settings.openAtLogin)
        #expect(model.openAtLogin)
        #expect(model.loginItemFailed == false)
    }

    @Test func openAtLoginFailureRevertsAndFlags() {
        let (model, _, settings, _, loginItem) = makeModel(loginItem: AppFakeLoginItem(failing: true))
        model.setOpenAtLogin(true)
        #expect(loginItem.calls == [true])
        #expect(settings.openAtLogin == false)
        #expect(model.openAtLogin == false)
        #expect(model.loginItemFailed)
    }
}
