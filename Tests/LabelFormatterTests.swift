import Foundation
import Testing
@testable import Awake

struct LabelFormatterTests {
    private static let remainingCases: [(seconds: Int, expected: String)] = [
        (47 * 60, "47m"),
        (72 * 60, "1h 12m"),
        (60 * 60, "1h"),
        (4 * 60 * 60, "4h"),
        (59 * 60 + 30, "1h"),      // rounds up
        (46 * 60 + 1, "47m"),      // rounds up
        (30, "1m"),                // last minute shows 1m
        (0, "0m"),
        (-5, "0m"),                // never negative
    ]

    @Test(arguments: remainingCases)
    func remainingText(_ testCase: (seconds: Int, expected: String)) {
        #expect(LabelFormatter.remainingText(.seconds(testCase.seconds)) == testCase.expected)
    }

    @Test func remainingTextIgnoresTinyFloatErrors() {
        #expect(LabelFormatter.remainingText(.seconds(3600.0000001)) == "1h")
    }

    @Test func menuBarText() {
        let end = Date()
        #expect(LabelFormatter.menuBarText(mode: .off, remaining: nil) == nil)
        #expect(LabelFormatter.menuBarText(mode: .indefinite, remaining: nil) == "∞")
        #expect(LabelFormatter.menuBarText(mode: .whileRunning(bundleID: "a", name: "A"), remaining: nil) == nil)
        #expect(LabelFormatter.menuBarText(mode: .duration(end: end), remaining: .seconds(47 * 60)) == "47m")
        #expect(LabelFormatter.menuBarText(mode: .until(end: end), remaining: .seconds(72 * 60)) == "1h 12m")
    }

    @Test func statusText() {
        #expect(LabelFormatter.statusText(mode: .off, remaining: nil) == "Off")
        #expect(LabelFormatter.statusText(mode: .indefinite, remaining: nil) == "On")
        #expect(LabelFormatter.statusText(mode: .duration(end: Date()), remaining: .seconds(47 * 60)) == "On · 47m left")
    }

    @Test func detailText() {
        let calendar = TestCalendar.utc
        let now = TestCalendar.date(hour: 10, minute: 0)

        #expect(LabelFormatter.detailText(mode: .indefinite, keepDisplayOn: true, now: now, calendar: calendar)
            == "Until you turn it off · Display on")
        #expect(LabelFormatter.detailText(
            mode: .whileRunning(bundleID: "a", name: "Transmission"), keepDisplayOn: false, now: now, calendar: calendar
        ) == "While Transmission is running · Display off")

        let today = LabelFormatter.detailText(
            mode: .until(end: TestCalendar.date(hour: 17, minute: 30)), keepDisplayOn: true, now: now, calendar: calendar
        )
        #expect(today.hasPrefix("Ends ") && !today.contains("tomorrow"))

        let tomorrow = LabelFormatter.detailText(
            mode: .until(end: TestCalendar.date(hour: 9, minute: 0, day: 2)), keepDisplayOn: true, now: now, calendar: calendar
        )
        #expect(tomorrow.hasPrefix("Ends tomorrow "))
    }
}

struct SpokenLabelTests {
    private static let cases: [(seconds: Int, expected: String)] = [
        (47 * 60, "47 minutes"),
        (30, "1 minute"),
        (60 * 60, "1 hour"),
        (72 * 60, "1 hour 12 minutes"),
        (2 * 60 * 60 + 60, "2 hours 1 minute"),
        (-5, "0 minutes"),
    ]

    @Test(arguments: cases)
    func spokenRemaining(_ testCase: (seconds: Int, expected: String)) {
        #expect(LabelFormatter.spokenRemaining(.seconds(testCase.seconds)) == testCase.expected)
    }

    @Test func spokenStatus() {
        #expect(LabelFormatter.spokenStatus(mode: .off, remaining: nil) == "Off")
        #expect(LabelFormatter.spokenStatus(mode: .indefinite, remaining: nil) == "On, indefinitely")
        #expect(LabelFormatter.spokenStatus(mode: .whileRunning(bundleID: "a", name: "TextEdit"), remaining: nil)
            == "On, while TextEdit is running")
        #expect(LabelFormatter.spokenStatus(mode: .duration(end: Date()), remaining: .seconds(47 * 60))
            == "On, 47 minutes left")
    }
}
