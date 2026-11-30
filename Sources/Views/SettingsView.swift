import KeyboardShortcuts
import SwiftUI

struct SettingsView: View {
    let controller: AwakeController
    let launchAtLogin: LaunchAtLogin

    @AppStorage(PreferenceKey.defaultMode) private var defaultMode = DefaultMode.indefinite
    @AppStorage(PreferenceKey.showRemainingInMenuBar) private var showRemaining = true
    @AppStorage(PreferenceKey.batteryThreshold) private var batteryThreshold = PreferenceKey.defaultBatteryThreshold
    @AppStorage(PreferenceKey.notifyOnEnd) private var notifyOnEnd = true

    var body: some View {
        Form {
            Section {
                Toggle("Launch at login", isOn: Binding(
                    get: { launchAtLogin.isEnabled },
                    set: { launchAtLogin.setEnabled($0) }
                ))
                if launchAtLogin.requiresApproval {
                    note("Approve Awake in System Settings → General → Login Items.")
                }
                if let message = launchAtLogin.errorMessage {
                    note(message, colour: .red)
                }
            }

            Section {
                KeyboardShortcuts.Recorder("Toggle Awake", name: .toggleAwake)
                Picker("Default mode", selection: $defaultMode) {
                    ForEach(DefaultMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
            } footer: {
                note("The hotkey and the Keep awake switch start the default mode.")
            }

            Section {
                Picker("Turn off when battery is below", selection: $batteryThreshold) {
                    Text("Off").tag(0)
                    ForEach([10, 20, 30], id: \.self) { percent in
                        Text("\(percent)%").tag(percent)
                    }
                }
                Toggle("Notify when Awake ends", isOn: $notifyOnEnd)
            } footer: {
                note("The battery cut-off only applies on battery power.")
            }

            Section {
                Toggle("Show time remaining in menu bar", isOn: $showRemaining)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { launchAtLogin.refresh() }
        // Check the battery straight away rather than at the next tick.
        .onChange(of: batteryThreshold) { controller.tick() }
    }

    private func note(_ text: String, colour: Color = .secondary) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(colour)
    }
}
