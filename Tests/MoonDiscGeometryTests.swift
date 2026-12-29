import XCTest
import JieqiCore

final class MoonDiscGeometryTests: XCTestCase {
    func testIlluminatedFractionRisesThroughTheWaxingHalf() {
        var previous = MoonDiscGeometry.illuminatedFraction(lunarDay: 1)
        XCTAssertEqual(previous, 0, accuracy: 0.001)
        for day in 2...15 {
            let fraction = MoonDiscGeometry.illuminatedFraction(lunarDay: day)
            XCTAssertGreaterThan(fraction, previous, "day \(day)")
            previous = fraction
        }
        XCTAssertEqual(MoonDiscGeometry.illuminatedFraction(lunarDay: 15), 1, accuracy: 0.02)
    }

    func testIlluminatedFractionFallsThroughTheWaningHalf() {
        XCTAssertEqual(MoonDiscGeometry.illuminatedFraction(lunarDay: 16), 1, accuracy: 0.02)
        var previous = MoonDiscGeometry.illuminatedFraction(lunarDay: 16)
        for day in 17...30 {
            let fraction = MoonDiscGeometry.illuminatedFraction(lunarDay: day)
            XCTAssertLessThan(fraction, previous, "day \(day)")
            previous = fraction
        }
    }

    func testQuarterDaysAreNearHalfLit() {
        XCTAssertEqual(MoonDiscGeometry.illuminatedFraction(lunarDay: 8), 0.5, accuracy: 0.08)
        XCTAssertEqual(MoonDiscGeometry.illuminatedFraction(lunarDay: 22), 0.5, accuracy: 0.15)
        XCTAssertEqual(MoonDiscGeometry.illuminatedFraction(lunarDay: 23), 0.5, accuracy: 0.08)
    }

    func testTerminatorOffsetMatchesCosineOnBothHalves() {
        for day in 1...30 {
            let phase = MoonDiscGeometry.phase(lunarDay: day)
            let expected = cos(phase * 2 * Double.pi)
            XCTAssertEqual(MoonDiscGeometry.terminatorOffset(lunarDay: day), expected, accuracy: 1e-12)
        }
        // 渐亏若再取负，十七会接近全暗、廿九会接近全亮。
        XCTAssertLessThan(MoonDiscGeometry.terminatorOffset(lunarDay: 17), 0)
        XCTAssertGreaterThan(MoonDiscGeometry.illuminatedFraction(lunarDay: 17), 0.95)
        XCTAssertGreaterThan(MoonDiscGeometry.terminatorOffset(lunarDay: 29), 0)
        XCTAssertLessThan(MoonDiscGeometry.illuminatedFraction(lunarDay: 29), 0.05)
    }

    func testLitSideIsRightWhileWaxingAndLeftWhileWaning() {
        for day in 2...14 {
            XCTAssertTrue(MoonDiscGeometry.isWaxing(lunarDay: day), "day \(day)")
            XCTAssertEqual(MoonDiscGeometry.litSide(lunarDay: day), .right, "day \(day)")
        }
        for day in 17...29 {
            XCTAssertFalse(MoonDiscGeometry.isWaxing(lunarDay: day), "day \(day)")
            XCTAssertEqual(MoonDiscGeometry.litSide(lunarDay: day), .left, "day \(day)")
        }
    }
}
