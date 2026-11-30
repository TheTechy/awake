import AppKit
import SwiftUI

struct PopoverView: View {
    let controller: AwakeController
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()
            mainToggle
            Divider()
            VStack(alignment: .leading, spacing: 10) {
                QuickDurationsRow(controller: controller)
                UntilTimeRow(controller: controller)
                WhileAppRow(controller: controller)
            }
            Divider()
            Toggle("Keep display on", isOn: Binding(
                get: { controller.keepDisplayOn },
                set: { on in
                    controller.setKeepDisplayOn(on)
                    UserDefaults.standard.set(on, forKey: PreferenceKey.keepDisplayOn)
                }
            ))
            Divider()
            footer
        }
        .padding(14)
        .frame(width: 340)
    }

    private var header: some View {
        HStack {
            Text("Awake")
                .font(.headline)
            Spacer()
            Circle()
                .fill(controller.isActive ? Color.green : Color.secondary.opacity(0.5))
                .frame(width: 7, height: 7)
                .accessibilityHidden(true)
            Text(LabelFormatter.statusText(mode: controller.mode, remaining: controller.remaining))
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
                .accessibilityLabel(LabelFormatter.spokenStatus(mode: controller.mode, remaining: controller.remaining))
        }
    }

    private var mainToggle: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: Binding(
                get: { controller.isActive },
                set: { $0 ? controller.startDefault() : controller.stop() }
            )) {
                Text("Keep awake")
                    .font(.title3.weight(.medium))
            }
            .toggleStyle(.switch)

            HStack {
                Text(LabelFormatter.detailText(
                    mode: controller.mode,
                    keepDisplayOn: controller.keepDisplayOn,
                    now: controller.now
                ))
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
                Spacer()
                if controller.mode.endDate != nil {
                    Button("+15m") { controller.extend() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .accessibilityLabel("Add 15 minutes")
                }
            }

            if let message = controller.errorMessage {
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.red)
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 10))
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Closing the lid on battery will still sleep your Mac.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            HStack {
                Button("Settings…") {
                    openSettings()
                    NSApp.activate()
                }
                Spacer()
                Button("Quit Awake") {
                    NSApp.terminate(nil)
                }
            }
        }
    }
}
