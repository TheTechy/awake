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
