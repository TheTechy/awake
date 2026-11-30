import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// No default; the user sets it in Settings.
    static let toggleAwake = Self("toggleAwake")
}

/// Connects the global hotkey to the controller.
@MainActor
enum Hotkey {
    static func register(toggling controller: AwakeController) {
        KeyboardShortcuts.onKeyUp(for: .toggleAwake) { [weak controller] in
            controller?.toggle()
        }
    }
}
