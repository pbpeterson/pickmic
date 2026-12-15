import Foundation
import Synchronization
import PickmicCore
import PickmicAppKit

/// Audio provider double for the app tests. State sits behind a `Mutex`.
final class AppFakeProvider: AudioDeviceProviding {
    private struct State {
        var devices: [AudioDevice]
        var defaultUID: String?
        var setCalls: [String] = []
        var defaultInputCallCount = 0
        var continuations: [Int: AsyncStream<Void>.Continuation] = [:]
        var nextToken = 0
    }

    private let state: Mutex<State>

    init(devices: [AudioDevice] = [], defaultUID: String? = nil) {
        state = Mutex(State(devices: devices, defaultUID: defaultUID))
    }

    func inputDevices() throws -> [AudioDevice] { state.withLock { $0.devices } }
    func defaultInputUID() throws -> String? {
        state.withLock {
            $0.defaultInputCallCount += 1
            return $0.defaultUID
        }
    }

    func setDefaultInput(uid: String) throws {
        state.withLock {
            $0.setCalls.append(uid)
            $0.defaultUID = uid
        }
        emitChange()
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

    var setCalls: [String] { state.withLock { $0.setCalls } }
    var currentDefaultUID: String? { state.withLock { $0.defaultUID } }
    /// How many times anyone read the default input. A reconcile reads it after the device list,
    /// so a new read means the engine knows the current input.
    var defaultInputCallCount: Int { state.withLock { $0.defaultInputCallCount } }

    func emitChange() {
        let targets = state.withLock { Array($0.continuations.values) }
        for continuation in targets { continuation.yield() }
    }

    func connect(_ device: AudioDevice, becomesDefault: Bool = false) {
        state.withLock {
            $0.devices.append(device)
            if becomesDefault { $0.defaultUID = device.id }
        }
        emitChange()
    }

    func disconnect(uid: String, fallbackUID: String? = nil) {
        state.withLock {
            $0.devices.removeAll { $0.id == uid }
            if $0.defaultUID == uid { $0.defaultUID = fallbackUID }
        }
        emitChange()
    }
}

/// In-memory settings double.
final class AppFakeSettings: SettingsStoring {
    private struct State {
        var priorityUIDs: [String] = []
        var automaticEnabled = true
        var notifyOnSwitch = true
        var restoreSystemDefaultOnDisable = false
        var openAtLogin = false
        var knownDeviceNames: [String: String] = [:]
        var languageOverride: String?
    }

    private let state = Mutex(State())

    init(
        priorityUIDs: [String] = [],
        automaticEnabled: Bool = true,
        notifyOnSwitch: Bool = true,
        restoreSystemDefaultOnDisable: Bool = false,
        knownDeviceNames: [String: String] = [:],
        languageOverride: String? = nil
    ) {
        state.withLock {
            $0.languageOverride = languageOverride
            $0.priorityUIDs = priorityUIDs
            $0.automaticEnabled = automaticEnabled
            $0.notifyOnSwitch = notifyOnSwitch
            $0.restoreSystemDefaultOnDisable = restoreSystemDefaultOnDisable
            $0.knownDeviceNames = knownDeviceNames
        }
    }

    var priorityUIDs: [String] {
        get { state.withLock { $0.priorityUIDs } }
        set { state.withLock { $0.priorityUIDs = newValue } }
    }
    var automaticEnabled: Bool {
        get { state.withLock { $0.automaticEnabled } }
        set { state.withLock { $0.automaticEnabled = newValue } }
    }
    var notifyOnSwitch: Bool {
        get { state.withLock { $0.notifyOnSwitch } }
        set { state.withLock { $0.notifyOnSwitch = newValue } }
    }
    var restoreSystemDefaultOnDisable: Bool {
        get { state.withLock { $0.restoreSystemDefaultOnDisable } }
        set { state.withLock { $0.restoreSystemDefaultOnDisable = newValue } }
    }
    var openAtLogin: Bool {
        get { state.withLock { $0.openAtLogin } }
        set { state.withLock { $0.openAtLogin = newValue } }
    }
    var knownDeviceNames: [String: String] {
        get { state.withLock { $0.knownDeviceNames } }
        set { state.withLock { $0.knownDeviceNames = newValue } }
    }
    var languageOverride: String? {
        get { state.withLock { $0.languageOverride } }
        set { state.withLock { $0.languageOverride = newValue } }
    }
}

/// Notifier double that records every post. Never touches the real notification center.
final class AppFakeNotifier: Notifying {
    private let storage = Mutex<[(title: String, body: String)]>([])
    var posts: [(title: String, body: String)] { storage.withLock { $0 } }
    func requestAuthorizationIfNeeded() async {}
    func post(title: String, body: String) async { storage.withLock { $0.append((title, body)) } }
}

/// Login item double. Set `failure` to make `setEnabled` throw.
final class AppFakeLoginItem: LoginItemManaging {
    struct Failure: Error {}
    private struct State {
        var enabled = false
        var shouldFail = false
        var calls: [Bool] = []
    }
    private let state = Mutex(State())

    init(failing: Bool = false) { state.withLock { $0.shouldFail = failing } }

    var isEnabled: Bool { state.withLock { $0.enabled } }
    var calls: [Bool] { state.withLock { $0.calls } }

    func setEnabled(_ enabled: Bool) throws {
        try state.withLock {
            $0.calls.append(enabled)
            if $0.shouldFail { throw Failure() }
            $0.enabled = enabled
        }
    }
}

/// Fixtures that match the Figma "Telas" frames.
enum AppFixture {
    static let builtIn = AudioDevice(id: "builtin", name: "MacBook Air", transport: .builtIn)
    static let airpods = AudioDevice(id: "airpods", name: "AirPods de Pedro", transport: .bluetooth)
    static let webcam = AudioDevice(id: "webcam", name: "Webcam Logitech", transport: .usb)
    static let names = ["builtin": "MacBook Air", "airpods": "AirPods de Pedro", "webcam": "Webcam Logitech"]
}

/// Polls `condition` until it is true or the timeout passes.
/// Returns as soon as `condition` is true. The long timeout only matters on slow CI machines.
func appWaitUntil(timeout: Duration = .seconds(10), _ condition: @Sendable () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + timeout
    while clock.now < deadline {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return condition()
}

/// Updater double. Tests change the public properties to act like the real updater.
@MainActor
final class AppFakeUpdater: Updating {
    var automaticallyChecksForUpdates: Bool
    var lastUpdateCheckDate: Date?
    var canCheckForUpdates: Bool
    private(set) var checkCount = 0

    init(automatic: Bool = true, lastCheck: Date? = nil, canCheck: Bool = true) {
        automaticallyChecksForUpdates = automatic
        lastUpdateCheckDate = lastCheck
        canCheckForUpdates = canCheck
    }

    /// A real check makes the updater busy until it ends.
    func checkForUpdates() {
        checkCount += 1
        canCheckForUpdates = false
    }
}
