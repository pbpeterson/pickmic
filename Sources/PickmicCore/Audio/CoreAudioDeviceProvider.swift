import CoreAudio
import Foundation

/// Errors from the audio device layer.
public enum AudioDeviceError: Error, Equatable, Sendable {
    /// No input device has this UID.
    case unknownDevice(String)
    /// A CoreAudio call returned this non-zero status.
    case coreAudio(OSStatus)

    /// Throws `.coreAudio` when the status is not `noErr`.
    static func check(_ status: OSStatus) throws {
        if status != noErr { throw AudioDeviceError.coreAudio(status) }
    }
}

/// Raw facts about one CoreAudio device.
struct HardwareDevice: Sendable, Equatable {
    var deviceID: UInt32
    var uid: String
    var name: String
    var inputChannelCount: Int
    var transportType: UInt32
}

/// Thin seam over the CoreAudio C API. A fake replaces it in tests.
protocol AudioHardwareClient: Sendable {
    func allDevices() throws -> [HardwareDevice]
    func defaultInputDeviceID() throws -> UInt32
    func setDefaultInputDeviceID(_ id: UInt32) throws
    /// Calls `handler` when the device list or default input changes. Returns a function that stops it.
    func observe(_ handler: @escaping @Sendable () -> Void) -> @Sendable () -> Void
}

/// Real CoreAudio implementation of `AudioHardwareClient`.
struct SystemAudioHardware: AudioHardwareClient {
    private static let system = AudioObjectID(kAudioObjectSystemObject)

    private static func address(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    /// Reads a plain value property. `T` must be bitwise copyable: CoreAudio writes raw bytes into it.
    private func value<T: BitwiseCopyable>(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector, as: T.Type, initial: T) throws -> T {
        var address = Self.address(selector)
        var result = initial
        var size = UInt32(MemoryLayout<T>.size)
        try AudioDeviceError.check(AudioObjectGetPropertyData(object, &address, 0, nil, &size, &result))
        return result
    }

    private func string(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) throws -> String {
        var address = Self.address(selector)
        var result: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        try AudioDeviceError.check(AudioObjectGetPropertyData(object, &address, 0, nil, &size, &result))
        return (result?.takeRetainedValue() as String?) ?? ""
    }

    private func inputChannelCount(_ object: AudioObjectID) throws -> Int {
        var address = Self.address(kAudioDevicePropertyStreamConfiguration, scope: kAudioObjectPropertyScopeInput)
        var size: UInt32 = 0
        try AudioDeviceError.check(AudioObjectGetPropertyDataSize(object, &address, 0, nil, &size))
        guard size > 0 else { return 0 }
        let raw = UnsafeMutableRawPointer.allocate(
            byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { raw.deallocate() }
        try AudioDeviceError.check(AudioObjectGetPropertyData(object, &address, 0, nil, &size, raw))
        let list = UnsafeMutableAudioBufferListPointer(raw.assumingMemoryBound(to: AudioBufferList.self))
        return list.reduce(0) { $0 + Int($1.mNumberChannels) }
    }

    func allDevices() throws -> [HardwareDevice] {
        var address = Self.address(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        try AudioDeviceError.check(AudioObjectGetPropertyDataSize(Self.system, &address, 0, nil, &size))
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        try AudioDeviceError.check(AudioObjectGetPropertyData(Self.system, &address, 0, nil, &size, &ids))
        return ids.compactMap { id in
            // A device can vanish between the list call and these reads. Skip it then.
            guard let channels = try? inputChannelCount(id),
                let uid = try? string(id, kAudioDevicePropertyDeviceUID),
                let name = try? string(id, kAudioObjectPropertyName)
            else { return nil }
            let transport = (try? value(id, kAudioDevicePropertyTransportType, as: UInt32.self, initial: 0)) ?? 0
            return HardwareDevice(
                deviceID: id, uid: uid, name: name, inputChannelCount: channels, transportType: transport)
        }
    }

    func defaultInputDeviceID() throws -> UInt32 {
        try value(Self.system, kAudioHardwarePropertyDefaultInputDevice, as: UInt32.self, initial: 0)
    }

    func setDefaultInputDeviceID(_ id: UInt32) throws {
        var address = Self.address(kAudioHardwarePropertyDefaultInputDevice)
        var device = id
        try AudioDeviceError.check(
            AudioObjectSetPropertyData(
                Self.system, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &device))
    }

    func observe(_ handler: @escaping @Sendable () -> Void) -> @Sendable () -> Void {
        let queue = DispatchQueue(label: "pickmic.audio.changes")
        let block: AudioObjectPropertyListenerBlock = { _, _ in handler() }
        let selectors = [kAudioHardwarePropertyDevices, kAudioHardwarePropertyDefaultInputDevice]
        for selector in selectors {
            var address = Self.address(selector)
            AudioObjectAddPropertyListenerBlock(Self.system, &address, queue, block)
        }
        // The block is not Sendable in the SDK, but it only calls the Sendable handler.
        nonisolated(unsafe) let registered = block
        return {
            for selector in selectors {
                var address = Self.address(selector)
                AudioObjectRemovePropertyListenerBlock(Self.system, &address, queue, registered)
            }
        }
    }
}

/// `AudioDeviceProviding` backed by CoreAudio.
public struct CoreAudioDeviceProvider: AudioDeviceProviding {
    private let hardware: any AudioHardwareClient

    /// Creates a provider that talks to the real audio hardware.
    public init() {
        self.hardware = SystemAudioHardware()
    }

    init(hardware: any AudioHardwareClient) {
        self.hardware = hardware
    }

    private static func transport(_ raw: UInt32) -> AudioTransport {
        switch raw {
        case kAudioDeviceTransportTypeBuiltIn: .builtIn
        case kAudioDeviceTransportTypeUSB: .usb
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE: .bluetooth
        default: .other
        }
    }

    private func inputHardware() throws -> [HardwareDevice] {
        try hardware.allDevices().filter {
            $0.inputChannelCount > 0
                && $0.transportType != kAudioDeviceTransportTypeAggregate
                && $0.transportType != kAudioDeviceTransportTypeVirtual
        }
    }

    /// All connected input devices. Aggregate and virtual devices are excluded.
    public func inputDevices() throws -> [AudioDevice] {
        try inputHardware().map {
            AudioDevice(id: $0.uid, name: $0.name, transport: Self.transport($0.transportType))
        }
    }

    /// UID of the default input device, or nil when there is none.
    public func defaultInputUID() throws -> String? {
        let id = try hardware.defaultInputDeviceID()
        guard id != UInt32(kAudioObjectUnknown) else { return nil }
        return try hardware.allDevices().first { $0.deviceID == id }?.uid
    }

    /// Sets the default input device. Throws `AudioDeviceError.unknownDevice` for an unknown UID.
    public func setDefaultInput(uid: String) throws {
        guard let device = try inputHardware().first(where: { $0.uid == uid }) else {
            throw AudioDeviceError.unknownDevice(uid)
        }
        try hardware.setDefaultInputDeviceID(device.deviceID)
    }

    /// Emits a value when the device list or the default input changes.
    public func changes() -> AsyncStream<Void> {
        let hardware = hardware
        return AsyncStream { continuation in
            let cancel = hardware.observe { continuation.yield() }
            continuation.onTermination = { _ in cancel() }
        }
    }
}
