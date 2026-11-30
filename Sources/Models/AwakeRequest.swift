import Foundation

/// What the user asked for. Turned into an `AwakeMode` at start time.
enum AwakeRequest: Equatable, Sendable {
    case duration(Duration)
    /// A clock time: today, or tomorrow if it has already passed.
    case until(hour: Int, minute: Int)
    case indefinite
    case whileRunning(bundleID: String, name: String)

    func mode(now: Date, calendar: Calendar) -> AwakeMode {
        switch self {
        case .duration(let duration):
            return .duration(end: now.addingTimeInterval(duration.timeInterval))
        case .until(let hour, let minute):
            let time = DateComponents(hour: hour, minute: minute, second: 0)
            let end = calendar.nextDate(after: now, matching: time, matchingPolicy: .nextTime)
                ?? now.addingTimeInterval(24 * 60 * 60)
            return .until(end: end)
        case .indefinite:
            return .indefinite
        case .whileRunning(let bundleID, let name):
            return .whileRunning(bundleID: bundleID, name: name)
        }
    }
}

extension Duration {
    var timeInterval: TimeInterval {
        let parts = components
        return TimeInterval(parts.seconds) + TimeInterval(parts.attoseconds) / 1e18
    }
}
