import SwiftUI
import FormaCore

/// Exact Olympic barbell plate loader and percentage warm-up ramp arithmetic helper.
/// User-entered loads only; never recommends a target weight.
@MainActor struct PhonePlateCalculatorSheet: View {
    @AppStorage("forma_use_lb") private var useLb = false
    @Environment(\.dismiss) private var dismiss
    @State private var targetText = "100"
    @State private var barKg: Double = 20.0

    private var targetKg: Double? {
        let trimmed = targetText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let latin = trimmed.applyingTransform(.toLatin, reverse: false) ?? trimmed
        let cleaned = latin.replacingOccurrences(of: "٫", with: ".").replacingOccurrences(of: ",", with: ".")
        guard let value = Double(cleaned), value.isFinite, value > 0 else { return nil }
        return useLb ? (value / FormaTheme.lbPerKg) : value
    }

    private var roundedTargetKg: Double? {
        guard let kg = targetKg else { return nil }
        return (kg / 2.5).rounded() * 2.5
    }

    private var calculation: PlateCalculator.Result? {
        guard let kg = roundedTargetKg, kg >= barKg else { return nil }
        return try? PlateCalculator.calculate(targetKg: kg, barKg: barKg, pairs: PlateCalculator.standardOlympicPairs)
    }

    private var rampSteps: [WarmupRamp.Step] {
        guard let kg = roundedTargetKg else { return [] }
        return WarmupRamp.steps(workingKg: kg, barKg: barKg)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("plate_calc_note")
                        .font(.caption)
                        .foregroundStyle(FormaTheme.textMuted)
                }

                Section("plate_calc_inputs") {
                    TextField("plate_calc_target_placeholder", text: $targetText)
                        .keyboardType(.decimalPad)
                    Picker("plate_calc_bar_label", selection: $barKg) {
                        Text("20 kg").tag(20.0)
                        Text("15 kg").tag(15.0)
                        Text("10 kg").tag(10.0)
                    }
                    .pickerStyle(.segmented)
                }

                Section("plate_calc_per_side") {
                    if let result = calculation {
                        if result.perSideKg.isEmpty {
                            Text("plate_calc_bar_only")
                                .font(.subheadline)
                                .foregroundStyle(FormaTheme.textMuted)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(Array(result.perSideKg.enumerated()), id: \.offset) { _, kg in
                                        Text("\(kg.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(kg)) : String(kg)) kg")
                                            .font(.subheadline.weight(.bold))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(plateColor(kg), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .environment(\.layoutDirection, .leftToRight)
                        }
                    } else {
                        Text("plate_calc_no_match")
                            .font(.subheadline)
                            .foregroundStyle(FormaTheme.textMuted)
                    }
                }

                if !rampSteps.isEmpty {
                    Section("plate_calc_warmup_section") {
                        ForEach(rampSteps, id: \.percent) { step in
                            HStack {
                                Text(step.percent == 0 ? String(localized: "plate_calc_bar_only") : "\(step.percent)%")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(FormaTheme.textMuted)
                                Spacer()
                                Text("\(FormaTheme.formatWeight(step.weightKg, useLb: useLb)) × \(step.reps)")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(FormaTheme.textPrimary)
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                        }
                    }
                }
            }
            .navigationTitle("plate_calc_title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("ok") { dismiss() }
                }
            }
        }
    }

    private func plateColor(_ kg: Double) -> Color {
        switch kg {
        case 25: return .red
        case 20: return .blue
        case 15: return .orange
        case 10: return .green
        case 5: return .secondary
        default: return FormaTheme.primary
        }
    }
}
