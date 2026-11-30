import Foundation
import IOKit.pwr_mgt

enum PowerAssertionError: Error {
    case createFailed(IOReturn)
}

/// An IOKit power assertion, released in `deinit`.
///
/// macOS also releases it if the app quits or crashes.
final class PowerAssertion: PowerAssertionHolding {
    let kind: PowerAssertionKind
    let name: String
    private let id: IOPMAssertionID

    init(kind: PowerAssertionKind, name: String) throws {
        var id = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(
            kind.ioKitType as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            name as CFString,
            &id
        )
        guard result == kIOReturnSuccess else {
            throw PowerAssertionError.createFailed(result)
        }
        self.kind = kind
        self.name = name
        self.id = id
    }

    deinit {
        IOPMAssertionRelease(id)
    }
}

/// Creates real IOKit assertions.
struct SystemPowerAssertionProvider: PowerAssertionProviding {
    func acquire(kind: PowerAssertionKind, name: String) throws -> any PowerAssertionHolding {
        try PowerAssertion(kind: kind, name: name)
    }
}

private extension PowerAssertionKind {
    var ioKitType: String {
        switch self {
        case .preventDisplaySleep: kIOPMAssertionTypePreventUserIdleDisplaySleep
        case .preventSystemSleep: kIOPMAssertionTypePreventUserIdleSystemSleep
        }
    }
}
