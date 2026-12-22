import Foundation

public enum WeeklyNextAction: String, Equatable, Sendable {
    case logFirstSession
    case keepTrainingLog
    case addMealContext
    case addMeasurements
    case reviewWithContext
}

public struct WeeklyMealSample: Equatable, Sendable {
    public let id: String
    public let date: String
    public let calories: Double
    public init(id: String, date: String, calories: Double) {
        self.id = id
        self.date = date
        self.calories = calories
    }
}

public struct WeeklyMeasurementSample: Equatable, Sendable {
    public let date: String
    public let weightKg: Double?
    public let waistCm: Double?
    public init(date: String, weightKg: Double?, waistCm: Double? = nil) {
        self.date = date
        self.weightKg = weightKg
        self.waistCm = waistCm
    }
}

public struct WeeklyReviewSummary: Equatable, Sendable {
    public let start: String
    public let end: String
    public let completedSessions: Int
    public let targetSessions: Int?
    public let mealDays: Int
    public let meanLoggedCalories: Double?
    public let meanWeightKg: Double?
    public let weightObservations: Int
    public let previousWeightObservations: Int
    public let weightDeltaKg: Double?
    public let meanWaistCm: Double?
    public let nextAction: WeeklyNextAction
}

/// Descriptive 7-day reporting only, mirroring Android `WeeklyReviewEngine`.
/// Missing days remain unknown; no inferred compliance, causes, prescriptions, or silent writes.
public enum WeeklyReviewEngine {
    public static func review(
        workouts: [WatchWorkout],
        meals: [WeeklyMealSample],
        measurements: [WeeklyMeasurementSample],
        targetSessions: Int?,
        today: String
    ) -> WeeklyReviewSummary {
        let start = TrendDates.add(-6, to: today) ?? today
        let previousStart = TrendDates.add(-7, to: start) ?? start

        let sessions = workouts.filter { $0.date >= start && $0.date <= today }
        let weekMeals = meals.filter { $0.date >= start && $0.date <= today }
        let weekMeasures = measurements.filter { $0.date >= start && $0.date <= today }
        let previousMeasures = measurements.filter { $0.date >= previousStart && $0.date < start }

        let weights = weekMeasures.compactMap(\.weightKg)
        let previousWeights = previousMeasures.compactMap(\.weightKg)
        let mealDays = Set(weekMeals.map(\.date)).count
        let meanCalories: Double? = mealDays == 0 ? nil : weekMeals.reduce(0) { $0 + $1.calories } / Double(mealDays)
        let meanWeight: Double? = weights.isEmpty ? nil : weights.reduce(0, +) / Double(weights.count)
        let waists = weekMeasures.compactMap(\.waistCm)
        let meanWaist: Double? = waists.isEmpty ? nil : waists.reduce(0, +) / Double(waists.count)

        // Coverage gate for displaying a 7-day weight comparison; not a clinical trend model.
        let delta: Double? = (weights.count >= 3 && previousWeights.count >= 3)
            ? (weights.reduce(0, +) / Double(weights.count)) - (previousWeights.reduce(0, +) / Double(previousWeights.count))
            : nil

        let action: WeeklyNextAction
        if sessions.isEmpty {
            action = .logFirstSession
        } else if mealDays < 3 {
            action = .addMealContext
        } else if weights.count < 3 {
            action = .addMeasurements
        } else if sessions.count < (targetSessions ?? 2) {
            action = .keepTrainingLog
        } else {
            action = .reviewWithContext
        }

        return WeeklyReviewSummary(
            start: start,
            end: today,
            completedSessions: sessions.count,
            targetSessions: targetSessions,
            mealDays: mealDays,
            meanLoggedCalories: meanCalories,
            meanWeightKg: meanWeight,
            weightObservations: weights.count,
            previousWeightObservations: previousWeights.count,
            weightDeltaKg: delta,
            meanWaistCm: meanWaist,
            nextAction: action
        )
    }
}
