import Foundation

/// What Awake is currently doing.
enum AwakeMode: Equatable, Sendable {
    case off
    case duration(end: Date)
    case until(end: Date)
    case indefinite
    case whileRunning(bundleID: String, name: String)

    /// When a timed mode ends; `nil` for untimed modes and off.
    var endDate: Date? {
        switch self {
        case .duration(let end), .until(let end): end
        case .off, .indefinite, .whileRunning: nil
        }
    }

    /// Short description, used in the assertion name (`Awake: …`).
    var summary: String {
        switch self {
        case .off: "off"
        case .duration(let end): "timer until \(Self.timeString(end))"
        case .until(let end): "until \(Self.timeString(end))"
        case .indefinite: "indefinitely"
        case .whileRunning(_, let name): "while \(name) is running"
        }
    }

    private static func timeString(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }
}
