import SwiftUI
import FormaCore

/// Top of Progress on iPhone: what the last 7 days of this iPhone's logs show. Days without a record are unknown,
/// so food uses logged days only, and nothing here judges adherence or recommends changes.
@MainActor struct PhoneProgressHighlightsCard: View {
    @ObservedObject var store: LocalStore
    let useLb: Bool
    @Environment(\.locale) private var locale
    private var arabic: Bool { locale.language.languageCode?.identifier == "ar" }

    private var facts: ProgressHighlightsSummary {
        let state = store.state
        return ProgressHighlightsEngine.compute(
            workouts: state.workouts,
            cardio: state.cardio.map { CardioSample(date: $0.date, durationSeconds: $0.durationSeconds) },
            meals: state.meals.map { WeeklyMealSample(id: $0.id, date: $0.date, calories: $0.calories) },
            measurements: state.weights.map { WeeklyMeasurementSample(date: $0.date, weightKg: $0.weightKg, waistCm: $0.waistCm) },
            plannedSessions: state.weeklySessionTarget,
            calorieTarget: state.calorieTarget,
            today: LocalStore.todayString()
        )
    }

    var body: some View {
        let f = facts
        FormaCard {
            HStack {
                Text("highlights_title").font(.title3.weight(.bold)).foregroundStyle(FormaTheme.textPrimary)
                SectionInfoButton(topic: .progressHighlights)
                Spacer()
            }
            if f.isEmpty {
                Text("highlights_empty").font(.subheadline).foregroundStyle(FormaTheme.textMuted)
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    let workoutValue = f.plannedSessions.map { "\(f.workouts) / \($0)" } ?? f.workouts.formatted()
                    let workoutLabel = f.plannedSessions == nil
                        ? String(localized: "highlights_workouts_plain")
                        : String(localized: "highlights_workouts_planned")
                    tile("dumbbell.fill", workoutValue, workoutLabel)
                    tile("figure.run", f.cardioEntries == 0 ? "—" : PhoneCardioFormat.duration(f.cardioSeconds), String(localized: "highlights_cardio"))
                    let foodValue: String = {
                        guard let avg = f.averageKcalOnLoggedDays else { return "—" }
                        let rounded = Int(avg.rounded()).formatted()
                        if let target = f.calorieTarget { return "\(rounded) / \(target.formatted())" }
                        return rounded
                    }()
                    tile("fork.knife",
                         foodValue,
                         f.averageKcalOnLoggedDays == nil ? String(localized: "highlights_food_none")
                             : String(format: String(localized: "highlights_food"), f.foodDays.formatted()))
                    tile("scalemass.fill",
                         f.weightChange30Kg.map { (($0 > 0) ? "+" : "") + FormaTheme.formatWeight($0, useLb: useLb) }
                             ?? f.latestWeightKg.map { FormaTheme.formatWeight($0, useLb: useLb) } ?? "—",
                         f.weightChange30Kg == nil ? String(localized: "highlights_weight_latest") : String(localized: "highlights_weight_change"))
                }
                if !f.newRecords.isEmpty {
                    let names = f.newRecords.prefix(3).map { $0.label(arabic: arabic) }.joined(separator: " · ")
                    HStack(spacing: 8) {
                        Image(systemName: "trophy.fill")
                            .foregroundStyle(FormaTheme.secondary)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("highlights_new_bests")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(FormaTheme.textPrimary)
                            Text(names)
                                .font(.caption)
                                .foregroundStyle(FormaTheme.textMuted)
                        }
                        Spacer()
                    }
                    .padding(10)
                    .background(FormaTheme.surfaceHigh.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    private func tile(_ icon: String, _ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon).foregroundStyle(FormaTheme.primary).accessibilityHidden(true)
            Text(value)
                .font(.title3.weight(.heavy))
                .foregroundStyle(FormaTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .environment(\.layoutDirection, .leftToRight)
            Text(label).font(.caption).foregroundStyle(FormaTheme.textMuted).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(FormaTheme.surfaceHigh.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(label): \(value)"))
    }
}
