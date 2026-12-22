import SwiftUI
import FormaCore

/// Deterministic 7-day weekly review and explicit check-in / confirm-cancel schedule proposal.
/// Missing days remain unknown; nothing here recommends calorie or load changes or writes silently.
@MainActor struct PhoneWeeklyReviewCard: View {
    @ObservedObject var store: LocalStore
    let useLb: Bool
    @State private var showCheckIn = false

    private var summary: WeeklyReviewSummary {
        let meals = store.state.meals.map { WeeklyMealSample(id: $0.id, date: $0.date, calories: $0.calories) }
        let measures = store.state.weights.map { WeeklyMeasurementSample(date: $0.date, weightKg: $0.weightKg, waistCm: $0.waistCm) }
        return WeeklyReviewEngine.review(
            workouts: store.state.workouts,
            meals: meals,
            measurements: measures,
            targetSessions: store.state.weeklySessionTarget,
            today: LocalStore.todayString()
        )
    }

    private var nextActionKey: String {
        switch summary.nextAction {
        case .logFirstSession: return "weekly_next_log_first"
        case .keepTrainingLog: return "weekly_next_keep_logging"
        case .addMealContext: return "weekly_next_add_meals"
        case .addMeasurements: return "weekly_next_add_weights"
        case .reviewWithContext: return "weekly_next_review_ready"
        }
    }

    var body: some View {
        let s = summary
        FormaCard {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Text("weekly_review_title").font(.title3.weight(.bold)).foregroundStyle(FormaTheme.textPrimary)
                        SectionInfoButton(topic: .weeklyReview)
                    }
                    Text("\(s.start) – \(s.end)")
                        .font(.caption)
                        .foregroundStyle(FormaTheme.textMuted)
                        .environment(\.layoutDirection, .leftToRight)
                }
                Spacer()
                Button {
                    showCheckIn = true
                } label: {
                    Text("weekly_checkin_button")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(minHeight: 44)
                        .background(FormaTheme.primary.opacity(0.14), in: Capsule())
                        .foregroundStyle(FormaTheme.primary)
                }
            }

            HStack(spacing: 12) {
                statPill(
                    title: String(localized: "weekly_sessions_label"),
                    value: s.targetSessions.map { "\(s.completedSessions) / \($0)" } ?? "\(s.completedSessions)"
                )
                statPill(
                    title: String(localized: "weekly_meal_days_label"),
                    value: s.meanLoggedCalories.map { "\(s.mealDays)/7 · \(Int($0.rounded()))" } ?? "\(s.mealDays)/7"
                )
            }

            if let meanKg = s.meanWeightKg {
                HStack {
                    Text("weekly_weight_avg_label").font(.caption).foregroundStyle(FormaTheme.textMuted)
                    Spacer()
                    Text(FormaTheme.formatWeight(meanKg, useLb: useLb))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(FormaTheme.textPrimary)
                    if let delta = s.weightDeltaKg {
                        Text("(\(delta > 0 ? "+" : "")\(FormaTheme.formatWeight(delta, useLb: useLb)))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(FormaTheme.textMuted)
                    }
                }
            }

            Text(LocalizedStringKey(nextActionKey))
                .font(.caption)
                .foregroundStyle(FormaTheme.textMuted)

            if let proposal = store.state.pendingScheduleProposal {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 4) {
                        Text("schedule_proposal_title")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(FormaTheme.textPrimary)
                        SectionInfoButton(topic: .planProposal)
                    }
                    Text(String(format: String(localized: "schedule_proposal_body"), proposal.proposedSessions))
                        .font(.caption)
                        .foregroundStyle(FormaTheme.textMuted)
                    HStack(spacing: 10) {
                        Button {
                            store.attempt { try store.confirmScheduleProposal() }
                        } label: {
                            Text("confirm_proposal")
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(FormaTheme.primary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .foregroundStyle(FormaTheme.onPrimary)
                        }
                        Button {
                            store.attempt { try store.cancelScheduleProposal() }
                        } label: {
                            Text("cancel")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(FormaTheme.surfaceHigh, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .foregroundStyle(FormaTheme.textPrimary)
                        }
                    }
                }
                .padding(12)
                .background(FormaTheme.surfaceHigh.opacity(0.65), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .sheet(isPresented: $showCheckIn) {
            PhoneWeeklyCheckInSheet(store: store)
                .tint(FormaTheme.primary)
        }
    }

    private func statPill(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.headline.weight(.bold))
                .foregroundStyle(FormaTheme.textPrimary)
                .environment(\.layoutDirection, .leftToRight)
            Text(title)
                .font(.caption)
                .foregroundStyle(FormaTheme.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(FormaTheme.surfaceHigh.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

@MainActor private struct PhoneWeeklyCheckInSheet: View {
    @ObservedObject var store: LocalStore
    @Environment(\.dismiss) private var dismiss
    @State private var sessions: Int = 3
    @State private var note: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("weekly_checkin_sessions_section") {
                    Stepper(value: $sessions, in: 1...14) {
                        Text(String(format: String(localized: "weekly_checkin_sessions_value"), sessions))
                    }
                }
                Section("weekly_checkin_note_section") {
                    TextField("weekly_checkin_note_placeholder", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                }
                Section {
                    Text("weekly_checkin_disclaimer")
                        .font(.caption)
                        .foregroundStyle(FormaTheme.textMuted)
                }
            }
            .navigationTitle("weekly_checkin_title")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("cancel") { dismiss() }
                }
                ToolbarItem(placement: .principal) {
                    SectionInfoButton(topic: .checkIn)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("save") {
                        store.attempt { try store.saveWeeklyCheckIn(availableSessions: sessions, note: note) }
                        dismiss()
                    }
                }
            }
            .onAppear {
                sessions = store.state.weeklySessionTarget ?? 3
            }
        }
    }
}
