import Foundation
@testable import Awake

final class FakeAssertion: PowerAssertionHolding {
    let kind: PowerAssertionKind
    let name: String

    init(kind: PowerAssertionKind, name: String) {
        self.kind = kind
        self.name = name
    }
}

/// Hands out `FakeAssertion`s and tracks which are still alive (that is, held).
@MainActor
final class FakeAssertionProvider: PowerAssertionProviding {
    struct Failure: Error {}

    private struct WeakRef {
        weak var value: FakeAssertion?
    }

    private var issued: [WeakRef] = []
    var shouldFail = false

    var held: [FakeAssertion] { issued.compactMap(\.value) }

    func acquire(kind: PowerAssertionKind, name: String) throws -> any PowerAssertionHolding {
        if shouldFail { throw Failure() }
        let assertion = FakeAssertion(kind: kind, name: name)
        issued.append(WeakRef(value: assertion))
        return assertion
    }
}

@MainActor
final class FakeClock {
    var date: Date

    init(_ date: Date) {
        self.date = date
    }

    func advance(by duration: Duration) {
        date = date.addingTimeInterval(duration.timeInterval)
    }
}

@MainActor
final class FakeWakeObserver: WakeObserving {
    private var handler: (@MainActor () -> Void)?

    func observeWake(_ handler: @escaping @MainActor () -> Void) {
        self.handler = handler
    }

    func simulateWake() {
        handler?()
    }
}

@MainActor
final class FakeAppWatcher: AppTerminationWatching {
    var running: [String: Int] = [:] // bundle ID → number of running copies
    private(set) var watchedBundleID: String?
    private var onTerminate: (@MainActor () -> Void)?

    func isRunning(bundleID: String) -> Bool {
        running[bundleID, default: 0] > 0
    }

    func watch(bundleID: String, onTerminate: @escaping @MainActor () -> Void) {
        watchedBundleID = bundleID
        self.onTerminate = onTerminate
    }

    func stopWatching() {
        watchedBundleID = nil
        onTerminate = nil
    }

    func launch(_ bundleID: String) {
        running[bundleID, default: 0] += 1
    }

    /// Quits one copy and posts a termination if it's the watched app.
    func quit(_ bundleID: String) {
        running[bundleID, default: 0] -= 1
        if bundleID == watchedBundleID { onTerminate?() }
    }
}

enum TestCalendar {
    static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    static func date(hour: Int, minute: Int, day: Int = 1) -> Date {
        let components = DateComponents(year: 2026, month: 6, day: day, hour: hour, minute: minute)
        return utc.date(from: components) ?? .distantPast
    }
}

@MainActor
final class FakeBattery: BatteryMonitoring {
    var status: BatteryStatus?

    func currentStatus() -> BatteryStatus? { status }
}

@MainActor
final class FakeNotifier: Notifier {
    private(set) var posted: [(title: String, body: String)] = []

    var bodies: [String] { posted.map(\.body) }

    func post(title: String, body: String) {
        posted.append((title, body))
    }
}

/// All the fakes a controller needs, plus a throwaway `UserDefaults`.
@MainActor
final class TestHarness {
    let assertions = FakeAssertionProvider()
    let clock = FakeClock(TestCalendar.date(hour: 10, minute: 0))
    let wake = FakeWakeObserver()
    let apps = FakeAppWatcher()
    let battery = FakeBattery()
    let notifier = FakeNotifier()
    let defaults = UserDefaults(suiteName: "AwakeTests-\(UUID().uuidString)")!

    /// By default the scheduler never fires on its own; tests drive it with `tick()`.
    func makeController(
        keepDisplayOn: Bool = true,
        sleep: AwakeController.Sleep? = nil
    ) -> AwakeController {
        let clock = self.clock
        return AwakeController(
            assertions: assertions,
            keepDisplayOn: keepDisplayOn,
            clock: { clock.date },
            sleep: sleep ?? { _ in try await Task.sleep(for: .seconds(3600)) },
            calendar: TestCalendar.utc,
            wakeObserver: wake,
            appWatcher: apps,
            battery: battery,
            notifier: notifier,
            defaults: defaults
        )
    }
}
