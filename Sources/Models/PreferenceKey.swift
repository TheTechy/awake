import Foundation

/// `UserDefaults` keys. Every one of them defaults to `true` when unset.
enum PreferenceKey {
    static let keepDisplayOn = "keepDisplayOn"
    static let showRemainingInMenuBar = "showRemainingInMenuBar"

    static func bool(_ key: String, in defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: key) as? Bool ?? true
    }
}
