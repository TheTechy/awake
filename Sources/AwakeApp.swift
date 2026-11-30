import SwiftUI

@main
struct AwakeApp: App {
    @State private var controller: AwakeController
    @State private var launchAtLogin = LaunchAtLogin()
    @AppStorage(PreferenceKey.showRemainingInMenuBar) private var showRemaining = true

    init() {
        let controller = AwakeController(keepDisplayOn: PreferenceKey.bool(PreferenceKey.keepDisplayOn))
        _controller = State(initialValue: controller)
        Hotkey.register(toggling: controller)
    }

    var body: some Scene {
        MenuBarExtra {
            PopoverView(controller: controller)
        } label: {
            MenuBarLabel(controller: controller, showRemaining: showRemaining)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(controller: controller, launchAtLogin: launchAtLogin)
        }
    }
}
