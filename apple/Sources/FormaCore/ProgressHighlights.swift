import Foundation

public struct CardioSample: Equatable, Sendable {
    public let date: String
    public let durationSeconds: Int
    public init(date: String, durationSeconds: Int) {
        self.date = date
        self.durationSeconds = durationSeconds
    }
}

/// Facts about the last 7 local days (and 30 for weight) computed only from logged records,
/// mirroring Android `ProgressHighlights`. Warm-ups never count toward new bests.
public struct ProgressHighlightsSummary: Equatable, Sendable {
    public let workouts: Int
    public let plannedSessions: Int?
    public let cardioSeconds: Int
    public let cardioEntries: Int
    public let foodDays: Int
    public let averageKcalOnLoggedDays: Double?
    public let calorieTarget: Int?
    public let latestWeightKg: Double?
    public let weightChange30Kg: Double?
    public let newRecords: [Exercise]

    public var isEmpty: Bool {
        workouts == 0 && cardioEntries == 0 && foodDays == 0 && latestWeightKg == nil
    }
}

public enum ProgressHighlightsEngine {
    public static func compute(
        workouts: [WatchWorkout],
        cardio: [CardioSample],
        meals: [WeeklyMealSample],
        measurements: [WeeklyMeasurementSample],
        plannedSessions: Int?,
        calorieTarget: Int?,
        today: String
    ) -> ProgressHighlightsSummary {
        let weekStart = TrendDates.add(-6, to: today) ?? today
        let monthStart = TrendDates.add(-29, to: today) ?? today

        let weekWorkouts = workouts.filter { $0.date >= weekStart && $0.date <= today }.count
        let weekCardio = cardio.filter { $0.date >= weekStart && $0.date <= today }
        let cardioSeconds = weekCardio.reduce(0) { $0 + $1.durationSeconds }

        let byDay = Dictionary(grouping: meals.filter { $0.date >= weekStart && $0.date <= today }, by: \.date)
            .mapValues { $0.reduce(0) { $0 + $1.calories } }
        let avgKcal: Double? = byDay.isEmpty ? nil : byDay.values.reduce(0, +) / Double(byDay.count)

        let weights = measurements
            .compactMap { m -> (String, Double)? in
                guard let kg = m.weightKg, m.date <= today else { return nil }
                return (m.date, kg)
            }
            .sorted { $0.0 < $1.0 }
        let latestKg = weights.last?.1
        let monthWeights = weights.filter { $0.0 >= monthStart }
        let change30Kg: Double? = monthWeights.count >= 2
            ? monthWeights.last!.1 - monthWeights.first!.1
            : nil

        // Best recorded working set per exercise (warm-ups excluded).
        var bestByExercise: [Exercise: (weightKg: Double, reps: Int, date: String)] = [:]
        for workout in workouts where workout.date <= today {
            for set in workout.sets where set.kind == .working {
                let candidate = (set.weightKg, set.reps, workout.date)
                if let current = bestByExercise[set.exercise] {
                    if candidate.0 > current.weightKg
                        || (candidate.0 == current.weightKg && candidate.1 > current.reps)
                        || (candidate.0 == current.weightKg && candidate.1 == current.reps && candidate.2 > current.date) {
                        bestByExercise[set.exercise] = candidate
                    }
                } else {
                    bestByExercise[set.exercise] = candidate
                }
            }
        }
        let records = Exercise.allCases.filter { ex in
            guard let best = bestByExercise[ex] else { return false }
            return best.date >= weekStart && best.date <= today
        }

        return ProgressHighlightsSummary(
            workouts: weekWorkouts,
            plannedSessions: plannedSessions,
            cardioSeconds: cardioSeconds,
            cardioEntries: weekCardio.count,
            foodDays: byDay.count,
            averageKcalOnLoggedDays: avgKcal,
            calorieTarget: calorieTarget,
            latestWeightKg: latestKg,
            weightChange30Kg: change30Kg,
            newRecords: records
        )
    }
}
