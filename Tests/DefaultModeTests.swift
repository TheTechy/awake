import Foundation
import Testing
@testable import Awake

@MainActor
struct DefaultModeTests {
    let env = TestHarness()

    @Test func defaultsToIndefinite() {
        #expect(PreferenceKey.defaultMode(in: env.defaults) == .indefinite)
        env.defaults.set("nonsense", forKey: PreferenceKey.defaultMode)
        #expect(PreferenceKey.defaultMode(in: env.defaults) == .indefinite)
    }

    @Test func requests() {
        #expect(DefaultMode.indefinite.request == .indefinite)
        #expect(DefaultMode.thirtyMinutes.request == .duration(.seconds(1800)))
        #expect(DefaultMode.oneHour.request == .duration(.seconds(3600)))
        #expect(DefaultMode.twoHours.request == .duration(.seconds(7200)))
    }

    @Test func toggleStartsDefaultModeThenStops() {
        let controller = env.makeController()
        controller.toggle()
        #expect(controller.mode == .indefinite)
        controller.toggle()
        #expect(controller.mode == .off)
        #expect(env.assertions.held.isEmpty)
    }

    @Test func toggleUsesCurrentSetting() {
        let controller = env.makeController()
        env.defaults.set(DefaultMode.oneHour.rawValue, forKey: PreferenceKey.defaultMode)
        controller.toggle()
        #expect(controller.mode == .duration(end: TestCalendar.date(hour: 11, minute: 0)))

        controller.toggle()
        env.defaults.set(DefaultMode.thirtyMinutes.rawValue, forKey: PreferenceKey.defaultMode)
        controller.startDefault()
        #expect(controller.mode == .duration(end: TestCalendar.date(hour: 10, minute: 30)))
    }

    @Test func toggleOffNeverNotifies() {
        let controller = env.makeController()
        controller.toggle()
        controller.toggle()
        #expect(env.notifier.posted.isEmpty)
    }

    @Test func toggleRespectsBatteryRefusal() {
        env.battery.status = BatteryStatus(percent: 10, onBattery: true)
        let controller = env.makeController()
        controller.toggle()
        #expect(controller.mode == .off)
        #expect(controller.errorMessage == "Battery is below 20%.")
    }
}
