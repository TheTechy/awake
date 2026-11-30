import Foundation
import Observation
import os

/// Owns the current mode and the single power assertion.
@MainActor
@Observable
final class AwakeController {
    typealias Sleep = @MainActor @Sendable (Duration) async throws -> Void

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
    @ObservationIgnored private let battery: any BatteryMonitoring
    @ObservationIgnored private let notifier: any Notifier
    @ObservationIgnored private let defaults: UserDefaults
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
        appWatcher: any AppTerminationWatching = AppTerminationWatcher(),
        battery: any BatteryMonitoring = BatteryMonitor(),
        notifier: any Notifier = UserNotifier(),
        defaults: UserDefaults = .standard
    ) {
        self.assertions = assertions
        self.keepDisplayOn = keepDisplayOn
        self.clock = clock
        self.sleep = sleep
        self.calendar = calendar
        self.wakeObserver = wakeObserver
        self.appWatcher = appWatcher
        self.battery = battery
        self.notifier = notifier
        self.defaults = defaults
        self.now = clock()
        wakeObserver?.observeWake { [weak self] in self?.handleWake() }
    }

    var isActive: Bool { mode != .off }

    /// Time left in a timed mode. Never negative.
    var remaining: Duration? {
        mode.endDate.map { .seconds(max(0, $0.timeIntervalSince(now))) }
    }

    /// Starts a mode, replacing any current one.
    /// Refuses (keeping the current mode) if a "while running" app isn't running,
    /// or if the battery is already below the cut-off.
    func start(_ request: AwakeRequest) {
        now = clock()
        if case .whileRunning(let bundleID, let name) = request, !appWatcher.isRunning(bundleID: bundleID) {
            errorMessage = "\(name) isn’t running."
            logger.info("Refused: \(bundleID, privacy: .public) isn't running")
            return
        }
        let threshold = PreferenceKey.batteryThreshold(in: defaults)
        if BatteryCutoff.shouldStop(status: battery.currentStatus(), threshold: threshold), let threshold {
            errorMessage = "Battery is below \(threshold)%."
            logger.info("Refused: battery below \(threshold)%")
            return
        }
        activate(request.mode(now: now, calendar: calendar))
    }

    /// Starts the default mode from Settings (read now, so changes apply at once).
    func startDefault() {
        start(PreferenceKey.defaultMode(in: defaults).request)
    }

    /// For the big switch and the hotkey: stop if on, otherwise start the default mode.
    func toggle() {
        isActive ? stop() : startDefault()
    }

    func stop(reason: StopReason = .user) {
        guard isActive else { return }
        assertion = nil
        mode = .off
        reschedule()
        updateAppWatch()
        logger.info("Stopped (\(reason.logDescription, privacy: .public))")
        notify(reason)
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

    /// Refreshes `now`, ends a timed mode whose end has passed, and checks the battery.
    func tick() {
        now = clock()
        guard isActive else { return }
        if let end = mode.endDate, now >= end {
            stop(reason: .expired)
            return
        }
        let status = battery.currentStatus()
        if BatteryCutoff.shouldStop(status: status, threshold: PreferenceKey.batteryThreshold(in: defaults)),
           let status {
            stop(reason: .battery(percent: status.percent))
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
        guard case .whileRunning(bundleID, let name) = mode, !appWatcher.isRunning(bundleID: bundleID) else { return }
        stop(reason: .appQuit(name: name))
    }

    private func notify(_ reason: StopReason) {
        guard let body = reason.notificationBody else { return }
        if reason.isOptionalNotification, !PreferenceKey.bool(PreferenceKey.notifyOnEnd, in: defaults) { return }
        notifier.post(title: "Awake turned off", body: body)
    }

    /// One task while active: sleeps until the end, the next minute boundary or
    /// the next battery check (at most 60 s), then ticks.
    private func reschedule() {
        scheduler?.cancel()
        scheduler = nil
        guard isActive else { return }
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

    /// Time until the end or until the remaining time crosses a whole minute; 60 s for untimed modes.
    private func nextWakeDelay() -> Duration? {
        guard isActive else { return nil }
        guard let end = mode.endDate else { return .seconds(60) }
        let left = end.timeIntervalSince(clock())
        guard left > 0 else { return .zero }
        let toMinute = left.truncatingRemainder(dividingBy: 60)
        return .seconds(toMinute > 0 ? toMinute : 60)
    }
}
