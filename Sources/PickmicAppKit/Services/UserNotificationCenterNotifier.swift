import Foundation
import PickmicCore
@preconcurrency import UserNotifications

/// Thin seam over `UNUserNotificationCenter`, so tests can use a fake.
protocol NotificationCenterClient: Sendable {
    func authorizationStatus() async -> UNAuthorizationStatus
    func requestAuthorization() async throws -> Bool
    func add(id: String, title: String, body: String) async throws
}

/// The real center. It calls `UNUserNotificationCenter.current()` on each use, never at init.
struct SystemNotificationCenterClient: NotificationCenterClient {
    func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    func requestAuthorization() async throws -> Bool {
        try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
    }

    func add(id: String, title: String, body: String) async throws {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = nil
        let request = UNNotificationRequest(identifier: id, content: content, trigger: nil)
        try await UNUserNotificationCenter.current().add(request)
    }
}

/// Posts banners through the system notification center.
///
/// Does nothing when the process has no bundle identifier (bare SwiftPM binary or tests),
/// because `UNUserNotificationCenter.current()` crashes in that case.
public struct UserNotificationCenterNotifier: Notifying {
    private let client: (any NotificationCenterClient)?

    /// Creates a notifier backed by the system notification center.
    public init() {
        self.init(client: Bundle.main.bundleIdentifier == nil ? nil : SystemNotificationCenterClient())
    }

    init(client: (any NotificationCenterClient)?) {
        self.client = client
    }

    /// Asks for permission only when the user has not decided yet.
    public func requestAuthorizationIfNeeded() async {
        guard let client else { return }
        guard await client.authorizationStatus() == .notDetermined else { return }
        _ = try? await client.requestAuthorization()
    }

    /// Posts a silent notification with a unique identifier.
    public func post(title: String, body: String) async {
        guard let client else { return }
        try? await client.add(id: UUID().uuidString, title: title, body: body)
    }
}
