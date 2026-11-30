import Foundation
import Testing
@testable import Awake

struct AwakeRequestTests {
    private let calendar = TestCalendar.utc

    @Test func durationEndsAfterDuration() {
        let now = TestCalendar.date(hour: 10, minute: 0)
        let mode = AwakeRequest.duration(.seconds(3600)).mode(now: now, calendar: calendar)
        #expect(mode == .duration(end: TestCalendar.date(hour: 11, minute: 0)))
    }

    @Test func untilLaterTodayEndsToday() {
        let now = TestCalendar.date(hour: 10, minute: 0)
        let mode = AwakeRequest.until(hour: 17, minute: 30).mode(now: now, calendar: calendar)
        #expect(mode == .until(end: TestCalendar.date(hour: 17, minute: 30)))
    }

    @Test func untilPastTimeRollsToTomorrow() {
        let now = TestCalendar.date(hour: 18, minute: 0)
        let mode = AwakeRequest.until(hour: 17, minute: 30).mode(now: now, calendar: calendar)
        #expect(mode == .until(end: TestCalendar.date(hour: 17, minute: 30, day: 2)))
    }

    @Test func untilCurrentMinuteRollsToTomorrow() {
        let now = TestCalendar.date(hour: 17, minute: 30)
        let mode = AwakeRequest.until(hour: 17, minute: 30).mode(now: now, calendar: calendar)
        #expect(mode == .until(end: TestCalendar.date(hour: 17, minute: 30, day: 2)))
    }

    @Test func untimedModesHaveNoEnd() {
        let now = TestCalendar.date(hour: 10, minute: 0)
        #expect(AwakeRequest.indefinite.mode(now: now, calendar: calendar).endDate == nil)
        let app = AwakeRequest.whileRunning(bundleID: "com.example.app", name: "Example")
        #expect(app.mode(now: now, calendar: calendar).endDate == nil)
    }
}
