import AppKit
import Observation

/// A regular (Dock) app that's running, for the "While app runs…" picker.
struct RunningApp: Identifiable {
    let bundleID: String
    let name: String
    let icon: NSImage?

    var id: String { bundleID }
}

/// Running regular apps sorted by name, kept up to date as apps launch and quit.
@MainActor
@Observable
final class RunningAppsList {
    private(set) var apps: [RunningApp] = []

    @ObservationIgnored private var tokens: [any NSObjectProtocol] = []

    init() {
        refresh()
        let center = NSWorkspace.shared.notificationCenter
        let names = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.didActivateApplicationNotification, // Some apps become regular after launch.
        ]
        tokens = names.map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
        }
    }

    func refresh() {
        let ownID = Bundle.main.bundleIdentifier
        var seen = Set<String>()
        apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && !$0.isTerminated }
            .compactMap { app -> RunningApp? in
                guard let bundleID = app.bundleIdentifier, bundleID != ownID,
                      seen.insert(bundleID).inserted else { return nil }
                return RunningApp(
                    bundleID: bundleID,
                    name: app.localizedName ?? bundleID,
                    icon: Self.smallIcon(app.icon)
                )
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static func smallIcon(_ icon: NSImage?) -> NSImage? {
        guard let copy = icon?.copy() as? NSImage else { return nil }
        copy.size = NSSize(width: 16, height: 16)
        return copy
    }
}
