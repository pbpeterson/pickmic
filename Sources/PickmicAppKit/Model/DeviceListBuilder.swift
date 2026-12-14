import Foundation
import PickmicCore
import PickmicL10n

/// Texts and symbols that depend on how a device connects.
enum TransportPresentation {
    static func label(for transport: AudioTransport?) -> String {
        switch transport {
        case .builtIn: L10n.string(.subtitleBuiltIn)
        case .usb: L10n.string(.subtitleUSB)
        case .bluetooth: L10n.string(.subtitleBluetooth)
        case .other, .none: L10n.string(.subtitleOther)
        }
    }

    static func symbol(for transport: AudioTransport?) -> String {
        switch transport {
        case .builtIn: "laptopcomputer"
        case .usb: "cable.connector"
        case .bluetooth: "headphones"
        case .other, .none: "mic"
        }
    }
}

/// One known microphone, connected or not, in display order.
struct DeviceEntry: Equatable {
    let id: String
    let name: String
    let transport: AudioTransport?
    let isConnected: Bool
}

/// Pure functions that turn the audio state into rows. No I/O.
public enum DeviceListBuilder {
    /// Every known device in display order: priority list first, then the other connected
    /// devices, then the other known (disconnected) ones sorted by name.
    /// A UID without a name that is not connected cannot be shown, so it is skipped.
    static func entries(
        connected: [AudioDevice],
        priority: [String],
        knownNames: [String: String],
        knownTransports: [String: AudioTransport] = [:]
    ) -> [DeviceEntry] {
        let connectedByID = Dictionary(connected.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var seen = Set<String>()
        var result: [DeviceEntry] = []

        func add(_ uid: String) {
            guard !seen.contains(uid) else { return }
            if let device = connectedByID[uid] {
                result.append(DeviceEntry(id: uid, name: device.name, transport: device.transport, isConnected: true))
            } else if let name = knownNames[uid] {
                result.append(DeviceEntry(id: uid, name: name, transport: knownTransports[uid], isConnected: false))
            } else {
                return
            }
            seen.insert(uid)
        }

        priority.forEach(add)
        connected.forEach { add($0.id) }
        knownNames
            .sorted { ($0.value, $0.key) < ($1.value, $1.key) }
            .forEach { add($0.key) }
        return result
    }

    /// Builds the popover rows.
    ///
    /// Subtitle rules:
    /// - not connected: `.subtitleDisconnected`;
    /// - in use and automatic is off: `.subtitleInUseSystem`;
    /// - in use, automatic is on and a connected device is ignored: `.subtitleInUseBest`;
    /// - connected and ignored: `.subtitleIgnored`;
    /// - otherwise: the transport label.
    public static func items(
        connected: [AudioDevice],
        defaultUID: String?,
        priority: [String],
        knownNames: [String: String],
        automaticEnabled: Bool,
        ignoredUIDs: Set<String>,
        knownTransports: [String: AudioTransport] = [:]
    ) -> [DeviceItem] {
        let entries = entries(
            connected: connected, priority: priority,
            knownNames: knownNames, knownTransports: knownTransports
        )
        let anyIgnored = connected.contains { ignoredUIDs.contains($0.id) }
        return entries.map { entry in
            let symbol = TransportPresentation.symbol(for: entry.transport)
            let label = TransportPresentation.label(for: entry.transport)
            guard entry.isConnected else {
                return DeviceItem(id: entry.id, name: entry.name, subtitle: L10n.string(.subtitleDisconnected), symbol: symbol, status: .disconnected)
            }
            if entry.id == defaultUID {
                let subtitle: String
                if !automaticEnabled {
                    subtitle = L10n.string(.subtitleInUseSystem)
                } else if anyIgnored {
                    subtitle = L10n.string(.subtitleInUseBest)
                } else {
                    subtitle = label
                }
                return DeviceItem(id: entry.id, name: entry.name, subtitle: subtitle, symbol: symbol, status: .inUse)
            }
            if ignoredUIDs.contains(entry.id) {
                return DeviceItem(id: entry.id, name: entry.name, subtitle: L10n.string(.subtitleIgnored), symbol: symbol, status: .connectedIgnored)
            }
            return DeviceItem(id: entry.id, name: entry.name, subtitle: label, symbol: symbol, status: .connected)
        }
    }
}
