import PickmicCore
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
        #expect(content.title == "Microfone mantido")
        #expect(content.body == "AirPods de Paulo conectado. Mantendo MacBook Pro Microphone como entrada.")
    }

    @Test(arguments: [true, false])
    func switchedProducesSwitchedStrings(hasPrevious: Bool) throws {
        let outcome = SwitchOutcome.switched(to: Self.builtIn, from: hasPrevious ? Self.airpods : nil)
        let content = try #require(NotificationContent.make(for: outcome))
        #expect(content.title == "Microfone trocado")
        #expect(content.body == "Usando MacBook Pro Microphone como entrada.")
    }
}
