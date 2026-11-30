import SwiftUI

struct SettingsView: View {
    let launchAtLogin: LaunchAtLogin

    var body: some View {
        Form {
            Toggle("Launch at login", isOn: Binding(
                get: { launchAtLogin.isEnabled },
                set: { launchAtLogin.setEnabled($0) }
            ))

            if launchAtLogin.requiresApproval {
                Text("Approve Awake in System Settings → General → Login Items.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            if let message = launchAtLogin.errorMessage {
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.red)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .onAppear { launchAtLogin.refresh() }
    }
}
