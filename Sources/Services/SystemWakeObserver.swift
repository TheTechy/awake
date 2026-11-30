import AppKit

/// Reports when the Mac wakes from sleep. Faked in tests.
@MainActor
protocol WakeObserving: AnyObject {
    func observeWake(_ handler: @escaping @MainActor () -> Void)
}

/// Watches `NSWorkspace.didWakeNotification`.
@MainActor
final class SystemWakeObserver: WakeObserving {
    private var token: (any NSObjectProtocol)?

    func observeWake(_ handler: @escaping @MainActor () -> Void) {
        token = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated { handler() }
        }
    }
}
