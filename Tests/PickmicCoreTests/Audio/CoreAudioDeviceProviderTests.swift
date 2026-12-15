import CoreAudio
import Foundation
import Testing

@testable import PickmicCore

/// In-memory hardware used to test the provider logic without CoreAudio.
private final class FakeHardware: AudioHardwareClient, @unchecked Sendable {
    // Safe: tests use it from one task and guard shared state with the lock.
    let lock = NSLock()
    private var _devices: [HardwareDevice]
    private var _defaultID: UInt32
    private var _setCalls: [UInt32] = []
    var setError: AudioDeviceError?
    var handler: (@Sendable () -> Void)?
    private(set) var cancelCount = 0

    init(devices: [HardwareDevice], defaultID: UInt32 = UInt32(kAudioObjectUnknown)) {
        _devices = devices
        _defaultID = defaultID
    }

    var setCalls: [UInt32] { lock.withLock { _setCalls } }

    func allDevices() throws -> [HardwareDevice] { lock.withLock { _devices } }
    func defaultInputDeviceID() throws -> UInt32 { lock.withLock { _defaultID } }
    func setDefaultInputDeviceID(_ id: UInt32) throws {
        if let setError { throw setError }
        lock.withLock {
            _setCalls.append(id)
            _defaultID = id
        }
    }
    func observe(_ handler: @escaping @Sendable () -> Void) -> @Sendable () -> Void {
        lock.withLock { self.handler = handler }
        return { [self] in lock.withLock { cancelCount += 1 } }
    }
}

private func hw(
    _ id: UInt32, uid: String, name: String, channels: Int = 1,
    transport: UInt32 = kAudioDeviceTransportTypeBuiltIn
) -> HardwareDevice {
    HardwareDevice(deviceID: id, uid: uid, name: name, inputChannelCount: channels, transportType: transport)
}

@Suite struct CoreAudioDeviceProviderTests {
    @Test func keepsOnlyDevicesWithInputChannels() throws {
        let fake = FakeHardware(devices: [
            hw(1, uid: "mic", name: "Mic", channels: 2),
            hw(2, uid: "speakers", name: "Speakers", channels: 0),
        ])
        let devices = try CoreAudioDeviceProvider(hardware: fake).inputDevices()
        #expect(devices.map(\.id) == ["mic"])
    }

    @Test func excludesAggregateAndVirtualDevices() throws {
        let fake = FakeHardware(devices: [
            hw(1, uid: "agg", name: "Agg", transport: kAudioDeviceTransportTypeAggregate),
            hw(2, uid: "virt", name: "Virt", transport: kAudioDeviceTransportTypeVirtual),
            hw(3, uid: "real", name: "Real"),
        ])
        let devices = try CoreAudioDeviceProvider(hardware: fake).inputDevices()
        #expect(devices.map(\.id) == ["real"])
    }

