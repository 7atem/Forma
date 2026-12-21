import Foundation

public enum PlateCalculatorError: Error, Equatable {
    case invalidInput
}

/// Exact, balanced barbell loading using the user's available plate pairs. Arithmetic helper only; no load recommendation.
public enum PlateCalculator {
    public struct Result: Equatable, Sendable {
        public let perSideKg: [Double]
        public init(perSideKg: [Double]) { self.perSideKg = perSideKg }
    }

    public static let standardOlympicPairs: [Double: Int] = [
        25.0: 4, 20.0: 4, 15.0: 2, 10.0: 2, 5.0: 2, 2.5: 2, 1.25: 2,
    ]

    public static func calculate(targetKg: Double, barKg: Double, pairs: [Double: Int]) throws -> Result? {
        func grams(_ value: Double) throws -> Int {
            guard value.isFinite, value >= 0, value <= 1000 else { throw PlateCalculatorError.invalidInput }
            let scaled = value * 1000.0
            guard abs(scaled - scaled.rounded()) < 0.0001 else { throw PlateCalculatorError.invalidInput }
            return Int(scaled.rounded())
        }
        let target = try grams(targetKg)
        let bar = try grams(barKg)
        guard target >= bar, pairs.count <= 10 else { throw PlateCalculatorError.invalidInput }

        var available: [(mass: Int, count: Int)] = []
        for (kg, count) in pairs {
            guard (0...20).contains(count) else { throw PlateCalculatorError.invalidInput }
            let mass = try grams(kg)
            guard mass >= 250, mass % 250 == 0 else { throw PlateCalculatorError.invalidInput }
            available.append((mass, count))
        }
        available.sort { $0.mass > $1.mass }

        if (target - bar) % 2 != 0 { return nil }
        let needed = (target - bar) / 2
        if needed % 250 != 0 { return nil }

        var states: [Int: [Int]] = [0: []]
        for (mass, count) in available where count > 0 {
            var next = states
            for (total, plates) in states {
                for n in 1...count {
                    let sum = total + mass * n
                    if sum > needed { break }
                    let candidate = plates + Array(repeating: mass, count: n)
                    if let existing = next[sum] {
                        if candidate.count < existing.count { next[sum] = candidate }
                    } else {
                        next[sum] = candidate
                    }
                }
            }
            states = next
        }
        return states[needed].map { Result(perSideKg: $0.map { Double($0) / 1000.0 }) }
    }
}

/// Deterministic percentage-ramp arithmetic helper from user-entered bar and working loads, matching Android `WarmupRamp`.
public enum WarmupRamp {
    public struct Step: Equatable, Sendable {
        public let percent: Int
        public let weightKg: Double
        public let reps: Int
        public init(percent: Int, weightKg: Double, reps: Int) {
            self.percent = percent
            self.weightKg = weightKg
            self.reps = reps
        }
    }

    public static func steps(workingKg: Double, barKg: Double = 20.0) -> [Step] {
        guard workingKg.isFinite, barKg.isFinite, workingKg > barKg, barKg >= 0 else { return [] }
        func round2_5(_ value: Double) -> Double {
            max((value / 2.5).rounded() * 2.5, barKg)
        }
        let raw = [
            Step(percent: 0, weightKg: barKg, reps: 10),
            Step(percent: 50, weightKg: round2_5(workingKg * 0.50), reps: 6),
            Step(percent: 70, weightKg: round2_5(workingKg * 0.70), reps: 4),
            Step(percent: 85, weightKg: round2_5(workingKg * 0.85), reps: 2),
        ]
        var seen: Set<Double> = []
        return raw.filter { step in
            guard step.weightKg < workingKg else { return false }
            return seen.insert(step.weightKg).inserted
        }
    }
}
