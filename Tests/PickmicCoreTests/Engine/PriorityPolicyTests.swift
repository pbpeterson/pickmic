import Testing
import PickmicCore

@Suite("PriorityPolicy")
struct PriorityPolicyTests {
    struct Case: Sendable, CustomTestStringConvertible {
        let name: String
        let priority: [String]
        let connected: [AudioDevice]
        let expected: String?
        var testDescription: String { name }
    }

    static let cases: [Case] = [
        Case(name: "nothing connected", priority: ["builtin"], connected: [], expected: nil),
        Case(name: "first listed wins", priority: ["builtin", "airpods"],
             connected: [Fixture.airpods, Fixture.builtIn], expected: "builtin"),
        Case(name: "skips disconnected listed device", priority: ["usb", "airpods"],
             connected: [Fixture.airpods, Fixture.builtIn], expected: "airpods"),
        Case(name: "listed beats unlisted", priority: ["airpods"],
             connected: [Fixture.builtIn, Fixture.airpods], expected: "airpods"),
        Case(name: "unlisted keep connected order", priority: ["usb"],
             connected: [Fixture.airpods, Fixture.builtIn], expected: "airpods"),
        Case(name: "empty priority uses connected order", priority: [],
             connected: [Fixture.usb, Fixture.builtIn], expected: "usb"),
    ]

    @Test(arguments: cases)
    func desiredInput(_ testCase: Case) {
        let result = PriorityPolicy.desiredInput(priority: testCase.priority, connected: testCase.connected)
        #expect(result?.id == testCase.expected)
    }
}