    @Test func mapsUIDNameAndTransport() throws {
        let fake = FakeHardware(devices: [
            hw(1, uid: "a", name: "A", transport: kAudioDeviceTransportTypeBuiltIn),
            hw(2, uid: "b", name: "B", transport: kAudioDeviceTransportTypeUSB),
            hw(3, uid: "c", name: "C", transport: kAudioDeviceTransportTypeBluetooth),
            hw(4, uid: "d", name: "D", transport: kAudioDeviceTransportTypeBluetoothLE),
            hw(5, uid: "e", name: "E", transport: kAudioDeviceTransportTypeHDMI),
        ])
        let devices = try CoreAudioDeviceProvider(hardware: fake).inputDevices()
        #expect(devices == [
            AudioDevice(id: "a", name: "A", transport: .builtIn),
            AudioDevice(id: "b", name: "B", transport: .usb),
            AudioDevice(id: "c", name: "C", transport: .bluetooth),
            AudioDevice(id: "d", name: "D", transport: .bluetooth),
            AudioDevice(id: "e", name: "E", transport: .other),
        ])
    }

    @Test func defaultInputUIDIsNilWhenUnknown() throws {
        let fake = FakeHardware(devices: [hw(1, uid: "mic", name: "Mic")])
        #expect(try CoreAudioDeviceProvider(hardware: fake).defaultInputUID() == nil)
    }

    @Test func defaultInputUIDResolvesToDeviceUID() throws {
        let fake = FakeHardware(devices: [hw(7, uid: "mic", name: "Mic")], defaultID: 7)
        #expect(try CoreAudioDeviceProvider(hardware: fake).defaultInputUID() == "mic")
    }

    @Test func setDefaultInputUsesNumericIDOfUID() throws {
        let fake = FakeHardware(devices: [
            hw(1, uid: "a", name: "A"), hw(2, uid: "b", name: "B"),
        ])
        try CoreAudioDeviceProvider(hardware: fake).setDefaultInput(uid: "b")
        #expect(fake.setCalls == [2])
    }

    @Test func setDefaultInputThrowsUnknownDevice() {
        let fake = FakeHardware(devices: [hw(1, uid: "a", name: "A")])
        let provider = CoreAudioDeviceProvider(hardware: fake)
        #expect(throws: AudioDeviceError.unknownDevice("missing")) {
            try provider.setDefaultInput(uid: "missing")
        }
        #expect(fake.setCalls.isEmpty)
    }

    @Test func setDefaultInputRejectsOutputOnlyDevice() {
        let fake = FakeHardware(devices: [hw(1, uid: "spk", name: "Spk", channels: 0)])
        let provider = CoreAudioDeviceProvider(hardware: fake)
        #expect(throws: AudioDeviceError.unknownDevice("spk")) {
            try provider.setDefaultInput(uid: "spk")
        }
    }

    @Test func setDefaultInputPropagatesCoreAudioError() {
        let fake = FakeHardware(devices: [hw(1, uid: "a", name: "A")])
        fake.setError = .coreAudio(-50)
        let provider = CoreAudioDeviceProvider(hardware: fake)
        #expect(throws: AudioDeviceError.coreAudio(-50)) {
            try provider.setDefaultInput(uid: "a")
        }
    }

    @Test func statusCheckMapsNonZeroToError() throws {
        try AudioDeviceError.check(0)
        #expect(throws: AudioDeviceError.coreAudio(1_852_797_029)) {
            try AudioDeviceError.check(1_852_797_029)
        }
    }

    @Test func changesYieldsOnCallbackAndCancelsOnTermination() async {
        let fake = FakeHardware(devices: [])
        let provider = CoreAudioDeviceProvider(hardware: fake)
        let task = Task { () -> Bool in
            var iterator = provider.changes().makeAsyncIterator()
            return await iterator.next() != nil
        }
        // Wait until the listener is registered.
        while fake.lock.withLock({ fake.handler }) == nil { await Task.yield() }
        fake.lock.withLock { fake.handler }?()
        #expect(await task.value)
        // The iterator is gone, so the stream terminates and removes the listener.
        for _ in 0..<1000 where fake.cancelCount == 0 { try? await Task.sleep(for: .milliseconds(5)) }
        #expect(fake.cancelCount == 1)
    }
}

/// Read-only test on the real hardware. It never changes the default input.
@Suite struct CoreAudioRealHardwareTests {
    @Test func listsRealInputDevicesReadOnly() throws {
        let provider = CoreAudioDeviceProvider()
        let devices = try provider.inputDevices()
        for device in devices {
            #expect(!device.id.isEmpty)
            #expect(!device.name.isEmpty)
        }
        // The default input is in the list, unless it is a device the provider hides on purpose.
        // Example: CI machines have no microphone, and their default input is the virtual "NullAudioDevice".
        if let uid = try provider.defaultInputUID(), !devices.map(\.id).contains(uid) {
            let hidden = try SystemAudioHardware().allDevices().first { $0.uid == uid }
            let hiddenTypes = [kAudioDeviceTransportTypeAggregate, kAudioDeviceTransportTypeVirtual]
            #expect(hidden.map { hiddenTypes.contains($0.transportType) } == true,
                    "default input \(uid) is missing from the list and is not virtual or aggregate")
        }
    }
}
