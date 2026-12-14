import Foundation
import Synchronization
import PickmicCore

/// Settings double that keeps everything in memory. Safe to share across tasks:
/// the state sits behind a `Mutex`, so no `@unchecked Sendable` is needed.
final class InMemorySettings: SettingsStoring {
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
        openAtLogin: Bool = false,
        knownDeviceNames: [String: String] = [:]
    ) {
        state.withLock {
            $0.priorityUIDs = priorityUIDs
            $0.automaticEnabled = automaticEnabled
            $0.notifyOnSwitch = notifyOnSwitch
            $0.restoreSystemDefaultOnDisable = restoreSystemDefaultOnDisable
            $0.openAtLogin = openAtLogin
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
