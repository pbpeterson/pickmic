import Foundation

/// Settings stored in `UserDefaults`. Every key starts with `pickmic.`.
/// `@unchecked Sendable` is needed because the SDK does not mark `UserDefaults` as `Sendable`.
/// Apple documents `UserDefaults` as thread-safe, and this class has no other mutable state.
public final class UserDefaultsSettingsStore: SettingsStoring, @unchecked Sendable {
    private enum Key {
        static let priorityUIDs = "pickmic.priorityUIDs"
        static let automaticEnabled = "pickmic.automaticEnabled"
        static let notifyOnSwitch = "pickmic.notifyOnSwitch"
        static let restoreSystemDefaultOnDisable = "pickmic.restoreSystemDefaultOnDisable"
        static let openAtLogin = "pickmic.openAtLogin"
        static let knownDeviceNames = "pickmic.knownDeviceNames"
        static let language = "pickmic.language"
    }

    private let defaults: UserDefaults

    /// Creates a store on top of the given defaults (use a test suite in tests).
    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var priorityUIDs: [String] {
        get { defaults.stringArray(forKey: Key.priorityUIDs) ?? [] }
        set { defaults.set(newValue, forKey: Key.priorityUIDs) }
    }

    public var automaticEnabled: Bool {
        get { bool(Key.automaticEnabled, default: true) }
        set { defaults.set(newValue, forKey: Key.automaticEnabled) }
    }

    public var notifyOnSwitch: Bool {
        get { bool(Key.notifyOnSwitch, default: true) }
        set { defaults.set(newValue, forKey: Key.notifyOnSwitch) }
    }

    public var restoreSystemDefaultOnDisable: Bool {
        get { bool(Key.restoreSystemDefaultOnDisable, default: false) }
        set { defaults.set(newValue, forKey: Key.restoreSystemDefaultOnDisable) }
    }

    public var openAtLogin: Bool {
        get { bool(Key.openAtLogin, default: false) }
        set { defaults.set(newValue, forKey: Key.openAtLogin) }
    }

    public var knownDeviceNames: [String: String] {
        get { defaults.dictionary(forKey: Key.knownDeviceNames) as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: Key.knownDeviceNames) }
    }

    public var languageOverride: String? {
        get { defaults.string(forKey: Key.language) }
        set {
            if let newValue {
                defaults.set(newValue, forKey: Key.language)
            } else {
                defaults.removeObject(forKey: Key.language)
            }
        }
    }

    private func bool(_ key: String, default fallback: Bool) -> Bool {
        defaults.object(forKey: key) == nil ? fallback : defaults.bool(forKey: key)
    }
}
