import Foundation
import Synchronization
import PickmicCore

/// Audio provider double. It stores devices and the default input, records every
/// `setDefaultInput` call and lets a test emit change events or simulate plugging devices.
/// State sits behind a `Mutex`, so the class is `Sendable` without `@unchecked`.
final class FakeAudioDeviceProvider: AudioDeviceProviding {
    private struct State {
        var devices: [AudioDevice]
        var defaultUID: String?
        var setCalls: [String] = []
        var inputDevicesCallCount = 0
        var continuations: [Int: AsyncStream<Void>.Continuation] = [:]
        var nextToken = 0
    }

    private let state: Mutex<State>

    /// When true (the default), `setDefaultInput` emits a change event, like CoreAudio does.
    let emitsChangeOnSet: Bool

    init(devices: [AudioDevice] = [], defaultUID: String? = nil, emitsChangeOnSet: Bool = true) {
        self.state = Mutex(State(devices: devices, defaultUID: defaultUID))
        self.emitsChangeOnSet = emitsChangeOnSet
    }

    // MARK: AudioDeviceProviding

    func inputDevices() throws -> [AudioDevice] {
        state.withLock {
            $0.inputDevicesCallCount += 1
            return $0.devices
        }
    }

    func defaultInputUID() throws -> String? {
        state.withLock { $0.defaultUID }
    }

    func setDefaultInput(uid: String) throws {
        let known = state.withLock { state -> Bool in
            guard state.devices.contains(where: { $0.id == uid }) else { return false }
            state.setCalls.append(uid)
            state.defaultUID = uid
            return true
        }
        guard known else { throw FakeAudioError.unknownDevice(uid) }
        if emitsChangeOnSet { emitChange() }
    }

    func changes() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        let token = state.withLock { state -> Int in
            state.nextToken += 1
            state.continuations[state.nextToken] = continuation
            return state.nextToken
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { _ = $0.continuations.removeValue(forKey: token) }
        }
        return stream
    }

    // MARK: Test controls

    /// UIDs passed to `setDefaultInput`, in call order.
    var setCalls: [String] { state.withLock { $0.setCalls } }

    /// How many times `inputDevices()` ran. Tests use it to know a reconcile pass happened.
    var inputDevicesCallCount: Int { state.withLock { $0.inputDevicesCallCount } }

    /// The current default input UID.
    var currentDefaultUID: String? { state.withLock { $0.defaultUID } }

    /// Emits one change event to every active `changes()` stream.
    func emitChange() {
        let targets = state.withLock { Array($0.continuations.values) }
        for continuation in targets { continuation.yield() }
    }

    /// Adds a device. Pass `becomesDefault: true` to mimic macOS taking the new device as input.
    /// Emits a change event.
    func connect(_ device: AudioDevice, becomesDefault: Bool = false) {
        state.withLock {
            $0.devices.append(device)
            if becomesDefault { $0.defaultUID = device.id }
        }
        emitChange()
    }

    /// Removes a device. If it was the default, the default falls back to `fallbackUID`.
    /// Emits a change event.
    func disconnect(uid: String, fallbackUID: String? = nil) {
        state.withLock {
            $0.devices.removeAll { $0.id == uid }
            if $0.defaultUID == uid { $0.defaultUID = fallbackUID }
        }
        emitChange()
    }
}

/// Errors thrown by `FakeAudioDeviceProvider`.
enum FakeAudioError: Error, Equatable {
    case unknownDevice(String)
}

/// Polls `condition` until it is true or the timeout passes. Returns the final result.
/// Returns as soon as `condition` is true. The long timeout only matters on slow CI machines.
func waitUntil(timeout: Duration = .seconds(10), _ condition: @Sendable () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + timeout
    while clock.now < deadline {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return condition()
}

/// Collects values from callbacks running on other tasks.
final class Recorder<Value: Sendable>: Sendable {
    private let storage = Mutex<[Value]>([])
    var values: [Value] { storage.withLock { $0 } }
    func append(_ value: Value) { storage.withLock { $0.append(value) } }
}

/// Test fixtures shared by the engine tests.
enum Fixture {
    static let builtIn = AudioDevice(id: "builtin", name: "MacBook Pro Microphone", transport: .builtIn)
    static let usb = AudioDevice(id: "usb", name: "Studio USB", transport: .usb)
    static let airpods = AudioDevice(id: "airpods", name: "AirPods", transport: .bluetooth)
    static let other = AudioDevice(id: "other", name: "Aggregate Thing", transport: .other)
}
