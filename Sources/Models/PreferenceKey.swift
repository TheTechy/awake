import Foundation

/// `UserDefaults` keys and their defaults.
enum PreferenceKey {
    /// Bool, default true.
    static let keepDisplayOn = "keepDisplayOn"
    /// Bool, default true.
    static let showRemainingInMenuBar = "showRemainingInMenuBar"
    /// Bool, default true.
    static let notifyOnEnd = "notifyOnEnd"
    /// `DefaultMode` raw value, default `.indefinite`.
    static let defaultMode = "defaultMode"
    /// Int percent; 0 means off. Default 20.
    static let batteryThreshold = "batteryThreshold"

    static let defaultBatteryThreshold = 20

    static func bool(_ key: String, in defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: key) as? Bool ?? true
    }

    static func defaultMode(in defaults: UserDefaults = .standard) -> DefaultMode {
        defaults.string(forKey: defaultMode).flatMap(DefaultMode.init(rawValue:)) ?? .indefinite
    }

    /// The battery cut-off percentage, or `nil` when it's off.
    static func batteryThreshold(in defaults: UserDefaults = .standard) -> Int? {
        let value = defaults.object(forKey: batteryThreshold) as? Int ?? defaultBatteryThreshold
        return value > 0 ? value : nil
    }
}
