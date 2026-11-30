import Foundation

/// Text for the menu bar label and the popover.
enum LabelFormatter {
    /// Remaining time rounded up to the minute: `47m`, `1h`, `1h 12m`.
    /// Rounding up means the last minute shows `1m`, never `0m`.
    static func remainingText(_ remaining: Duration) -> String {
        let seconds = max(0, (remaining.timeInterval * 1000).rounded() / 1000)
        let minutes = Int((seconds / 60).rounded(.up))
        let hours = minutes / 60
        let leftover = minutes % 60
        switch (hours, leftover) {
        case (0, _): return "\(leftover)m"
        case (_, 0): return "\(hours)h"
        default: return "\(hours)h \(leftover)m"
        }
    }

    /// Text next to the menu bar icon, or `nil` for none.
    static func menuBarText(mode: AwakeMode, remaining: Duration?) -> String? {
        switch mode {
        case .off, .whileRunning: nil
        case .indefinite: "∞"
        case .duration, .until: remaining.map(remainingText)
        }
    }

    /// Popover header: `Off`, `On`, or `On · 47m left`.
    static func statusText(mode: AwakeMode, remaining: Duration?) -> String {
        switch mode {
        case .off: "Off"
        case .indefinite, .whileRunning: "On"
        case .duration, .until: remaining.map { "On · \(remainingText($0)) left" } ?? "On"
        }
    }

    /// Line under the big toggle: `Ends 18:42 · Display on`.
    static func detailText(
        mode: AwakeMode,
        keepDisplayOn: Bool,
        now: Date,
        calendar: Calendar = .current
    ) -> String {
        let what: String
        switch mode {
        case .off:
            return "Your Mac can sleep as usual."
        case .duration(let end), .until(let end):
            let time = end.formatted(Date.FormatStyle(date: .omitted, time: .shortened, calendar: calendar,
                                                      timeZone: calendar.timeZone))
            what = calendar.isDate(end, inSameDayAs: now) ? "Ends \(time)" : "Ends tomorrow \(time)"
        case .indefinite:
            what = "Until you turn it off"
        case .whileRunning(_, let name):
            what = "While \(name) is running"
        }
        return "\(what) · Display \(keepDisplayOn ? "on" : "off")"
    }
}
