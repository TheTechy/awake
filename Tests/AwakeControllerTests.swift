import Foundation
import Testing
@testable import Awake

@MainActor
struct AwakeControllerTests {
    let assertions = FakeAssertionProvider()
    let clock = FakeClock(TestCalendar.date(hour: 10, minute: 0))
    let wake = FakeWakeObserver()
    let apps = FakeAppWatcher()

    /// A controller whose scheduler never fires on its own; tests drive it with `tick()`.
    func makeController(keepDisplayOn: Bool = true) -> AwakeController {
        let clock = self.clock
        return AwakeController(
            assertions: assertions,
            keepDisplayOn: keepDisplayOn,
            clock: { clock.date },
            sleep: { _ in try await Task.sleep(for: .seconds(3600)) },
            calendar: TestCalendar.utc,
            wakeObserver: wake,
            appWatcher: apps
        )
    }

    @Test func startsOff() {
        let controller = makeController()
        #expect(controller.mode == .off)
        #expect(assertions.held.isEmpty)
    }

    @Test func startHoldsOneNamedDisplayAssertion() {
        let controller = makeController()
        controller.start(.indefinite)
        #expect(controller.mode == .indefinite)
        #expect(assertions.held.count == 1)
        #expect(assertions.held.first?.kind == .preventDisplaySleep)
        #expect(assertions.held.first?.name == "Awake: indefinitely")
    }

    @Test func stopReleasesAssertion() {
        let controller = makeController()
        controller.start(.indefinite)
        controller.stop()
        #expect(controller.mode == .off)
        #expect(assertions.held.isEmpty)
    }

    @Test func newModeReplacesOld() {
        let controller = makeController()
        controller.start(.duration(.seconds(3600)))
        controller.start(.duration(.seconds(900)))
        #expect(controller.mode == .duration(end: TestCalendar.date(hour: 10, minute: 15)))
        #expect(assertions.held.count == 1)
    }

    @Test func failedAssertionStaysOff() {
        assertions.shouldFail = true
        let controller = makeController()
        controller.start(.indefinite)
        #expect(controller.mode == .off)
        #expect(controller.errorMessage != nil)
    }

    @Test func timedModeEndsAtEndTime() {
        let controller = makeController()
        controller.start(.duration(.seconds(3600)))

        clock.advance(by: .seconds(3599))
        controller.tick()
        #expect(controller.isActive)
        #expect(controller.remaining == .seconds(1))

        clock.advance(by: .seconds(1))
        controller.tick()
        #expect(controller.mode == .off)
        #expect(assertions.held.isEmpty)
    }

    @Test func extendPushesBackEnd() {
        let controller = makeController()
        controller.start(.duration(.seconds(3600)))
        controller.extend()
        #expect(controller.mode == .duration(end: TestCalendar.date(hour: 11, minute: 15)))
        #expect(assertions.held.count == 1)
    }

    @Test func extendWorksForUntil() {
        let controller = makeController()
        controller.start(.until(hour: 17, minute: 30))
        controller.extend(by: .seconds(600))
        #expect(controller.mode == .until(end: TestCalendar.date(hour: 17, minute: 40)))
    }

    @Test func extendIgnoresUntimedModes() {
        let controller = makeController()
        controller.extend()
        #expect(controller.mode == .off)
        controller.start(.indefinite)
        controller.extend()
        #expect(controller.mode == .indefinite)
    }

    @Test func indefiniteStaysOn() {
        let controller = makeController()
        controller.start(.indefinite)
        clock.advance(by: .seconds(3 * 24 * 3600))
        controller.tick()
        wake.simulateWake()
        #expect(controller.mode == .indefinite)
        #expect(controller.remaining == nil)
        #expect(assertions.held.count == 1)
    }

    @Test func endsOnWakeIfEndPassedDuringSleep() {
        let controller = makeController()
        controller.start(.duration(.seconds(1800)))
        clock.advance(by: .seconds(7200))
        wake.simulateWake()
        #expect(controller.mode == .off)
        #expect(assertions.held.isEmpty)
    }

    @Test func staysOnAfterWakeIfTimeLeft() {
        let controller = makeController()
        controller.start(.duration(.seconds(3600)))
        clock.advance(by: .seconds(600))
        wake.simulateWake()
        #expect(controller.isActive)
        #expect(controller.remaining == .seconds(3000))
    }

    @Test func remainingNeverNegative() {
        let controller = makeController()
        controller.start(.duration(.seconds(60)))
        clock.advance(by: .seconds(30))
        controller.tick()
        #expect(controller.remaining == .seconds(30))
        #expect(controller.remaining.map { $0 >= .zero } == true)
    }

    @Test func togglingDisplaySwapsAssertionKind() {
        let controller = makeController()
        controller.start(.indefinite)
        controller.setKeepDisplayOn(false)
        #expect(assertions.held.count == 1)
        #expect(assertions.held.first?.kind == .preventSystemSleep)
        #expect(controller.mode == .indefinite)
    }

    @Test func togglingDisplayWhileOffTakesNoAssertion() {
        let controller = makeController()
        controller.setKeepDisplayOn(false)
        #expect(assertions.held.isEmpty)
        controller.start(.indefinite)
        #expect(assertions.held.first?.kind == .preventSystemSleep)
    }

    @Test func schedulerEndsTimedMode() async throws {
        let clock = self.clock
        let controller = AwakeController(
            assertions: assertions,
            clock: { clock.date },
            sleep: { clock.advance(by: $0) }, // "Sleeping" just moves the fake clock on.
            calendar: TestCalendar.utc,
            wakeObserver: wake,
            appWatcher: apps
        )
        controller.start(.duration(.seconds(150)))

        for _ in 0..<200 where controller.isActive {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(controller.mode == .off)
        #expect(assertions.held.isEmpty)
        #expect(clock.date == TestCalendar.date(hour: 10, minute: 0).addingTimeInterval(150))
    }
}
