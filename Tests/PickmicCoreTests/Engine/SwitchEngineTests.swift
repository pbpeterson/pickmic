import Testing
import PickmicCore

@Suite("SwitchEngine")
struct SwitchEngineTests {
    private func makeEngine(
        _ provider: FakeAudioDeviceProvider,
        _ settings: InMemorySettings
    ) -> SwitchEngine {
        SwitchEngine(provider: provider, settings: settings, settleDelay: .zero)
    }

    // MARK: reconcile

    @Test func switchesAwayFromAirPods() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "airpods")
        let settings = InMemorySettings(priorityUIDs: ["builtin", "airpods"])
        let outcome = try await makeEngine(provider, settings).reconcile()
        #expect(outcome == .switched(to: Fixture.builtIn, from: Fixture.airpods))
        #expect(provider.setCalls == ["builtin"])
    }

    @Test func switchedFromIsNilWhenThereWasNoDefault() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn], defaultUID: nil)
        let settings = InMemorySettings(priorityUIDs: ["builtin"])
        let outcome = try await makeEngine(provider, settings).reconcile()
        #expect(outcome == .switched(to: Fixture.builtIn, from: nil))
    }

    @Test func noChangeWhenDefaultIsAlreadyBest() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin", "airpods"])
        let outcome = try await makeEngine(provider, settings).reconcile()
        #expect(outcome == .none)
        #expect(provider.setCalls.isEmpty)
    }

    @Test func refreshesKnownNames() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin"], knownDeviceNames: ["old": "Old Mic"])
        _ = try await makeEngine(provider, settings).reconcile()
        #expect(settings.knownDeviceNames == [
            "old": "Old Mic", "builtin": Fixture.builtIn.name, "airpods": Fixture.airpods.name,
        ])
    }

    @Test func seedsPriorityByTransportRank() async throws {
        let provider = FakeAudioDeviceProvider(
            devices: [Fixture.airpods, Fixture.other, Fixture.usb, Fixture.builtIn], defaultUID: "builtin")
        let settings = InMemorySettings()
        _ = try await makeEngine(provider, settings).reconcile()
        #expect(settings.priorityUIDs == ["builtin", "usb", "airpods", "other"])
    }

    @Test func seedBreaksTiesByName() async throws {
        let zed = AudioDevice(id: "z", name: "Zed", transport: .usb)
        let alpha = AudioDevice(id: "a", name: "Alpha", transport: .usb)
        let provider = FakeAudioDeviceProvider(devices: [zed, alpha], defaultUID: "z")
        let settings = InMemorySettings()
        _ = try await makeEngine(provider, settings).reconcile()
        #expect(settings.priorityUIDs == ["a", "z"])
    }

    @Test func appendsNewDevicesToPriority() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin"])
        _ = try await makeEngine(provider, settings).reconcile()
        #expect(settings.priorityUIDs == ["builtin", "airpods"])
    }

    @Test func automaticOffNeverChangesInputButStillLearns() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "airpods")
        let settings = InMemorySettings(priorityUIDs: ["builtin"], automaticEnabled: false)
        let outcome = try await makeEngine(provider, settings).reconcile()
        #expect(outcome == .none)
        #expect(provider.setCalls.isEmpty)
        #expect(settings.knownDeviceNames["airpods"] == Fixture.airpods.name)
        #expect(settings.priorityUIDs == ["builtin", "airpods"])
    }

    @Test func firstReconcileNeverReturnsKept() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin", "airpods"])
        let outcome = try await makeEngine(provider, settings).reconcile()
        #expect(outcome == .none)
    }

    @Test func keptWhenLowerRankedDeviceAppears() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin"])
        let engine = makeEngine(provider, settings)
        #expect(try await engine.reconcile() == .none)

        provider.connect(Fixture.airpods) // macOS did not change the default in this scenario
        let outcome = try await engine.reconcile()
        #expect(outcome == .kept(current: Fixture.builtIn, ignored: Fixture.airpods))
        #expect(try await engine.reconcile() == .none) // reported once only
    }

    @Test func switchesWhenHigherRankedDeviceAppears() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.airpods], defaultUID: "airpods")
        let settings = InMemorySettings(priorityUIDs: ["builtin", "usb", "airpods"])
        let engine = makeEngine(provider, settings)
        #expect(try await engine.reconcile() == .none)

        provider.connect(Fixture.usb, becomesDefault: false)
        let outcome = try await engine.reconcile()
        #expect(outcome == .switched(to: Fixture.usb, from: Fixture.airpods))
    }

    @Test func airPodsStealDefaultThenEngineSwitchesBackAsKept() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin"])
        let engine = makeEngine(provider, settings)
        _ = try await engine.reconcile()

        provider.connect(Fixture.airpods, becomesDefault: true)
        let outcome = try await engine.reconcile()
        #expect(outcome == .kept(current: Fixture.builtIn, ignored: Fixture.airpods))
        #expect(provider.setCalls == ["builtin"])
    }

    @Test func twoStageBluetoothConnectStillReturnsKept() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin", "airpods"])
        let engine = makeEngine(provider, settings)
        _ = try await engine.reconcile()

        // Stage 1: AirPods appear in the device list, default stays built-in.
        provider.connect(Fixture.airpods, becomesDefault: false)
        #expect(try await engine.reconcile() == .kept(current: Fixture.builtIn, ignored: Fixture.airpods))

        // Stage 2: macOS later switches the default input to AirPods, engine restores built-in.
        try provider.setDefaultInput(uid: "airpods")
        #expect(try await engine.reconcile() == .kept(current: Fixture.builtIn, ignored: Fixture.airpods))
        #expect(provider.currentDefaultUID == "builtin")
    }

    // MARK: disconnected

    @Test func reportsDisconnectWhenMacOSAlreadyPickedTheBestDevice() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "airpods")
        let settings = InMemorySettings(priorityUIDs: ["airpods", "builtin"])
        let engine = makeEngine(provider, settings)
        #expect(try await engine.reconcile() == .none)

        provider.disconnect(uid: "airpods", fallbackUID: "builtin")
        #expect(try await engine.reconcile() == .disconnected(lost: Fixture.airpods, now: Fixture.builtIn))
        #expect(provider.setCalls.isEmpty)
        #expect(try await engine.reconcile() == .none) // reported once only
    }

    @Test func reportsDisconnectWhenEngineMustFixTheFallback() async throws {
        let provider = FakeAudioDeviceProvider(
            devices: [Fixture.builtIn, Fixture.usb, Fixture.airpods], defaultUID: "airpods")
        let settings = InMemorySettings(priorityUIDs: ["airpods", "usb", "builtin"])
        let engine = makeEngine(provider, settings)
        #expect(try await engine.reconcile() == .none)

        provider.disconnect(uid: "airpods", fallbackUID: "builtin")
        #expect(try await engine.reconcile() == .disconnected(lost: Fixture.airpods, now: Fixture.usb))
        #expect(provider.setCalls == ["usb"])
        #expect(try await engine.reconcile() == .none)
    }

    @Test func disconnectOfAnotherDeviceIsSilent() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin", "airpods"])
        let engine = makeEngine(provider, settings)
        _ = try await engine.reconcile()

        provider.disconnect(uid: "airpods")
        #expect(try await engine.reconcile() == .none)
    }

    @Test func automaticOffNeverReportsDisconnect() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "airpods")
        let settings = InMemorySettings(priorityUIDs: ["airpods", "builtin"], automaticEnabled: false)
        let engine = makeEngine(provider, settings)
        _ = try await engine.reconcile()

        provider.disconnect(uid: "airpods", fallbackUID: "builtin")
        #expect(try await engine.reconcile() == .none)
    }

    @Test func noDisconnectWhenAllDevicesAreGone() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.airpods], defaultUID: "airpods")
        let settings = InMemorySettings(priorityUIDs: ["airpods"])
        let engine = makeEngine(provider, settings)
        _ = try await engine.reconcile()

        provider.disconnect(uid: "airpods")
        #expect(try await engine.reconcile() == .none)
    }

    // MARK: connected

    @Test func reportsConnectWhenMacOSPicksTheNewBestDevice() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["airpods", "builtin"])
        let engine = makeEngine(provider, settings)
        #expect(try await engine.reconcile() == .none)

        provider.connect(Fixture.airpods, becomesDefault: true)
        #expect(try await engine.reconcile() == .connected(Fixture.airpods))
        #expect(provider.setCalls.isEmpty)
        #expect(try await engine.reconcile() == .none) // reported once only
    }

    @Test func manualChoiceOfAConnectedDeviceIsSilent() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin", "airpods"])
        let engine = makeEngine(provider, settings)
        _ = try await engine.reconcile()

        // What the menu does with automatic mode on: move to the top, then set the input.
        settings.priorityUIDs = ["airpods", "builtin"]
        try provider.setDefaultInput(uid: "airpods")
        #expect(try await engine.reconcile() == .none)
    }

    @Test func automaticOffNeverReportsConnect() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["airpods", "builtin"], automaticEnabled: false)
        let engine = makeEngine(provider, settings)
        _ = try await engine.reconcile()

        provider.connect(Fixture.airpods, becomesDefault: true)
        #expect(try await engine.reconcile() == .none)
    }

    // MARK: restoreSystemChoice

    @Test func restoreSelectsMostRecentlyArrivedDevice() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin"])
        let engine = makeEngine(provider, settings)
        _ = try await engine.reconcile()
        provider.connect(Fixture.airpods)
        _ = try await engine.reconcile()

        settings.automaticEnabled = false
        let outcome = try await engine.restoreSystemChoice()
        #expect(outcome == .switched(to: Fixture.airpods, from: Fixture.builtIn))
        #expect(provider.currentDefaultUID == "airpods")
    }

    @Test func restoreSkipsDisconnectedDevices() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin"])
        let engine = makeEngine(provider, settings)
        _ = try await engine.reconcile()
        provider.connect(Fixture.airpods)
        _ = try await engine.reconcile()
        provider.disconnect(uid: "airpods", fallbackUID: "builtin")

        let outcome = try await engine.restoreSystemChoice()
        #expect(outcome == .none) // built-in is already the default
        #expect(provider.setCalls.isEmpty)
    }

    @Test func restoreDoesNothingWithoutKnownArrival() async throws {
        let provider = FakeAudioDeviceProvider(devices: [], defaultUID: nil)
        let engine = makeEngine(provider, InMemorySettings())
        #expect(try await engine.restoreSystemChoice() == .none)
        #expect(provider.setCalls.isEmpty)
    }

    // MARK: run

    @Test func runReconcilesAtStartAndReportsOutcomes() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "airpods")
        let settings = InMemorySettings(priorityUIDs: ["builtin", "airpods"])
        let engine = makeEngine(provider, settings)
        let outcomes = Recorder<SwitchOutcome>()

        let task = Task { await engine.run { outcomes.append($0) } }
        #expect(await waitUntil { !outcomes.values.isEmpty })
        task.cancel()
        await task.value
        #expect(outcomes.values == [.switched(to: Fixture.builtIn, from: Fixture.airpods)])
    }

    @Test func ownSwitchDoesNotLoop() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn, Fixture.airpods], defaultUID: "airpods")
        let settings = InMemorySettings(priorityUIDs: ["builtin", "airpods"])
        let engine = makeEngine(provider, settings)
        let outcomes = Recorder<SwitchOutcome>()

        let task = Task { await engine.run { outcomes.append($0) } }
        // Pass 1 = start. Pass 2 = the change event caused by the engine's own switch.
        #expect(await waitUntil { provider.inputDevicesCallCount >= 2 })
        provider.emitChange()
        #expect(await waitUntil { provider.inputDevicesCallCount >= 3 })
        task.cancel()
        await task.value

        #expect(provider.setCalls == ["builtin"])
        #expect(outcomes.values.count == 1)
    }

    @Test func runReactsToNewDevice() async throws {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn], defaultUID: "builtin")
        let settings = InMemorySettings(priorityUIDs: ["builtin"])
        let engine = makeEngine(provider, settings)
        let outcomes = Recorder<SwitchOutcome>()

        let task = Task { await engine.run { outcomes.append($0) } }
        #expect(await waitUntil { provider.inputDevicesCallCount >= 1 })
        provider.connect(Fixture.airpods, becomesDefault: true)
        #expect(await waitUntil { !outcomes.values.isEmpty })
        task.cancel()
        await task.value
        #expect(outcomes.values == [.kept(current: Fixture.builtIn, ignored: Fixture.airpods)])
        #expect(provider.setCalls == ["builtin"])
    }

    @Test func runStopsOnCancellation() async {
        let provider = FakeAudioDeviceProvider(devices: [Fixture.builtIn], defaultUID: "builtin")
        let engine = makeEngine(provider, InMemorySettings(priorityUIDs: ["builtin"]))
        let task = Task { await engine.run { _ in } }
        #expect(await waitUntil { provider.inputDevicesCallCount >= 1 })
        task.cancel()
        await task.value // returns only if run honors cancellation
    }
}
