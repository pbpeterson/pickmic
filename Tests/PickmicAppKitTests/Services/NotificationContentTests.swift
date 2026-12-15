import PickmicCore
import PickmicL10n
import Testing

@testable import PickmicAppKit

@Suite("NotificationContentTests")
struct NotificationContentTests {
    private static let builtIn = AudioDevice(id: "a", name: "MacBook Pro Microphone", transport: .builtIn)
    private static let airpods = AudioDevice(id: "b", name: "AirPods de Paulo", transport: .bluetooth)

    @Test func noneProducesNoContent() {
        #expect(NotificationContent.make(for: .none) == nil)
    }

    @Test func keptProducesKeptStrings() throws {
        let content = try #require(
            NotificationContent.make(for: .kept(current: Self.builtIn, ignored: Self.airpods)))
        #expect(content.title == L10n.string(.notificationKeptTitle))
        #expect(content.body == L10n.format(.notificationKeptBody, "AirPods de Paulo", "MacBook Pro Microphone"))
    }

    @Test(arguments: [true, false])
    func switchedProducesSwitchedStrings(hasPrevious: Bool) throws {
        let outcome = SwitchOutcome.switched(to: Self.builtIn, from: hasPrevious ? Self.airpods : nil)
        let content = try #require(NotificationContent.make(for: outcome))
        #expect(content.title == L10n.string(.notificationSwitchedTitle))
        #expect(content.body == L10n.format(.notificationSwitchedBody, "MacBook Pro Microphone"))
    }

    @Test func disconnectedProducesSwitchedTitleAndDisconnectedBody() throws {
        let content = try #require(
            NotificationContent.make(for: .disconnected(lost: Self.airpods, now: Self.builtIn)))
        #expect(content.title == L10n.string(.notificationSwitchedTitle))
        #expect(content.body == L10n.format(.notificationDisconnectedBody, "AirPods de Paulo", "MacBook Pro Microphone"))
        #expect(content.body.contains("AirPods de Paulo"))
        #expect(content.body.contains("MacBook Pro Microphone"))
    }

    @Test func connectedProducesSwitchedTitleAndConnectedBody() throws {
        let content = try #require(NotificationContent.make(for: .connected(Self.airpods)))
        #expect(content.title == L10n.string(.notificationSwitchedTitle))
        #expect(content.body == L10n.format(.notificationConnectedBody, "AirPods de Paulo"))
        #expect(content.body.contains("AirPods de Paulo"))
    }

    @Test func bodiesUseEveryPlaceholderWithTheRightName() throws {
        let current = AudioDevice(id: "c", name: "CurrentNameXyz", transport: .builtIn)
        let ignored = AudioDevice(id: "i", name: "IgnoredNameQrs", transport: .bluetooth)
        let kept = try #require(NotificationContent.make(for: .kept(current: current, ignored: ignored)))
        #expect(kept.body.contains("CurrentNameXyz"))
        #expect(kept.body.contains("IgnoredNameQrs"))
        // Positional order: %1$@ is the ignored device, %2$@ is the current one.
        #expect(kept.body == L10n.format(.notificationKeptBody, "IgnoredNameQrs", "CurrentNameXyz"))
        let switched = try #require(NotificationContent.make(for: .switched(to: current, from: ignored)))
        #expect(switched.body.contains("CurrentNameXyz"))
        #expect(!switched.body.contains("IgnoredNameQrs"))
    }
}
