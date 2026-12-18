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
    /// The engine changed the active input to a different device.
    case switched(to: AudioDevice, from: AudioDevice?)
    /// A lower-priority device appeared or stole the input, so the current microphone stays as the input.
    case kept(current: AudioDevice, ignored: AudioDevice)
    /// The input device disconnected. `now` is the new input: macOS picked it, or the engine set it.
    case disconnected(lost: AudioDevice, now: AudioDevice)
    /// A device connected and macOS made it the input, as the policy wants. The engine changed nothing.
    case connected(AudioDevice)
}
