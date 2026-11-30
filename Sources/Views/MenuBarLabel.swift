import SwiftUI

/// The bean icon, plus the time left when enabled.
struct MenuBarLabel: View {
    let controller: AwakeController
    let showRemaining: Bool

    var body: some View {
        HStack(spacing: 4) {
            Image(controller.isActive ? "BeanOn" : "BeanOff")
            if showRemaining, let text {
                Text(text)
                    .monospacedDigit()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Awake")
        .accessibilityValue(LabelFormatter.spokenStatus(mode: controller.mode, remaining: controller.remaining))
    }

    private var text: String? {
        LabelFormatter.menuBarText(mode: controller.mode, remaining: controller.remaining)
    }
}
