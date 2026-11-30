import Foundation
import Observation
import ServiceManagement

/// The parts of `SMAppService` that `LaunchAtLogin` uses, so it can be tested with a fake.
@MainActor
protocol LoginItemService {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
}

extension SMAppService: LoginItemService {}

/// Wraps `SMAppService.mainApp` to turn launch at login on and off.
@MainActor
@Observable
final class LaunchAtLogin {
    private(set) var status: SMAppService.Status
    private(set) var errorMessage: String?

    @ObservationIgnored private let service: any LoginItemService
    @ObservationIgnored private let logger = AppLog.logger(for: LaunchAtLogin.self)

    init(service: any LoginItemService = SMAppService.mainApp) {
        self.service = service
        self.status = service.status
    }

    var isEnabled: Bool { status == .enabled }

    /// macOS wants the user to approve the login item in System Settings.
    var requiresApproval: Bool { status == .requiresApproval }

    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
            errorMessage = nil
        } catch {
            logger.error("Couldn't set launch at login to \(enabled): \(error.localizedDescription)")
            errorMessage = enabled
                ? "Couldn’t turn on Launch at login."
                : "Couldn’t turn off Launch at login."
        }
        refresh()
    }

    func refresh() {
        status = service.status
    }
}
