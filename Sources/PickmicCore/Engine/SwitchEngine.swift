import Foundation

/// Keeps the best microphone as the default input, following the user's priority list.
public actor SwitchEngine {
    private let provider: any AudioDeviceProviding
    private let settings: any SettingsStoring
    private let settleDelay: Duration

    /// UIDs seen at the previous reconcile. Nil before the first one.
    private var previouslyConnected: Set<String>?
    /// Connected device UIDs in arrival order since launch (oldest first).
    private var arrivalOrder: [String] = []
    /// The default input at the end of the previous reconcile. Nil before the first one.
    private var previousInput: AudioDevice?

    /// - Parameter settleDelay: wait after a change event before reconciling, so bursts settle.
    public init(
        provider: any AudioDeviceProviding,
        settings: any SettingsStoring,
        settleDelay: Duration = .milliseconds(300)
    ) {
        self.provider = provider
        self.settings = settings
        self.settleDelay = settleDelay
    }

    /// One pass: read the devices, apply the policy, change the default input if needed.
    public func reconcile() async throws -> SwitchOutcome {
        let devices = try provider.inputDevices()
        let currentUID = try provider.defaultInputUID()
        let current = devices.first { $0.id == currentUID }

        let appeared = track(devices)
        learn(devices)

        // The input of the previous pass, if it is gone now.
        let lost = previousInput.flatMap { previous in devices.contains { $0.id == previous.id } ? nil : previous }
        // A device that just connected and is already the input. A manual choice never matches:
        // that device was connected before.
        let arrived = current.flatMap { current in
            current.id != previousInput?.id && appeared.contains { $0.id == current.id } ? current : nil
        }
        let priorInput = previousInput
        previousInput = current

        guard settings.automaticEnabled else { return .none }

        let priority = settings.priorityUIDs
        if let desired = PriorityPolicy.desiredInput(priority: priority, connected: devices),
           desired.id != currentUID {
            try provider.setDefaultInput(uid: desired.id)
            previousInput = desired
            if let lost { return .disconnected(lost: lost, now: desired) }
            if desired.id == priorInput?.id {
                return current.map { .kept(current: desired, ignored: $0) } ?? .none
            }
            return .switched(to: desired, from: current)
        }

        if let lost, let current { return .disconnected(lost: lost, now: current) }
        if let arrived { return .connected(arrived) }

        guard let current, let currentRank = priority.firstIndex(of: current.id) else { return .none }
        let ignored = appeared.first { device in
            (priority.firstIndex(of: device.id) ?? Int.max) > currentRank
        }
        if let ignored { return .kept(current: current, ignored: ignored) }
        return .none
    }

    /// Runs `reconcile()` once, then again after each provider change (after `settleDelay`).
    /// Calls `onOutcome` for non-`.none` results. Returns when the task is cancelled.
    public func run(onOutcome: @escaping @Sendable (SwitchOutcome) async -> Void) async {
        // Subscribe before the first pass so no event is lost.
        let changes = provider.changes()
        // Keeps at most one pending event, so a burst becomes one extra pass.
        let (pending, pendingInput) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))

        await withTaskGroup(of: Void.self) { group in
            group.addTask {
                for await _ in changes { pendingInput.yield() }
                pendingInput.finish()
            }

            if let outcome = try? await reconcile(), outcome != .none { await onOutcome(outcome) }

            for await _ in pending {
                if Task.isCancelled { break }
                if settleDelay > .zero {
                    do { try await Task.sleep(for: settleDelay) } catch { break }
                }
                if let outcome = try? await reconcile(), outcome != .none { await onOutcome(outcome) }
            }
            group.cancelAll()
        }
    }

    /// Gives the default input back to the device macOS would pick: the most recently arrived
    /// connected device. Does nothing (returns `.none`) when no arrival is known or it is already the default.
    public func restoreSystemChoice() async throws -> SwitchOutcome {
        let devices = try provider.inputDevices()
        let currentUID = try provider.defaultInputUID()
        _ = track(devices)
        learn(devices)

        guard let target = arrivalOrder.last(where: { uid in devices.contains { $0.id == uid } })
            .flatMap({ uid in devices.first { $0.id == uid } }),
            target.id != currentUID
        else { return .none }

        try provider.setDefaultInput(uid: target.id)
        previousInput = target
        return .switched(to: target, from: devices.first { $0.id == currentUID })
    }

    // MARK: Private

    /// Updates arrival tracking. Returns devices that appeared since the previous pass
    /// (empty on the first pass: nothing "appeared" yet).
    private func track(_ devices: [AudioDevice]) -> [AudioDevice] {
        let connectedUIDs = Set(devices.map(\.id))
        arrivalOrder.removeAll { !connectedUIDs.contains($0) }
        let new = devices.filter { !arrivalOrder.contains($0.id) }
        arrivalOrder.append(contentsOf: new.map(\.id))
        defer { previouslyConnected = connectedUIDs }
        guard let previous = previouslyConnected else { return [] }
        return new.filter { !previous.contains($0.id) }
    }

    /// Refreshes known names and appends unlisted devices to the priority list.
    private func learn(_ devices: [AudioDevice]) {
        var names = settings.knownDeviceNames
        for device in devices { names[device.id] = device.name }
        if names != settings.knownDeviceNames { settings.knownDeviceNames = names }

        var priority = settings.priorityUIDs
        let unlisted = devices.filter { !priority.contains($0.id) }.sorted(by: Self.seedOrder)
        guard !unlisted.isEmpty else { return }
        priority.append(contentsOf: unlisted.map(\.id))
        settings.priorityUIDs = priority
    }

    /// Built-in first, then USB, Bluetooth, other; ties by name.
    private static func seedOrder(_ a: AudioDevice, _ b: AudioDevice) -> Bool {
        let (rankA, rankB) = (rank(a.transport), rank(b.transport))
        if rankA != rankB { return rankA < rankB }
        return a.name.localizedStandardCompare(b.name) == .orderedAscending
    }

    private static func rank(_ transport: AudioTransport) -> Int {
        switch transport {
        case .builtIn: 0
        case .usb: 1
        case .bluetooth: 2
        case .other: 3
        }
    }
}
