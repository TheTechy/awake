import Foundation
import UserNotifications

/// Posts user notifications. Faked in tests.
@MainActor
protocol Notifier {
    func post(title: String, body: String)
}

/// Posts through `UserNotifications`, asking permission the first time.
@MainActor
final class UserNotifier: Notifier {
    private let presenter = ForegroundPresenter()
    private let logger = AppLog.logger(for: UserNotifier.self)

    init() {
        UNUserNotificationCenter.current().delegate = presenter
    }

    func post(title: String, body: String) {
        let logger = self.logger
        Task {
            let center = UNUserNotificationCenter.current()
            do {
                // Only shows a prompt the first time; afterwards it returns the saved choice.
                guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                    logger.info("Notifications not allowed")
                    return
                }
                let content = UNMutableNotificationContent()
                content.title = title
                content.body = body
                content.sound = .default
                let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
                try await center.add(request)
            } catch {
                logger.error("Couldn't post notification: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}

/// Shows banners even while Awake is the active app (for example, with Settings open).
private final class ForegroundPresenter: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
