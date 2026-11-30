import Foundation
import Testing
@testable import Awake

struct BatteryCutoffTests {
    private func shouldStop(percent: Int, onBattery: Bool, threshold: Int?) -> Bool {
        BatteryCutoff.shouldStop(status: BatteryStatus(percent: percent, onBattery: onBattery), threshold: threshold)
    }

    @Test func stopsOnBatteryBelowThreshold() {
        #expect(shouldStop(percent: 19, onBattery: true, threshold: 20) == true)
    }

    @Test func doesNotStopAtThreshold() {
        #expect(shouldStop(percent: 20, onBattery: true, threshold: 20) == false)
    }

    @Test(arguments: [0, 5, 19, 50])
    func neverStopsOnAC(percent: Int) {
        #expect(shouldStop(percent: percent, onBattery: false, threshold: 30) == false)
    }

    @Test func neverStopsWhenOff() {
        #expect(shouldStop(percent: 1, onBattery: true, threshold: nil) == false)
    }

    @Test func neverStopsWithoutBattery() {
        #expect(BatteryCutoff.shouldStop(status: nil, threshold: 30) == false)
    }
}

struct PreferenceKeyTests {
    @Test func batteryThresholdDefaultsAndOff() throws {
        let defaults = try #require(UserDefaults(suiteName: "AwakeTests-\(UUID().uuidString)"))
        #expect(PreferenceKey.batteryThreshold(in: defaults) == 20)
        defaults.set(30, forKey: PreferenceKey.batteryThreshold)
        #expect(PreferenceKey.batteryThreshold(in: defaults) == 30)
        defaults.set(0, forKey: PreferenceKey.batteryThreshold)
        #expect(PreferenceKey.batteryThreshold(in: defaults) == nil)
    }
}

@MainActor
struct ControllerBatteryTests {
    let env = TestHarness()

    @Test func cutsOffOnBatteryBelowThreshold() {
        env.battery.status = .init(percent: 50, onBattery: true)
        let controller = env.makeController()
        controller.start(.indefinite)

        env.battery.status = .init(percent: 19, onBattery: true)
        controller.tick()
        #expect(controller.mode == .off)
        #expect(env.assertions.held.isEmpty)
        #expect(env.notifier.posted.first?.title == "Awake turned off")
        #expect(env.notifier.bodies == ["Battery at 19%."])
    }

    @Test func neverCutsOffOnAC() {
        env.battery.status = .init(percent: 5, onBattery: false)
        let controller = env.makeController()
        controller.start(.indefinite)
        controller.tick()
        #expect(controller.isActive)
        #expect(env.notifier.posted.isEmpty)
    }

    @Test func respectsThresholdSetting() {
        env.defaults.set(10, forKey: PreferenceKey.batteryThreshold)
        env.battery.status = .init(percent: 15, onBattery: true)
        let controller = env.makeController()
        controller.start(.indefinite)
        controller.tick()
        #expect(controller.isActive)

        env.defaults.set(0, forKey: PreferenceKey.batteryThreshold) // Off
        env.battery.status = .init(percent: 2, onBattery: true)
        controller.tick()
        #expect(controller.isActive)
    }

    @Test func refusesToStartBelowThreshold() {
        env.battery.status = .init(percent: 15, onBattery: true)
        let controller = env.makeController()
        controller.start(.duration(.seconds(3600)))
        #expect(controller.mode == .off)
        #expect(controller.errorMessage == "Battery is below 20%.")
        #expect(env.notifier.posted.isEmpty)
    }

    @Test func untimedModesAreStillPolled() async throws {
        let clock = env.clock
        let controller = env.makeController(sleep: { duration in
            #expect(duration == .seconds(60))
            clock.advance(by: duration)
            try await Task.sleep(for: .milliseconds(1)) // Let the test change the battery.
        })
        env.battery.status = .init(percent: 50, onBattery: true)
        controller.start(.indefinite)
        env.battery.status = .init(percent: 10, onBattery: true)

        for _ in 0..<200 where controller.isActive {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(controller.mode == .off)
        #expect(env.notifier.bodies == ["Battery at 10%."])
    }
}

@MainActor
struct ControllerNotificationTests {
    let env = TestHarness()

    @Test func notifiesWhenTimeIsUp() {
        let controller = env.makeController()
        controller.start(.duration(.seconds(60)))
        env.clock.advance(by: .seconds(60))
        controller.tick()
        #expect(env.notifier.bodies == ["Time’s up."])
    }

    @Test func notifiesWhenAppQuits() {
        env.apps.launch("com.apple.TextEdit")
        let controller = env.makeController()
        controller.start(.whileRunning(bundleID: "com.apple.TextEdit", name: "TextEdit"))
        env.apps.quit("com.apple.TextEdit")
        #expect(env.notifier.bodies == ["TextEdit quit."])
    }

    @Test func noNotificationWhenUserStops() {
        let controller = env.makeController()
        controller.start(.indefinite)
        controller.stop()
        #expect(env.notifier.posted.isEmpty)
    }

    @Test func settingSilencesEndAndAppQuitButNotBattery() {
        env.defaults.set(false, forKey: PreferenceKey.notifyOnEnd)
        let controller = env.makeController()

        controller.start(.duration(.seconds(60)))
        env.clock.advance(by: .seconds(60))
        controller.tick()
        #expect(env.notifier.posted.isEmpty)

        controller.start(.indefinite)
        env.battery.status = .init(percent: 5, onBattery: true)
        controller.tick()
        #expect(env.notifier.bodies == ["Battery at 5%."])
    }
}
