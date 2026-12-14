import Testing
import PickmicCore
import PickmicL10n
@testable import PickmicAppKit

@Suite struct DeviceListBuilderTests {
    private let builtIn = AppFixture.builtIn
    private let airpods = AppFixture.airpods
    private let webcam = AppFixture.webcam

    private func items(
        connected: [AudioDevice],
        defaultUID: String?,
        priority: [String] = ["builtin"],
        automatic: Bool = true,
        ignored: Set<String> = [],
        known: [String: String] = AppFixture.names
    ) -> [DeviceItem] {
        DeviceListBuilder.items(
            connected: connected, defaultUID: defaultUID, priority: priority,
            knownNames: known, automaticEnabled: automatic, ignoredUIDs: ignored
        )
    }

    // Figma frame 01: AirPods disconnected.
    @Test func figmaFrameOneAirPodsDisconnected() {
        let result = items(connected: [builtIn], defaultUID: "builtin")
        #expect(result.map(\.name) == ["MacBook Air", "AirPods de Pedro", "Webcam Logitech"])
        #expect(result.map(\.subtitle) == [L10n.string(.subtitleBuiltIn), L10n.string(.subtitleDisconnected), L10n.string(.subtitleDisconnected)])
        #expect(result.map(\.status) == [.inUse, .disconnected, .disconnected])
    }

    // Figma frame 02: AirPods connected and ignored.
    @Test func figmaFrameTwoAirPodsIgnored() {
        let result = items(connected: [builtIn, airpods], defaultUID: "builtin", ignored: ["airpods"])
        #expect(result.map(\.subtitle) == [L10n.string(.subtitleInUseBest), L10n.string(.subtitleIgnored), L10n.string(.subtitleDisconnected)])
        #expect(result.map(\.status) == [.inUse, .connectedIgnored, .disconnected])
    }

    // Figma frame 03: automatic off, macOS picked the AirPods.
    @Test func figmaFrameThreeAutomaticOff() {
        let result = items(
            connected: [builtIn, airpods], defaultUID: "airpods", priority: ["builtin"], automatic: false
        )
        #expect(result.map(\.subtitle) == [L10n.string(.subtitleBuiltIn), L10n.string(.subtitleInUseSystem), L10n.string(.subtitleDisconnected)])
        #expect(result.map(\.status) == [.connected, .inUse, .disconnected])
    }

    @Test func rowCountNeverChangesBetweenStates() {
        let one = items(connected: [builtIn], defaultUID: "builtin")
        let two = items(connected: [builtIn, airpods], defaultUID: "builtin", ignored: ["airpods"])
        let three = items(connected: [builtIn, airpods], defaultUID: "airpods", automatic: false)
        #expect(one.count == 3)
        #expect(two.count == 3)
        #expect(three.count == 3)
        #expect(one.map(\.id) == two.map(\.id))
        #expect(two.map(\.id) == three.map(\.id))
    }

    @Test func inUseShowsTransportLabelWhenNothingIsIgnored() {
        let result = items(connected: [airpods], defaultUID: "airpods", priority: ["airpods"])
        #expect(result.first { $0.id == "airpods" }?.subtitle == L10n.string(.subtitleBluetooth))
    }

    @Test func connectedNotIgnoredShowsTransportLabel() {
        let result = items(connected: [builtIn, webcam], defaultUID: "builtin", automatic: false)
        #expect(result.first { $0.id == "webcam" }?.subtitle == L10n.string(.subtitleUSB))
        #expect(result.first { $0.id == "webcam" }?.status == .connected)
    }

    @Test func disconnectedDevicesAreListedAndKeepStatus() {
        let result = items(connected: [], defaultUID: nil)
        #expect(result.count == 3)
        #expect(result.allSatisfy { $0.status == .disconnected && $0.subtitle == L10n.string(.subtitleDisconnected) })
    }

    @Test func everyTransportLabelComesFromTheCatalog() {
        #expect(TransportPresentation.label(for: .builtIn) == L10n.string(.subtitleBuiltIn))
        #expect(TransportPresentation.label(for: .usb) == L10n.string(.subtitleUSB))
        #expect(TransportPresentation.label(for: .bluetooth) == L10n.string(.subtitleBluetooth))
        #expect(TransportPresentation.label(for: .other) == L10n.string(.subtitleOther))
        #expect(TransportPresentation.label(for: nil) == L10n.string(.subtitleOther))
    }

    @Test func orderFollowsPriorityThenConnectedThenKnown() {
        let result = items(
            connected: [builtIn, airpods, webcam], defaultUID: "builtin",
            priority: ["webcam"], automatic: false
        )
        #expect(result.map(\.id) == ["webcam", "builtin", "airpods"])
    }

    @Test func unknownPriorityUIDWithoutNameIsSkipped() {
        let result = items(connected: [builtIn], defaultUID: "builtin", priority: ["ghost", "builtin"], known: [:])
        #expect(result.map(\.id) == ["builtin"])
    }

    @Test(arguments: [
        (AudioTransport.builtIn, "laptopcomputer"),
        (.usb, "cable.connector"),
        (.bluetooth, "headphones"),
        (.other, "mic"),
    ])
    func symbolFollowsTransport(transport: AudioTransport, symbol: String) {
        let device = AudioDevice(id: "d", name: "D", transport: transport)
        let result = items(connected: [device], defaultUID: "d", priority: ["d"], known: [:])
        #expect(result.first?.symbol == symbol)
    }

    @Test func onlyTheInUseRowIsSelected() {
        let result = items(connected: [builtIn, airpods], defaultUID: "builtin", ignored: ["airpods"])
        #expect(result.map(\.isSelected) == [true, false, false])
    }
}
