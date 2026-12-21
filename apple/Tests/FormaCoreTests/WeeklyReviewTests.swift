import XCTest
@testable import FormaCore

final class WeeklyReviewTests: XCTestCase {
    private let program = WatchProgram(id: "p1", name: "Full Body", exercises: [.squat])

    private func workout(id: String, date: String) -> WatchWorkout {
        WatchWorkout(id: id, date: date, program: program, completedAtMillis: 1000, sets: [
            WatchSet(id: "s-\(id)", exercise: .squat, reps: 8, weightKg: 80, kind: .working),
        ])
    }

    func testEmptyHistoryRequestsFirstSessionAndLeavesAveragesNil() {
        let summary = WeeklyReviewEngine.review(workouts: [], meals: [], measurements: [], targetSessions: 3, today: "2026-11-26")
        XCTAssertEqual(summary.start, "2026-11-20")
        XCTAssertEqual(summary.end, "2026-11-26")
        XCTAssertEqual(summary.completedSessions, 0)
        XCTAssertEqual(summary.targetSessions, 3)
        XCTAssertEqual(summary.mealDays, 0)
        XCTAssertNil(summary.meanLoggedCalories)
        XCTAssertNil(summary.meanWeightKg)
        XCTAssertNil(summary.weightDeltaKg)
        XCTAssertEqual(summary.nextAction, .logFirstSession)
    }

    func testWeightDeltaRequiresThreeObservationsInBothWeeks() {
        let workouts = [workout(id: "w1", date: "2026-11-25")]
        let meals = [
            WeeklyMealSample(id: "m1", date: "2026-11-24", calories: 2000),
            WeeklyMealSample(id: "m2", date: "2026-11-25", calories: 2200),
            WeeklyMealSample(id: "m3", date: "2026-11-26", calories: 2100),
        ]
        let sparseMeasures = [
            WeeklyMeasurementSample(date: "2026-11-24", weightKg: 80.0),
            WeeklyMeasurementSample(date: "2026-11-25", weightKg: 80.2),
            WeeklyMeasurementSample(date: "2026-11-18", weightKg: 81.0),
            WeeklyMeasurementSample(date: "2026-11-19", weightKg: 81.0),
        ]
        let sparse = WeeklyReviewEngine.review(workouts: workouts, meals: meals, measurements: sparseMeasures, targetSessions: 3, today: "2026-11-26")
        XCTAssertNil(sparse.weightDeltaKg)
        XCTAssertEqual(sparse.nextAction, .addMeasurements)

        let fullMeasures = sparseMeasures + [
            WeeklyMeasurementSample(date: "2026-11-26", weightKg: 79.8, waistCm: 84.0),
            WeeklyMeasurementSample(date: "2026-11-17", weightKg: 81.0),
        ]
        let full = WeeklyReviewEngine.review(workouts: workouts + [workout(id: "w2", date: "2026-11-26")],
                                             meals: meals, measurements: fullMeasures, targetSessions: 2, today: "2026-11-26")
        XCTAssertEqual(full.weightObservations, 3)
        XCTAssertEqual(full.previousWeightObservations, 3)
        XCTAssertEqual(full.weightDeltaKg ?? 99, -1.0, accuracy: 0.001)
        XCTAssertEqual(full.meanLoggedCalories ?? 0, 2100.0, accuracy: 0.001)
        XCTAssertEqual(full.meanWaistCm ?? 0, 84.0, accuracy: 0.001)
        XCTAssertEqual(full.nextAction, .reviewWithContext)
    }
}
