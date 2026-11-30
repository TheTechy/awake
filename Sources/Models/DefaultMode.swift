import Foundation

/// What the big toggle and the hotkey start.
enum DefaultMode: String, CaseIterable, Identifiable, Sendable {
    case indefinite
    case thirtyMinutes
    case oneHour
    case twoHours

    var id: String { rawValue }

    var title: String {
        switch self {
        case .indefinite: "Indefinitely"
        case .thirtyMinutes: "30 minutes"
        case .oneHour: "1 hour"
        case .twoHours: "2 hours"
        }
    }

    var request: AwakeRequest {
        switch self {
        case .indefinite: .indefinite
        case .thirtyMinutes: .duration(.seconds(30 * 60))
        case .oneHour: .duration(.seconds(60 * 60))
        case .twoHours: .duration(.seconds(2 * 60 * 60))
        }
    }
}
