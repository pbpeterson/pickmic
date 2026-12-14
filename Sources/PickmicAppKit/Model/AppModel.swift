import Foundation
import Observation
import PickmicCore

/// One line of the popover list.
public struct DeviceItem: Sendable, Equatable, Identifiable {
    public enum Status: Sendable, Equatable { case inUse, connectedIgnored, connected, disconnected }
    public let id: String
    public let name: String
    public let subtitle: String
    public let symbol: String        // SF Symbol name
    public let status: Status
    public var isSelected: Bool { status == .inUse }
    public init(id: String, name: String, subtitle: String, symbol: String, status: Status) {
        self.id = id; self.name = name; self.subtitle = subtitle; self.symbol = symbol; self.status = status
    }
}

/// Wires the engine, the settings, the notifier and the login item to the views.
@MainActor @Observable
public final class AppModel {
    /// One row of the Settings priority list.
    public struct PriorityItem: Sendable, Equatable, Identifiable {
        public let id: String
        public let position: Int
        public let name: String
        public let subtitle: String
        public let symbol: String
        public let isConnected: Bool
    }

    /// Rows of the popover list. Known devices that are not connected stay in the list.
    public private(set) var devices: [DeviceItem] = []
    /// Rows of the Settings priority list, position 1 first.
    public private(set) var priorityItems: [PriorityItem] = []
    /// True after the login item service threw an error. The view shows a message.
    public private(set) var loginItemFailed = false

    private var automaticState: Bool
    private var notifyState: Bool
    private var restoreState: Bool
    private var openAtLoginState: Bool

    @ObservationIgnored private let provider: any AudioDeviceProviding
    @ObservationIgnored private let settings: any SettingsStoring
    @ObservationIgnored private let notifier: any Notifying
    @ObservationIgnored private let loginItem: any LoginItemManaging
    @ObservationIgnored private let engine: SwitchEngine
    @ObservationIgnored private var tasks: [Task<Void, Never>] = []
    @ObservationIgnored private var transports: [String: AudioTransport] = [:]

    public init(
        provider: any AudioDeviceProviding,
        settings: any SettingsStoring,
        notifier: any Notifying,
        loginItem: any LoginItemManaging
    ) {
        self.provider = provider
        self.settings = settings
        self.notifier = notifier
        self.loginItem = loginItem
        self.engine = SwitchEngine(provider: provider, settings: settings)
        self.automaticState = settings.automaticEnabled
        self.notifyState = settings.notifyOnSwitch
        self.restoreState = settings.restoreSystemDefaultOnDisable
        self.openAtLoginState = loginItem.isEnabled
    }

    // MARK: Settings mirrors

    /// Automatic mode. Setting it writes the setting and applies the change in the background.
    public var automaticEnabled: Bool {
        get { automaticState }
        set { Task { await setAutomatic(newValue) } }
    }

    /// Show a notification when the engine switches or keeps the input.
    public var notifyOnSwitch: Bool {
        get { notifyState }
        set {
            notifyState = newValue
            settings.notifyOnSwitch = newValue
        }
    }

    /// Give the input back to macOS when automatic mode turns off.
    public var restoreSystemDefaultOnDisable: Bool {
        get { restoreState }
        set {
            restoreState = newValue
            settings.restoreSystemDefaultOnDisable = newValue
        }
    }

    /// Open the app at login. If the login item service fails, the value goes back and `loginItemFailed` is set.
    public var openAtLogin: Bool {
        get { openAtLoginState }
        set { setOpenAtLogin(newValue) }
    }

    // MARK: Lifecycle

    /// Starts the engine loop and the change subscription. Call once at launch. Returns when both run.
    public func start() async {
        guard tasks.isEmpty else { return }
        // Show the devices first. The permission prompt can wait for the user for a long time,
        // so it must never block the list or the engine.
        reload()
        let notifier = notifier
        tasks.append(Task { await notifier.requestAuthorizationIfNeeded() })
        let engine = engine
        // The model lives as long as the app, so a strong capture is fine here.
        tasks.append(Task { [self] in
            await engine.run { outcome in
                await self.handle(outcome)
            }
        })
        let changes = provider.changes()
        tasks.append(Task { [self] in
            for await _ in changes { reload() }
        })
    }

