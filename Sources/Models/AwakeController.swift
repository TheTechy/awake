import Foundation
import Observation
import os

/// Owns the current mode and the single power assertion.
@MainActor
@Observable
final class AwakeController {
    typealias Sleep = @MainActor @Sendable (Duration) async throws -> Void

    enum StopReason: String, Sendable {
        case user, expired, appQuit, battery
    }

    private(set) var mode: AwakeMode = .off
    private(set) var keepDisplayOn: Bool
    /// The time of the last tick; views read `remaining` relative to it.
    private(set) var now: Date
    private(set) var errorMessage: String?

    @ObservationIgnored private let assertions: any PowerAssertionProviding
    @ObservationIgnored private let clock: @MainActor () -> Date
    @ObservationIgnored private let sleep: Sleep
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let wakeObserver: (any WakeObserving)?
    @ObservationIgnored private let appWatcher: any AppTerminationWatching
    @ObservationIgnored private var assertion: (any PowerAssertionHolding)?
    @ObservationIgnored private var scheduler: Task<Void, Never>?
    @ObservationIgnored private let logger = AppLog.logger(for: AwakeController.self)

    init(
        assertions: any PowerAssertionProviding = SystemPowerAssertionProvider(),
        keepDisplayOn: Bool = true,
        clock: @escaping @MainActor () -> Date = { Date() },
        sleep: @escaping Sleep = { try await Task.sleep(for: $0) },
        calendar: Calendar = .current,
        wakeObserver: (any WakeObserving)? = SystemWakeObserver(),
        appWatcher: any AppTerminationWatching = AppTerminationWatcher()
    ) {
        self.assertions = assertions
        self.keepDisplayOn = keepDisplayOn
        self.clock = clock
        self.sleep = sleep
        self.calendar = calendar
        self.wakeObserver = wakeObserver
        self.appWatcher = appWatcher
        self.now = clock()
        wakeObserver?.observeWake { [weak self] in self?.handleWake() }
    }

    var isActive: Bool { mode != .off }

    /// Time left in a timed mode. Never negative.
    var remaining: Duration? {
        mode.endDate.map { .seconds(max(0, $0.timeIntervalSince(now))) }
    }

    /// Starts a mode, replacing any current one.
    /// Refuses (keeping the current mode) if a "while running" app isn't running.
    func start(_ request: AwakeRequest) {
        now = clock()
        if case .whileRunning(let bundleID, let name) = request, !appWatcher.isRunning(bundleID: bundleID) {
            errorMessage = "\(name) isn’t running."
            logger.info("Refused: \(bundleID, privacy: .public) isn't running")
            return
        }
        activate(request.mode(now: now, calendar: calendar))
    }

    func stop(reason: StopReason = .user) {
        guard isActive else { return }
        assertion = nil
        mode = .off
        reschedule()
        updateAppWatch()
        logger.info("Stopped (\(reason.rawValue, privacy: .public))")
    }

    /// Pushes back the end of a timed mode. Does nothing for other modes.
    func extend(by duration: Duration = .seconds(15 * 60)) {
        let seconds = duration.timeInterval
        switch mode {
        case .duration(let end): activate(.duration(end: end.addingTimeInterval(seconds)))
        case .until(let end): activate(.until(end: end.addingTimeInterval(seconds)))
        case .off, .indefinite, .whileRunning: return
        }
    }

    /// Changes what's kept awake, swapping the assertion straight away if active.
    func setKeepDisplayOn(_ on: Bool) {
        guard on != keepDisplayOn else { return }
        keepDisplayOn = on
        if isActive { activate(mode) }
    }

    /// Refreshes `now` and ends a timed mode whose end has passed.
    func tick() {
        now = clock()
        if let end = mode.endDate, now >= end {
            stop(reason: .expired)
        }
    }

    /// After sleep: stop if the end passed while asleep, otherwise re-arm the timer.
    func handleWake() {
        tick()
        if isActive { reschedule() }
    }

    // MARK: - Private

    private var assertionKind: PowerAssertionKind {
        keepDisplayOn ? .preventDisplaySleep : .preventSystemSleep
    }

    private func activate(_ newMode: AwakeMode) {
        assertion = nil // Only one assertion at a time: release the old one first.
        do {
            assertion = try assertions.acquire(kind: assertionKind, name: "Awake: \(newMode.summary)")
            mode = newMode
            errorMessage = nil
            logger.info("Started \(newMode.summary, privacy: .public)")
        } catch {
            mode = .off
            errorMessage = "Couldn’t keep your Mac awake."
            logger.error("Couldn't create assertion: \(error.localizedDescription, privacy: .public)")
        }
        now = clock()
        reschedule()
        updateAppWatch()
    }

    /// Watches the app for `.whileRunning`; stops watching otherwise.
    private func updateAppWatch() {
        guard case .whileRunning(let bundleID, _) = mode else {
            appWatcher.stopWatching()
            return
        }
        appWatcher.watch(bundleID: bundleID) { [weak self] in
            self?.appTerminated(bundleID: bundleID)
        }
        // In case it quit between the check in `start` and now.
        appTerminated(bundleID: bundleID)
    }

    /// Stops when the last copy of the watched app has quit.
    private func appTerminated(bundleID: String) {
        guard case .whileRunning(bundleID, _) = mode, !appWatcher.isRunning(bundleID: bundleID) else { return }
        stop(reason: .appQuit)
    }

    /// One task per mode: sleeps until the end or the next minute boundary, then ticks.
    private func reschedule() {
        scheduler?.cancel()
        scheduler = nil
        guard mode.endDate != nil else { return }
        let sleep = self.sleep
        scheduler = Task { [weak self] in
            while !Task.isCancelled {
                guard let delay = self?.nextWakeDelay() else { return }
                do { try await sleep(delay) } catch { return }
                guard !Task.isCancelled, let self else { return }
                self.tick()
            }
        }
    }

    /// Time until the end, or until the remaining time crosses a whole minute.
    private func nextWakeDelay() -> Duration? {
        guard let end = mode.endDate else { return nil }
        let left = end.timeIntervalSince(clock())
        guard left > 0 else { return .zero }
        let toMinute = left.truncatingRemainder(dividingBy: 60)
        return .seconds(toMinute > 0 ? toMinute : 60)
    }
}
