import Foundation
import Testing
@testable import Awake

@MainActor
struct WhileRunningTests {
    let assertions = FakeAssertionProvider()
    let apps = FakeAppWatcher()
    let transmission = AwakeRequest.whileRunning(bundleID: "org.m0k.transmission", name: "Transmission")

    func makeController() -> AwakeController {
        AwakeController(
            assertions: assertions,
            clock: { TestCalendar.date(hour: 10, minute: 0) },
            sleep: { _ in try await Task.sleep(for: .seconds(3600)) },
            calendar: TestCalendar.utc,
            wakeObserver: nil,
            appWatcher: apps
        )
    }

    @Test func startsAndWatchesRunningApp() {
        apps.launch("org.m0k.transmission")
        let controller = makeController()
        controller.start(transmission)
        #expect(controller.mode == .whileRunning(bundleID: "org.m0k.transmission", name: "Transmission"))
        #expect(apps.watchedBundleID == "org.m0k.transmission")
        #expect(assertions.held.first?.name == "Awake: while Transmission is running")
    }

    @Test func refusesWhenAppNotRunning() {
        let controller = makeController()
        controller.start(transmission)
        #expect(controller.mode == .off)
        #expect(controller.errorMessage == "Transmission isn’t running.")
        #expect(assertions.held.isEmpty)
        #expect(apps.watchedBundleID == nil)
    }

    @Test func refusalKeepsCurrentMode() {
        let controller = makeController()
        controller.start(.indefinite)
        controller.start(transmission)
        #expect(controller.mode == .indefinite)
        #expect(assertions.held.count == 1)
    }

    @Test func stopsWhenAppQuits() {
        apps.launch("org.m0k.transmission")
        let controller = makeController()
        controller.start(transmission)
        apps.quit("org.m0k.transmission")
        #expect(controller.mode == .off)
        #expect(assertions.held.isEmpty)
        #expect(apps.watchedBundleID == nil)
    }

    @Test func staysOnWhileAnotherCopyRuns() {
        apps.launch("org.m0k.transmission")
        apps.launch("org.m0k.transmission")
        let controller = makeController()
        controller.start(transmission)
        apps.quit("org.m0k.transmission")
        #expect(controller.isActive)
        apps.quit("org.m0k.transmission")
        #expect(controller.mode == .off)
    }

    @Test func otherAppsQuittingDoNothing() {
        apps.launch("org.m0k.transmission")
        apps.launch("com.apple.TextEdit")
        let controller = makeController()
        controller.start(transmission)
        apps.quit("com.apple.TextEdit")
        #expect(controller.isActive)
    }

    @Test func switchingModeStopsWatching() {
        apps.launch("org.m0k.transmission")
        let controller = makeController()
        controller.start(transmission)
        controller.start(.indefinite)
        #expect(apps.watchedBundleID == nil)
        apps.quit("org.m0k.transmission")
        #expect(controller.mode == .indefinite)
    }

    @Test func stoppingStopsWatching() {
        apps.launch("org.m0k.transmission")
        let controller = makeController()
        controller.start(transmission)
        controller.stop()
        #expect(apps.watchedBundleID == nil)
    }

    @Test func displayToggleKeepsWatching() {
        apps.launch("org.m0k.transmission")
        let controller = makeController()
        controller.start(transmission)
        controller.setKeepDisplayOn(false)
        #expect(apps.watchedBundleID == "org.m0k.transmission")
        apps.quit("org.m0k.transmission")
        #expect(controller.mode == .off)
    }
}
