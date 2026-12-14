import ServiceManagement

/// Registers or removes the app as a login item.
public protocol LoginItemManaging: Sendable {
    /// True when the app starts at login.
    var isEnabled: Bool { get }
    /// Registers or unregisters the login item. Throws the system error on failure.
    func setEnabled(_ enabled: Bool) throws
}

/// Thin seam over `SMAppService`, so tests can use a fake.
protocol LoginItemService: Sendable {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
}

struct MainAppLoginItemService: LoginItemService {
    var status: SMAppService.Status { SMAppService.mainApp.status }
    func register() throws { try SMAppService.mainApp.register() }
    func unregister() throws { try SMAppService.mainApp.unregister() }
}

/// Login item backed by `SMAppService.mainApp`.
public struct SMAppServiceLoginItem: LoginItemManaging {
    private let service: any LoginItemService

    /// Creates a login item for the main app.
    public init() {
        self.init(service: MainAppLoginItemService())
    }

    init(service: any LoginItemService) {
        self.service = service
    }

    public var isEnabled: Bool { service.status == .enabled }

    public func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try service.register()
        } else {
            try service.unregister()
        }
    }
}
