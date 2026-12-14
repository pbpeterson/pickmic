import Foundation

/// Access to the system audio input devices. The real one uses CoreAudio.
/// OWNER: agent-audio (implementation), main (this interface; do not change without a REQUESTS.md note).
public protocol AudioDeviceProviding: Sendable {
    /// All input devices that exist now (connected). Aggregate and virtual devices are excluded.
    func inputDevices() throws -> [AudioDevice]
    /// UID of the current default input device, or nil when there is none.
    func defaultInputUID() throws -> String?
    /// Make this device the system default input. Throws if the UID is unknown.
    func setDefaultInput(uid: String) throws
    /// Emits one value each time the device list or the default input changes. Finishes never; cancel the task to stop.
    func changes() -> AsyncStream<Void>
}

/// User settings. The real one uses UserDefaults.
/// OWNER: agent-engine (implementation), main (this interface).
public protocol SettingsStoring: AnyObject, Sendable {
    /// Device UIDs, highest priority first. Devices not in the list rank below all listed ones.
    var priorityUIDs: [String] { get set }
    /// When false, the app never changes the default input.
    var automaticEnabled: Bool { get set }
    /// Show a notification when the engine switches or ignores a device.
    var notifyOnSwitch: Bool { get set }
    /// When automatic mode turns off, give the default input back to the macOS choice (see engine docs).
    var restoreSystemDefaultOnDisable: Bool { get set }
    /// Open the app when the user logs in. The login item service applies it.
    var openAtLogin: Bool { get set }
    /// Last known name of each device UID, so the popover can show devices that are now disconnected.
    var knownDeviceNames: [String: String] { get set }
    /// The language the user picked by hand in Settings (an Apple language id such as `pt-BR`).
    /// `nil` means automatic: the app follows the language of the Mac.
    var languageOverride: String? { get set }
}

/// Posts user notifications. The real one uses UserNotifications.
/// OWNER: agent-services (implementation), main (this interface).
public protocol Notifying: Sendable {
    func requestAuthorizationIfNeeded() async
    func post(title: String, body: String) async
}
