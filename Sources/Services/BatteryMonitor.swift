import Foundation
import IOKit.ps

struct BatteryStatus: Equatable, Sendable {
    let percent: Int
    let onBattery: Bool
}

/// Reads the battery. Faked in tests.
@MainActor
protocol BatteryMonitoring {
    /// `nil` on Macs without a battery.
    func currentStatus() -> BatteryStatus?
}

/// Reads the internal battery from IOKit power source info.
struct BatteryMonitor: BatteryMonitoring {
    func currentStatus() -> BatteryStatus? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return nil }

        for source in sources {
            guard let description = IOPSGetPowerSourceDescription(info, source)?
                    .takeUnretainedValue() as? [String: Any],
                  description[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let current = description[kIOPSCurrentCapacityKey] as? Int,
                  let max = description[kIOPSMaxCapacityKey] as? Int, max > 0
            else { continue }

            let state = description[kIOPSPowerSourceStateKey] as? String
            let percent = Int((Double(current) * 100 / Double(max)).rounded())
            return BatteryStatus(percent: percent, onBattery: state == kIOPSBatteryPowerValue)
        }
        return nil
    }
}
