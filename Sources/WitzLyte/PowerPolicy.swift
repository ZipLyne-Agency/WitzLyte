import Foundation

enum PowerPolicy {
    static func shouldDisable(
        onBattery: Bool,
        batteryPercent: Int,
        disableOnBattery: Bool,
        batteryThreshold: Int,
        thermalState: ProcessInfo.ThermalState,
        disableOnThermalWarning: Bool
    ) -> Bool {
        if disableOnThermalWarning && (thermalState == .serious || thermalState == .critical) {
            return true
        }
        guard onBattery else { return false }
        return disableOnBattery || batteryPercent < batteryThreshold
    }
}
