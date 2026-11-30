import Foundation

/// Why Awake turned off.
enum StopReason: Equatable, Sendable {
    case user
    case expired
    case appQuit(name: String)
    case battery(percent: Int)

    /// Body of the "Awake turned off" notification; `nil` when the user turned it off.
    var notificationBody: String? {
        switch self {
        case .user: nil
        case .expired: "Time’s up."
        case .appQuit(let name): "\(name) quit."
        case .battery(let percent): "Battery at \(percent)%."
        }
    }

    /// Whether the "Notify when Awake ends" setting can silence this one.
    /// Battery cut-offs are always announced, since they're a safety stop.
    var isOptionalNotification: Bool {
        switch self {
        case .battery: false
        case .user, .expired, .appQuit: true
        }
    }

    var logDescription: String {
        switch self {
        case .user: "user"
        case .expired: "expired"
        case .appQuit(let name): "app quit: \(name)"
        case .battery(let percent): "battery at \(percent)%"
        }
    }
}
