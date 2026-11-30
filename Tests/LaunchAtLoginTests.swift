import ServiceManagement
import Testing
@testable import Awake

@MainActor
private final class FakeLoginItemService: LoginItemService {
    struct Failure: Error {}

    var status: SMAppService.Status = .notRegistered
    var shouldFail = false

    func register() throws {
        if shouldFail { throw Failure() }
        status = .enabled
    }

    func unregister() throws {
        if shouldFail { throw Failure() }
        status = .notRegistered
    }
}

@MainActor
struct LaunchAtLoginTests {
    @Test func enablingAndDisablingUpdatesStatus() {
        let service = FakeLoginItemService()
        let launchAtLogin = LaunchAtLogin(service: service)
        #expect(!launchAtLogin.isEnabled)

        launchAtLogin.setEnabled(true)
        #expect(launchAtLogin.isEnabled)
        #expect(launchAtLogin.errorMessage == nil)

        launchAtLogin.setEnabled(false)
        #expect(!launchAtLogin.isEnabled)
    }

    @Test func failureSetsErrorAndKeepsStatus() {
        let service = FakeLoginItemService()
        service.shouldFail = true
        let launchAtLogin = LaunchAtLogin(service: service)

        launchAtLogin.setEnabled(true)
        #expect(!launchAtLogin.isEnabled)
        #expect(launchAtLogin.errorMessage != nil)
    }

    @Test func reportsRequiresApproval() {
        let service = FakeLoginItemService()
        service.status = .requiresApproval
        #expect(LaunchAtLogin(service: service).requiresApproval)
    }

    @Test func logCategoryIsTypeName() {
        #expect(AppLog.category(for: LaunchAtLogin.self) == "LaunchAtLogin")
    }
}
