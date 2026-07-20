import XCTest
@testable import WitzLyte

final class IntensityPolicyTests: XCTestCase {
    func testBoostIsClampedToReportedDisplayHeadroom() {
        XCTAssertEqual(IntensityPolicy.normalized(3.2, minimum: 0.2, maximum: 1.0), 1.0)
    }

    func testDimLevelIsClampedToMinimum() {
        XCTAssertEqual(IntensityPolicy.normalized(0.05, minimum: 0.2, maximum: 3.2), 0.2)
    }

    func testValuesNearIdentitySnapToNormal() {
        XCTAssertEqual(IntensityPolicy.normalized(1.07, minimum: 0.2, maximum: 3.2), 1.0)
    }

    func testNonFiniteIntensityFallsBackToIdentity() {
        XCTAssertEqual(IntensityPolicy.normalized(.nan, minimum: 0.2, maximum: 3.2), 1.0)
        XCTAssertEqual(IntensityPolicy.normalized(.infinity, minimum: 0.2, maximum: 3.2), 1.0)
    }

    func testMaximumHeadroomUsesReportedValuesWithoutFabricatingBoost() {
        XCTAssertEqual(IntensityPolicy.maximumHeadroom(from: [1.0, 1.0]), 1.0)
        XCTAssertEqual(IntensityPolicy.maximumHeadroom(from: [1.0, 3.2]), 3.2)
        XCTAssertEqual(IntensityPolicy.maximumHeadroom(from: [.nan, -1.0]), 1.0)
    }

    func testEachDisplayClampsTheSharedIntensityToItsOwnHeadroom() {
        XCTAssertEqual(
            IntensityPolicy.normalized(3.2, minimum: 0.2, reportedHeadroomValues: [1.0, 1.0]),
            1.0
        )
        XCTAssertEqual(
            IntensityPolicy.normalized(3.2, minimum: 0.2, reportedHeadroomValues: [1.0, 3.2]),
            3.2
        )
    }
}
