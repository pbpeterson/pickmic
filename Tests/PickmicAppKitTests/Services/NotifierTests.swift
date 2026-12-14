import Testing
import UserNotifications

@testable import PickmicAppKit

private final class FakeCenter: NotificationCenterClient, @unchecked Sendable {
    // Test double: state is only touched from one test task at a time.
    var status: UNAuthorizationStatus
    var authorizationRequests = 0
    var added: [(id: String, title: String, body: String)] = []

    init(status: UNAuthorizationStatus) { self.status = status }

    func authorizationStatus() async -> UNAuthorizationStatus { status }
    func requestAuthorization() async throws -> Bool {
        authorizationRequests += 1
        return true
    }
    func add(id: String, title: String, body: String) async throws {
        added.append((id, title, body))
    }
}

@Suite("NotifierTests")
struct NotifierTests {
    @Test func asksOnlyWhenNotDetermined() async {
        let undecided = FakeCenter(status: .notDetermined)
        await UserNotificationCenterNotifier(client: undecided).requestAuthorizationIfNeeded()
        #expect(undecided.authorizationRequests == 1)

        for status in [UNAuthorizationStatus.authorized, .denied, .provisional] {
            let center = FakeCenter(status: status)
            await UserNotificationCenterNotifier(client: center).requestAuthorizationIfNeeded()
            #expect(center.authorizationRequests == 0)
        }
    }

    @Test func postAddsRequestsWithUniqueIds() async {
        let center = FakeCenter(status: .authorized)
        let notifier = UserNotificationCenterNotifier(client: center)
        await notifier.post(title: "T", body: "B")
        await notifier.post(title: "T", body: "B")
        #expect(center.added.count == 2)
        #expect(center.added[0].title == "T")
        #expect(center.added[0].body == "B")
        #expect(center.added[0].id != center.added[1].id)
    }

    @Test func withoutClientDoesNothing() async {
        let notifier = UserNotificationCenterNotifier(client: nil)
        await notifier.requestAuthorizationIfNeeded()
        await notifier.post(title: "T", body: "B")
    }

    @Test func publicInitIsSafeWithoutBundle() async {
        // Tests run as a bare binary, so there is no bundle identifier.
        #expect(Bundle.main.bundleIdentifier == nil)
        let notifier = UserNotificationCenterNotifier()
        await notifier.requestAuthorizationIfNeeded()
        await notifier.post(title: "T", body: "B")
    }
}
