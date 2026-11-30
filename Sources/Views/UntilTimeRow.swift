import SwiftUI

/// `Until… [time] Start`. A time that has already passed today means tomorrow.
struct UntilTimeRow: View {
    let controller: AwakeController
    @State private var time = Date().addingTimeInterval(60 * 60)

    var body: some View {
        HStack {
            Text("Until…")
                .foregroundStyle(.secondary)
            Spacer()
            DatePicker("End time", selection: $time, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .datePickerStyle(.stepperField)
            Button("Start") {
                let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
                controller.start(.until(hour: parts.hour ?? 0, minute: parts.minute ?? 0))
            }
            .accessibilityLabel("Start until end time")
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }
}
