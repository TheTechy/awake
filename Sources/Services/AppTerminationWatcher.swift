import AppKit

/// Reports whether an app is running and when it quits. Faked in tests.
@MainActor
protocol AppTerminationWatching: AnyObject {
    func isRunning(bundleID: String) -> Bool
    /// Calls `onTerminate` whenever an app with this bundle ID quits. Replaces any previous watch.
    func watch(bundleID: String, onTerminate: @escaping @MainActor () -> Void)
    func stopWatching()
}

/// Watches `NSWorkspace.didTerminateApplicationNotification`.
@MainActor
final class AppTerminationWatcher: AppTerminationWatching {
    private var token: (any NSObjectProtocol)?

    func isRunning(bundleID: String) -> Bool {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .contains { !$0.isTerminated }
    }

    func watch(bundleID: String, onTerminate: @escaping @MainActor () -> Void) {
        stopWatching()
        token = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            let quitID = app?.bundleIdentifier
            MainActor.assumeIsolated {
                if quitID == bundleID { onTerminate() }
            }
        }
    }

    func stopWatching() {
        if let token {
            NSWorkspace.shared.notificationCenter.removeObserver(token)
        }
        token = nil
    }
}
