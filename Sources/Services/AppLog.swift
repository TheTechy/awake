import Foundation
import os

/// Creates `os.Logger`s with the bundle ID as subsystem and the type name as category.
enum AppLog {
    static let subsystem = Bundle.main.bundleIdentifier ?? "Awake"

    static func logger<T>(for type: T.Type) -> Logger {
        Logger(subsystem: subsystem, category: category(for: type))
    }

    static func category<T>(for type: T.Type) -> String {
        String(describing: type)
    }
}
