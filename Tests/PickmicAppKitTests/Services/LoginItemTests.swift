import ServiceManagement
import Testing

@testable import PickmicAppKit

private struct FakeError: Error {}

private final class FakeService: LoginItemService, @unchecked Sendable {
    // Test double: state is only touched from one test task at a time.
    var status: SMAppService.Status
    var registerCalls = 0
    var unregisterCalls = 0
    var shouldThrow = false

    init(status: SMAppService.Status) { self.status = status }

    func register() throws {
        registerCalls += 1
        if shouldThrow { throw FakeError() }
    }
    func unregister() throws {
        unregisterCalls += 1
        if shouldThrow { throw FakeError() }
    }
}

@Suite("LoginItemTests")
struct LoginItemTests {
    @Test func isEnabledOnlyWhenStatusIsEnabled() {
        let cases: [(SMAppService.Status, Bool)] = [
            (.enabled, true), (.notRegistered, false), (.requiresApproval, false), (.notFound, false),
        ]
        for (status, expected) in cases {
            #expect(SMAppServiceLoginItem(service: FakeService(status: status)).isEnabled == expected)
        }
    }

    @Test func setEnabledRegistersAndUnregisters() throws {
        let service = FakeService(status: .notRegistered)
        let item = SMAppServiceLoginItem(service: service)
        try item.setEnabled(true)
        #expect(service.registerCalls == 1 && service.unregisterCalls == 0)
        try item.setEnabled(false)
        #expect(service.registerCalls == 1 && service.unregisterCalls == 1)
    }

    @Test func errorsPropagate() {
        let service = FakeService(status: .notRegistered)
        service.shouldThrow = true
        let item = SMAppServiceLoginItem(service: service)
        #expect(throws: FakeError.self) { try item.setEnabled(true) }
        #expect(throws: FakeError.self) { try item.setEnabled(false) }
    }
}