    /// Reads the audio state again and rebuilds `devices` and `priorityItems`.
    public func reload() {
        let connected = (try? provider.inputDevices()) ?? []
        let defaultUID = (try? provider.defaultInputUID()) ?? nil
        for device in connected { transports[device.id] = device.transport }

        var names = settings.knownDeviceNames
        var namesChanged = false
        for device in connected where names[device.id] != device.name {
            names[device.id] = device.name
            namesChanged = true
        }
        if namesChanged { settings.knownDeviceNames = names }

        let ignored: Set<String> = automaticState
            ? Set(connected.map(\.id).filter { $0 != defaultUID })
            : []
        let priority = settings.priorityUIDs
        devices = DeviceListBuilder.items(
            connected: connected, defaultUID: defaultUID, priority: priority, knownNames: names,
            automaticEnabled: automaticState, ignoredUIDs: ignored, knownTransports: transports
        )
        priorityItems = DeviceListBuilder.entries(
            connected: connected, priority: priority, knownNames: names, knownTransports: transports
        )
        .enumerated()
        .map { index, entry in
            PriorityItem(
                id: entry.id, position: index + 1, name: entry.name,
                subtitle: TransportPresentation.label(for: entry.transport),
                symbol: TransportPresentation.symbol(for: entry.transport),
                isConnected: entry.isConnected
            )
        }
    }

    // MARK: Actions

    /// Turns automatic mode on or off. On: reconcile. Off: restore the macOS choice when the setting asks for it.
    public func setAutomatic(_ enabled: Bool) async {
        guard enabled != automaticState else { return }
        automaticState = enabled
        settings.automaticEnabled = enabled
        if enabled {
            _ = try? await engine.reconcile()
        } else if settings.restoreSystemDefaultOnDisable {
            _ = try? await engine.restoreSystemChoice()
        }
        reload()
    }

    /// The user picked a device in the popover. Automatic on: the device becomes the first priority.
    /// Automatic off: the default input changes directly and the priority list stays as it is.
    public func select(deviceID: String) async {
        guard let item = devices.first(where: { $0.id == deviceID }), item.status != .disconnected else { return }
        if automaticState {
            var priority = settings.priorityUIDs.filter { $0 != deviceID }
            priority.insert(deviceID, at: 0)
            settings.priorityUIDs = priority
            _ = try? await engine.reconcile()
        } else {
            try? provider.setDefaultInput(uid: deviceID)
        }
        reload()
    }

    /// Moves rows of the priority list. Same meaning as SwiftUI `onMove`. Writes the full order.
    public func movePriority(from offsets: IndexSet, to destination: Int) async {
        var order = priorityItems.map(\.id)
        let moving = offsets.sorted().map { order[$0] }
        let shift = offsets.filter { $0 < destination }.count
        for index in offsets.sorted(by: >) { order.remove(at: index) }
        order.insert(contentsOf: moving, at: destination - shift)
        settings.priorityUIDs = order
        if automaticState { _ = try? await engine.reconcile() }
        reload()
    }

    /// Applies the login item setting. On error the setting goes back and `loginItemFailed` is set.
    public func setOpenAtLogin(_ enabled: Bool) {
        let previous = openAtLoginState
        do {
            try loginItem.setEnabled(enabled)
            openAtLoginState = enabled
            settings.openAtLogin = enabled
            loginItemFailed = false
        } catch {
            openAtLoginState = previous
            settings.openAtLogin = previous
            loginItemFailed = true
        }
    }

    // MARK: Engine results

    private func handle(_ outcome: SwitchOutcome) async {
        reload()
        guard settings.notifyOnSwitch else { return }
        switch outcome {
        case .switched, .kept:
            if let content = NotificationContent.make(for: outcome) {
                await notifier.post(title: content.title, body: content.body)
            }
        case .none:
            break
        }
    }
}
