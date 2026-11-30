import Foundation

/// The battery safety rule.
enum BatteryCutoff {
    /// Stop only when running on battery and strictly below the threshold.
    /// Never on AC power, never without a battery, never when the threshold is off (`nil`).
    static func shouldStop(status: BatteryStatus?, threshold: Int?) -> Bool {
        guard let status, let threshold, status.onBattery else { return false }
        return status.percent < threshold
    }
}
