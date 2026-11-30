import SwiftUI

@main
struct AwakeApp: App {
    @State private var controller = AwakeController(
        keepDisplayOn: PreferenceKey.bool(PreferenceKey.keepDisplayOn)
    )
    @State private var launchAtLogin = LaunchAtLogin()
    @AppStorage(PreferenceKey.showRemainingInMenuBar) private var showRemaining = true

    var body: some Scene {
        MenuBarExtra {
            PopoverView(controller: controller)
        } label: {
            MenuBarLabel(controller: controller, showRemaining: showRemaining)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(launchAtLogin: launchAtLogin)
        }
    }
}
