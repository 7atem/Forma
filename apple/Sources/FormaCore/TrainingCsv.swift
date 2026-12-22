import Foundation

/// Readable completed-set CSV in canonical kg, matching the Android column order. Cells that a spreadsheet could
/// treat as formulas are neutralised. The file is not encrypted; the caller must disclose that before sharing.
public enum TrainingCsv {
    public static let header = "session_id,date,session_label,source,exercise_id,reps,weight_kg,set_kind,rpe"

    public static func export(_ workouts: [WatchWorkout]) -> String {
        var out = "\u{FEFF}" + header + "\r\n"
        for workout in workouts.sorted(by: { ($0.date, $0.completedAtMillis) < ($1.date, $1.completedAtMillis) }) {
            for set in workout.sets {
                let cells = [
                    workout.id, workout.date, workout.programName, "LOCAL", set.exercise.rawValue,
                    String(set.reps), String(set.weightKg), set.kind.rawValue, set.rpe.map { String($0) } ?? "",
                ]
                out += cells.map(cell).joined(separator: ",") + "\r\n"
            }
        }
        return out
    }

    static func cell(_ value: String) -> String {
        let risky: Set<Character> = ["=", "+", "-", "@"]
        let first = value.drop(while: { $0 == " " }).first
        let starts = value.first
        let safe = (first.map(risky.contains) ?? false) || starts == "\t" || starts == "\r" || starts == "\n" ? "'" + value : value
        return "\"" + safe.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}

public struct NutritionCsvRow: Equatable, Sendable {
    public let id: String
    public let date: String
    public let slot: String
    public let name: String
    public let calories: Double
    public let protein: Double
    public let carbs: Double
    public let fat: Double
    public let source: String

    public init(id: String, date: String, slot: String, name: String, calories: Double, protein: Double, carbs: Double, fat: Double, source: String = "LOCAL") {
        self.id = id
        self.date = date
        self.slot = slot
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.source = source
    }
}

/// Readable nutrition diary CSV matching the Android column order; formula cells are neutralised.
public enum NutritionCsv {
    public static let header = "meal_id,date,slot,name,calories_kcal,protein_g,carbs_g,fat_g,source"

    public static func export(_ rows: [NutritionCsvRow]) -> String {
        var out = "\u{FEFF}" + header + "\r\n"
        for row in rows.sorted(by: { ($0.date, $0.id) < ($1.date, $1.id) }) {
            let cells = [
                row.id, row.date, row.slot, row.name,
                String(row.calories), String(row.protein), String(row.carbs), String(row.fat), row.source,
            ]
            out += cells.map(TrainingCsv.cell).joined(separator: ",") + "\r\n"
        }
        return out
    }
}

public struct MeasurementCsvRow: Equatable, Sendable {
    public let date: String
    public let weightKg: Double?
    public let waistCm: Double?
    public let neckCm: Double?
    public let chestCm: Double?
    public let armsCm: Double?
    public let hipsCm: Double?
    public let thighsCm: Double?

    public init(date: String, weightKg: Double? = nil, waistCm: Double? = nil, neckCm: Double? = nil, chestCm: Double? = nil, armsCm: Double? = nil, hipsCm: Double? = nil, thighsCm: Double? = nil) {
        self.date = date
        self.weightKg = weightKg
        self.waistCm = waistCm
        self.neckCm = neckCm
        self.chestCm = chestCm
        self.armsCm = armsCm
        self.hipsCm = hipsCm
        self.thighsCm = thighsCm
    }
}

/// Readable body measurements and daily hydration CSV in canonical kg, cm, and ml, matching Android.
public enum MeasurementsCsv {
    public static let header = "date,weight_kg,waist_cm,neck_cm,chest_cm,arms_cm,hips_cm,thighs_cm,water_ml"

    public static func export(measurements: [MeasurementCsvRow], hydrationByDate: [String: Int]) -> String {
        let byDate = Dictionary(uniqueKeysWithValues: measurements.map { ($0.date, $0) })
        let allDates = Set(byDate.keys).union(hydrationByDate.keys).sorted()
        var out = "\u{FEFF}" + header + "\r\n"
        for date in allDates {
            let m = byDate[date]
            let w = hydrationByDate[date]
            // Built one typed step at a time: a single literal is too slow for the Swift type checker.
            var cells: [String] = [date]
            let measured: [Double?] = [m?.weightKg, m?.waistCm, m?.neckCm, m?.chestCm, m?.armsCm, m?.hipsCm, m?.thighsCm]
            for value in measured {
                if let value { cells.append(String(value)) } else { cells.append("") }
            }
            if let w { cells.append(String(w)) } else { cells.append("") }
            out += cells.map(TrainingCsv.cell).joined(separator: ",") + "\r\n"
        }
        return out
    }
}
