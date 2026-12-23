import SwiftUI
import FormaCore

/// Short label for a library tag ("Uses: Neck").
func discomfortShortLabel(_ region: ExerciseDiscomfortRegion) -> String {
    switch region {
    case .neck: return String(localized: "discomfort_region_neck")
    case .upperBack: return String(localized: "discomfort_region_upper_back")
    case .shoulders: return String(localized: "discomfort_region_shoulders")
    case .lowerBack: return String(localized: "discomfort_region_lower_back")
    }
}

/// Personal library preferences: areas to go easy on (marked or hidden) and muscles the person wants to train more.
/// Forma never links an area to suggested muscles; both choices are the person's own.
struct ExerciseDiscomfortFilterButton: View {
    @AppStorage(ExerciseDiscomfortSelection.storageKey) private var storedRegions = ""
    @AppStorage(ExerciseDiscomfortSelection.focusKey) private var storedFocus = ""
    @State private var presented = false
    private var chosenCount: Int {
        ExerciseDiscomfortSelection.decode(storedRegions).count + ExerciseDiscomfortSelection.decodeFocus(storedFocus).count
    }

    var body: some View {
        Button {
            FormaHaptics.tap()
            presented = true
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(chosenCount == 0 ? FormaTheme.surfaceHigh : FormaTheme.secondary.opacity(0.18))
                        .frame(width: 34, height: 34)
                    Image(systemName: "slider.horizontal.3")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(chosenCount == 0 ? FormaTheme.primary : FormaTheme.secondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("discomfort_filters")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(FormaTheme.textPrimary)
                    Text(chosenCount == 0 ? LocalizedStringKey("discomfort_filter_hint") : LocalizedStringKey("discomfort_active_summary"))
                        .font(.caption)
                        .foregroundStyle(FormaTheme.textMuted)
                        .lineLimit(2)
                }
                Spacer()
                if chosenCount > 0 {
                    Text(chosenCount, format: .number)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FormaTheme.onPrimary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(FormaTheme.secondary, in: Capsule())
                }
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(FormaTheme.textMuted)
            }
            .padding(12)
            .background(FormaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(chosenCount == 0 ? FormaTheme.border : FormaTheme.secondary.opacity(0.6), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $presented) {
            ExerciseDiscomfortFilterSheet()
                .tint(FormaTheme.primary)
        }
    }
}

private struct ExerciseDiscomfortFilterSheet: View {
    @AppStorage(ExerciseDiscomfortSelection.storageKey) private var storedRegions = ""
    @AppStorage(ExerciseDiscomfortSelection.modeKey) private var storedMode = ""
    @AppStorage(ExerciseDiscomfortSelection.focusKey) private var storedFocus = ""
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    private var arabic: Bool { locale.language.languageCode?.identifier == "ar" }
    private var regions: Set<ExerciseDiscomfortRegion> { ExerciseDiscomfortSelection.decode(storedRegions) }
    private var focus: Set<Muscle> { ExerciseDiscomfortSelection.decodeFocus(storedFocus) }
    private var mode: Binding<DiscomfortMode> {
        Binding(
            get: { ExerciseDiscomfortSelection.decodeMode(storedMode, hasLegacySelection: !regions.isEmpty) },
            set: { storedMode = $0.rawValue }
        )
    }

    private func toggle(_ region: ExerciseDiscomfortRegion) {
        FormaHaptics.tap()
        // Pin the current mode so an older selection keeps its behaviour once edited.
        storedMode = mode.wrappedValue.rawValue
        var updated = regions
        if updated.contains(region) { updated.remove(region) } else { updated.insert(region) }
        storedRegions = ExerciseDiscomfortSelection.encode(updated)
    }

    private func toggle(_ muscle: Muscle) {
        FormaHaptics.tap()
        var updated = focus
        if updated.contains(muscle) { updated.remove(muscle) } else { updated.insert(muscle) }
        storedFocus = ExerciseDiscomfortSelection.encodeFocus(updated)
    }

    /// Two tiles per row, or one when accessibility text sizes need the width.
    private var areaColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    private func areaTile(_ region: ExerciseDiscomfortRegion) -> some View {
        let active = regions.contains(region)
        let count = Exercise.allCases.filter { region.loads($0) }.count
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return Button { toggle(region) } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(discomfortShortLabel(region))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(FormaTheme.textPrimary)
                    Text(String(format: String(localized: "discomfort_region_count"), count.formatted()))
                        .font(.caption)
                        .foregroundStyle(FormaTheme.textMuted)
                }
                Spacer(minLength: 0)
                if active {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(FormaTheme.primary)
                        .accessibilityHidden(true)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(active ? FormaTheme.primary.opacity(0.14) : FormaTheme.surface, in: shape)
            .overlay(shape.stroke(active ? FormaTheme.primary : FormaTheme.border.opacity(0.75), lineWidth: active ? 1.5 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("discomfort_areas_title").font(.headline.weight(.bold)).foregroundStyle(FormaTheme.textPrimary)
                    Text("discomfort_filter_explainer")
                        .font(.subheadline)
                        .foregroundStyle(FormaTheme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)

                    LazyVGrid(columns: areaColumns, spacing: 12) {
                        ForEach(ExerciseDiscomfortRegion.allCases, id: \.self) { region in
                            areaTile(region)
                        }
                    }

                    if !regions.isEmpty {
                        Picker("discomfort_areas_title", selection: mode) {
                            Text("discomfort_mode_mark").tag(DiscomfortMode.mark)
                            Text("discomfort_mode_hide").tag(DiscomfortMode.hide)
                        }
                        .pickerStyle(.segmented)
                        Text(mode.wrappedValue == .mark ? "discomfort_mode_mark_note" : "discomfort_mode_hide_note")
                            .font(.footnote)
                            .foregroundStyle(FormaTheme.textMuted)
                    }

                    Text("focus_title")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(FormaTheme.textPrimary)
                        .padding(.top, 4)
                    Text("focus_note")
                        .font(.subheadline)
                        .foregroundStyle(FormaTheme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], spacing: 8) {
                        ForEach(Muscle.allCases, id: \.self) { muscle in
                            let on = focus.contains(muscle)
                            Button { toggle(muscle) } label: {
                                Text(muscle.label(arabic: arabic))
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(on ? FormaTheme.primary : FormaTheme.surface, in: Capsule())
                                    .overlay(Capsule().stroke(on ? FormaTheme.primary : FormaTheme.border, lineWidth: 1))
                                    .foregroundStyle(on ? FormaTheme.onPrimary : FormaTheme.textPrimary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }

                    Text("discomfort_filter_limits")
                        .font(.footnote)
                        .foregroundStyle(FormaTheme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
            }
            .background(FormaTheme.background.ignoresSafeArea())
            .navigationTitle("discomfort_filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !regions.isEmpty || !focus.isEmpty {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("clear_discomfort_filters") {
                            FormaHaptics.tap()
                            storedRegions = ""
                            storedFocus = ""
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("done") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }
}
