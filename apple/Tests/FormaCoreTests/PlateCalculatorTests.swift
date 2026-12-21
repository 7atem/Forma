import XCTest
@testable import FormaCore

final class PlateCalculatorTests: XCTestCase {
    func testCalculatesMinimumBalancedOlympicPlates() throws {
        let result = try PlateCalculator.calculate(
            targetKg: 100.0,
            barKg: 20.0,
            pairs: PlateCalculator.standardOlympicPairs
        )
        XCTAssertEqual(result?.perSideKg, [20.0, 20.0])

        let fractional = try PlateCalculator.calculate(
            targetKg: 62.5,
            barKg: 20.0,
            pairs: PlateCalculator.standardOlympicPairs
        )
        XCTAssertEqual(fractional?.perSideKg, [20.0, 1.25])

        let barOnly = try PlateCalculator.calculate(targetKg: 20.0, barKg: 20.0, pairs: PlateCalculator.standardOlympicPairs)
        XCTAssertEqual(barOnly?.perSideKg, [])
    }

    func testReturnsNilWhenTargetCannotBeBuiltAndThrowsOnInvalidInput() throws {
        let impossible = try PlateCalculator.calculate(targetKg: 21.0, barKg: 20.0, pairs: [20.0: 2])
        XCTAssertNil(impossible)
        XCTAssertThrowsError(try PlateCalculator.calculate(targetKg: 15.0, barKg: 20.0, pairs: [20.0: 2]))
    }

    func testWarmupRampMatchesAndroidRoundingAndDeduplication() {
        let steps = WarmupRamp.steps(workingKg: 100.0, barKg: 20.0)
        XCTAssertEqual(steps, [
            WarmupRamp.Step(percent: 0, weightKg: 20.0, reps: 10),
            WarmupRamp.Step(percent: 50, weightKg: 50.0, reps: 6),
            WarmupRamp.Step(percent: 70, weightKg: 70.0, reps: 4),
            WarmupRamp.Step(percent: 85, weightKg: 85.0, reps: 2),
        ])
        XCTAssertTrue(WarmupRamp.steps(workingKg: 20.0, barKg: 20.0).isEmpty)
        let light = WarmupRamp.steps(workingKg: 30.0, barKg: 20.0)
        XCTAssertEqual(light.map(\.weightKg), [20.0, 25.0])
    }
}
