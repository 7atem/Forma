import XCTest
@testable import FormaCore

final class ProgressHighlightsTests: XCTestCase {
    private let program = WatchProgram(id: "p1", name: "A", exercises: [.squat, .barbell_bench_press])

    func testEmptyLogsProduceEmptySummary() {
        let h = ProgressHighlightsEngine.compute(
            workouts: [], cardio: [], meals: [], measurements: [],
            plannedSessions: 3, calorieTarget: 2200, today: "2026-11-26"
        )
        XCTAssertTrue(h.isEmpty)
        XCTAssertEqual(h.plannedSessions, 3)
        XCTAssertEqual(h.calorieTarget, 2200)
        XCTAssertTrue(h.newRecords.isEmpty)
    }

    func testWarmUpsExcludedFromNewRecordsAndOlderBestsDoNotTriggerThisWeek() {
        let oldPr = WatchWorkout(id: "w-old", date: "2026-11-01", program: program, completedAtMillis: 1000, sets: [
            WatchSet(id: "s1", exercise: .squat, reps: 5, weightKg: 120, kind: .working),
        ])
        let thisWeek = WatchWorkout(id: "w-now", date: "2026-11-25", program: program, completedAtMillis: 2000, sets: [
            WatchSet(id: "s2", exercise: .squat, reps: 5, weightKg: 140, kind: .warmUp),
            WatchSet(id: "s3", exercise: .squat, reps: 5, weightKg: 100, kind: .working),
            WatchSet(id: "s4", exercise: .push_up, reps: 15, weightKg: 0, kind: .working),
        ])
        let cardio = [CardioSample(date: "2026-11-24", durationSeconds: 1800)]
        let meals = [
            WeeklyMealSample(id: "m1", date: "2026-11-25", calories: 2000),
            WeeklyMealSample(id: "m2", date: "2026-11-26", calories: 2400),
        ]
        let weights = [
            WeeklyMeasurementSample(date: "2026-11-01", weightKg: 82.0),
            WeeklyMeasurementSample(date: "2026-11-26", weightKg: 80.5),
        ]
        let h = ProgressHighlightsEngine.compute(
            workouts: [oldPr, thisWeek], cardio: cardio, meals: meals, measurements: weights,
            plannedSessions: 4, calorieTarget: 2100, today: "2026-11-26"
        )
        XCTAssertFalse(h.isEmpty)
        XCTAssertEqual(h.workouts, 1)
        XCTAssertEqual(h.cardioEntries, 1)
        XCTAssertEqual(h.cardioSeconds, 1800)
        XCTAssertEqual(h.foodDays, 2)
        XCTAssertEqual(h.averageKcalOnLoggedDays ?? 0, 2200, accuracy: 0.01)
        XCTAssertEqual(h.weightChange30Kg ?? 0, -1.5, accuracy: 0.01)
        XCTAssertEqual(h.newRecords, [.push_up])
    }
}
