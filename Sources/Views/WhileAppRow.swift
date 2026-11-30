import SwiftUI

/// `While app runs… [app ▾] Start`.
struct WhileAppRow: View {
    let controller: AwakeController
    @State private var runningApps = RunningAppsList()
    @State private var selection: String?
    /// Name of the chosen app, kept if it quits so Start can say why it refused.
    @State private var selectionName: String?

    var body: some View {
        HStack {
            Text("While app runs…")
                .foregroundStyle(.secondary)
            Spacer()
            Picker("App to wait for", selection: $selection) {
                Text("Choose an app").tag(String?.none)
                ForEach(runningApps.apps) { app in
                    Label {
                        Text(app.name)
                    } icon: {
                        if let icon = app.icon {
                            Image(nsImage: icon)
                        }
                    }
                    .tag(String?.some(app.bundleID))
                }
            }
            .labelsHidden()
            .frame(maxWidth: 150)
            .controlSize(.small)
            .onChange(of: selection) { _, newValue in
                selectionName = runningApps.apps.first { $0.bundleID == newValue }?.name
            }

            Button("Start") {
                guard let selection else { return }
                controller.start(.whileRunning(bundleID: selection, name: selectionName ?? selection))
            }
            .accessibilityLabel("Start while app runs")
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(selection == nil)
        }
    }
}
