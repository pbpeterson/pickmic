import Foundation

/// How a device is connected. Used for the row icon and for the "ignored" rule.
public enum AudioTransport: String, Sendable, Equatable, Hashable {
    case builtIn
    case usb
    case bluetooth
    case other
}

/// One audio input device. `id` is the stable CoreAudio device UID (not the numeric ID).
public struct AudioDevice: Sendable, Equatable, Hashable, Identifiable {
    public let id: String
    public var name: String
    public var transport: AudioTransport

    public init(id: String, name: String, transport: AudioTransport) {
        self.id = id
        self.name = name
        self.transport = transport
    }
}

/// What the engine did after one reconcile pass.
public enum SwitchOutcome: Sendable, Equatable {
    /// The default input already matched the policy, and nothing new was ignored.
    case none
    /// The engine changed the default input.
    case switched(to: AudioDevice, from: AudioDevice?)
    /// A new device connected, but a higher priority device stays as the input.
    case kept(current: AudioDevice, ignored: AudioDevice)
}
