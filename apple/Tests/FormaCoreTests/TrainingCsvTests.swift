import XCTest
@testable import FormaCore

final class TrainingCsvTests: XCTestCase {
    func testMatchesAndroidColumnsAndNeutralisesFormulaCells() {
        let program = WatchProgram(id: "p1", name: "=HYPERLINK(\"x\")", exercises: [.squat])
        let later = WatchWorkout(id: "w2", date: "2026-11-25", program: program, completedAtMillis: 3000, sets: [
            WatchSet(id: "s2", exercise: .squat, reps: 5, weightKg: 100, kind: .working, rpe: 8.5),
        ])
        let earlier = WatchWorkout(id: "w1", date: "2026-11-24", program: program, completedAtMillis: 2000, sets: [
            WatchSet(id: "s1", exercise: .squat, reps: 10, weightKg: 40, kind: .warmUp),
        ])
        let lines = TrainingCsv.export([later, earlier]).components(separatedBy: "\r\n")
        XCTAssertEqual(lines[0], "\u{FEFF}session_id,date,session_label,source,exercise_id,reps,weight_kg,set_kind,rpe")
        XCTAssertEqual(lines[1], "\"w1\",\"2026-11-24\",\"'=HYPERLINK(\"\"x\"\")\",\"LOCAL\",\"SQUAT\",\"10\",\"40.0\",\"WARM_UP\",\"\"")
        XCTAssertEqual(lines[2], "\"w2\",\"2026-11-25\",\"'=HYPERLINK(\"\"x\"\")\",\"LOCAL\",\"SQUAT\",\"5\",\"100.0\",\"WORKING\",\"8.5\"")
        XCTAssertEqual(lines.count, 4)
        XCTAssertEqual(TrainingCsv.cell("  -1"), "\"'  -1\"")
        XCTAssertEqual(TrainingCsv.cell("Plain"), "\"Plain\"")
    }

    func testNutritionCsvMatchesAndroidColumnsAndEscapesFormulas() {
        let rows = [
            NutritionCsvRow(id: "m2", date: "2026-11-25", slot: "DINNER", name: "+SUM(A1)", calories: 520, protein: 40, carbs: 50, fat: 15),
            NutritionCsvRow(id: "m1", date: "2026-11-24", slot: "BREAKFAST", name: "Oats", calories: 350, protein: 12, carbs: 60, fat: 7),
        ]
        let lines = NutritionCsv.export(rows).components(separatedBy: "\r\n")
        XCTAssertEqual(lines[0], "\u{FEFF}meal_id,date,slot,name,calories_kcal,protein_g,carbs_g,fat_g,source")
        XCTAssertEqual(lines[1], "\"m1\",\"2026-11-24\",\"BREAKFAST\",\"Oats\",\"350.0\",\"12.0\",\"60.0\",\"7.0\",\"LOCAL\"")
        XCTAssertEqual(lines[2], "\"m2\",\"2026-11-25\",\"DINNER\",\"'+SUM(A1)\",\"520.0\",\"40.0\",\"50.0\",\"15.0\",\"LOCAL\"")
        XCTAssertEqual(lines.count, 4)
    }

    func testMeasurementsCsvMergesHydrationOnlyDatesAndMatchesAndroidColumns() {
        let measurements = [
            MeasurementCsvRow(date: "2026-11-24", weightKg: 80.5, waistCm: 84.0),
        ]
        let hydration = ["2026-11-24": 2250, "2026-11-25": 1750]
        let lines = MeasurementsCsv.export(measurements: measurements, hydrationByDate: hydration).components(separatedBy: "\r\n")
        XCTAssertEqual(lines[0], "\u{FEFF}date,weight_kg,waist_cm,neck_cm,chest_cm,arms_cm,hips_cm,thighs_cm,water_ml")
        XCTAssertEqual(lines[1], "\"2026-11-24\",\"80.5\",\"84.0\",\"\",\"\",\"\",\"\",\"\",\"2250\"")
        XCTAssertEqual(lines[2], "\"2026-11-25\",\"\",\"\",\"\",\"\",\"\",\"\",\"\",\"1750\"")
        XCTAssertEqual(lines.count, 4)
    }
}
