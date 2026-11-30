import SwiftUI

/// `Quick: 15m 30m 1h 2h 4h ∞`. Each button replaces the current mode.
struct QuickDurationsRow: View {
    let controller: AwakeController

    private static let options: [(title: String, accessibility: String, request: AwakeRequest)] = [
        ("15m", "15 minutes", .duration(.seconds(15 * 60))),
        ("30m", "30 minutes", .duration(.seconds(30 * 60))),
        ("1h", "1 hour", .duration(.seconds(60 * 60))),
        ("2h", "2 hours", .duration(.seconds(2 * 60 * 60))),
        ("4h", "4 hours", .duration(.seconds(4 * 60 * 60))),
        ("∞", "Indefinitely", .indefinite),
    ]

    var body: some View {
        HStack(spacing: 6) {
            Text("Quick")
                .foregroundStyle(.secondary)
            Spacer(minLength: 4)
            ForEach(Self.options, id: \.title) { option in
                Button(option.title) { controller.start(option.request) }
                    .accessibilityLabel(option.accessibility)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }
}
