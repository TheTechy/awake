import Foundation

/// What a power assertion keeps awake.
enum PowerAssertionKind: Equatable, Sendable {
    /// Keeps the display on. This also prevents idle system sleep.
    case preventDisplaySleep
    /// Lets the display sleep but keeps the system awake.
    case preventSystemSleep
}

/// A held power assertion. It is released when the last reference goes away.
protocol PowerAssertionHolding: AnyObject {
    var kind: PowerAssertionKind { get }
    var name: String { get }
}

/// Creates power assertions. Faked in tests.
@MainActor
protocol PowerAssertionProviding {
    func acquire(kind: PowerAssertionKind, name: String) throws -> any PowerAssertionHolding
}
