import Foundation
import XCTest
@testable import WitzLyte

final class PowerPolicyTests: XCTestCase {
    func testBatteryPreferenceDisablesImmediatelyOnBattery() {
        XCTAssertTrue(
            PowerPolicy.shouldDisable(
                onBattery: true,
                batteryPercent: 80,
                disableOnBattery: true,
                batteryThreshold: 20,
                thermalState: .nominal,
                disableOnThermalWarning: true
            )
        )
    }

    func testLowBatteryThresholdAlwaysAppliesOnBattery() {
        XCTAssertTrue(
            PowerPolicy.shouldDisable(
                onBattery: true,
                batteryPercent: 19,
                disableOnBattery: false,
                batteryThreshold: 20,
                thermalState: .nominal,
                disableOnThermalWarning: false
            )
        )
    }

    func testThermalWarningRespectsPreference() {
        XCTAssertTrue(
            PowerPolicy.shouldDisable(
                onBattery: false,
                batteryPercent: 100,
                disableOnBattery: false,
                batteryThreshold: 20,
                thermalState: .serious,
                disableOnThermalWarning: true
            )
        )
        XCTAssertFalse(
            PowerPolicy.shouldDisable(
                onBattery: false,
                batteryPercent: 100,
                disableOnBattery: false,
                batteryThreshold: 20,
                thermalState: .serious,
                disableOnThermalWarning: false
            )
        )
    }

    func testNormalACPowerDoesNotDisable() {
        XCTAssertFalse(
            PowerPolicy.shouldDisable(
                onBattery: false,
                batteryPercent: 5,
                disableOnBattery: true,
                batteryThreshold: 20,
                thermalState: .nominal,
                disableOnThermalWarning: true
            )
        )
    }
}
