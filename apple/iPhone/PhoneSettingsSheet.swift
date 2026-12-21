import SwiftUI
import FormaCore
import UniformTypeIdentifiers

@MainActor struct PhoneSettingsSheet: View {
    @ObservedObject var store: LocalStore
    @AppStorage("forma_lang") private var appLang = ""
    @AppStorage(FormaThemeMode.storageKey) private var themeModeRaw = ""
    @AppStorage("forma_use_lb") private var useLb = false
    @State private var showGoals = false
    @State private var showBackup = false
    @State private var showPlateCalc = false
    let onOpenBridge: () -> Void
    @Environment(\.dismiss) private var dismiss

    private var themeSelection: Binding<FormaThemeMode> {
        Binding(
            get: { FormaThemeMode.resolved(rawValue: themeModeRaw) },
            set: { themeModeRaw = $0.rawValue }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("language_label") {
                    Picker("language_label", selection: $appLang) {
                        Text("language_system").tag("")
                        Text("language_english").tag("en")
                        Text("language_arabic").tag("ar")
                    }
                    .pickerStyle(.segmented)
                }

                Section("appearance_label") {
                    Picker("appearance_label", selection: themeSelection) {
                        Text("theme_system").tag(FormaThemeMode.system)
                        Text("theme_light").tag(FormaThemeMode.light)
                        Text("theme_dark").tag(FormaThemeMode.dark)
                    }
                    .pickerStyle(.segmented)
                }

                PhoneRemindersSection(store: store)

                Section {
                    // Readable and unencrypted by design; the note says so before anything is shared.
                    ShareLink(item: PhoneTrainingCsvFile(text: TrainingCsv.export(store.state.workouts)),
                              preview: SharePreview("forma-training.csv")) {
                        Label("export_training_csv", systemImage: "tablecells")
                    }
                    .disabled(store.state.workouts.isEmpty)
                    ShareLink(item: PhoneNutritionCsvFile(text: NutritionCsv.export(store.state.meals.map {
                        NutritionCsvRow(id: $0.id, date: $0.date, slot: $0.slot, name: $0.name, calories: $0.calories, protein: $0.protein, carbs: $0.carbs, fat: $0.fat)
                    })),
                              preview: SharePreview("forma-nutrition.csv")) {
                        Label("export_nutrition_csv", systemImage: "fork.knife")
                    }
                    .disabled(store.state.meals.isEmpty)
                    ShareLink(item: PhoneMeasurementsCsvFile(text: MeasurementsCsv.export(
                        measurements: store.state.weights.map {
                            MeasurementCsvRow(date: $0.date, weightKg: $0.weightKg, waistCm: $0.waistCm, neckCm: $0.neckCm, chestCm: $0.chestCm, armsCm: $0.armsCm, hipsCm: $0.hipsCm, thighsCm: $0.thighsCm)
                        },
                        hydrationByDate: Dictionary(uniqueKeysWithValues: store.state.hydration.map { ($0.date, $0.milliliters) })
                    )),
                              preview: SharePreview("forma-measurements.csv")) {
                        Label("export_measurements_csv", systemImage: "scalemass")
                    }
                    .disabled(store.state.weights.isEmpty && store.state.hydration.isEmpty)
                } footer: {
                    Text("csv_export_note")
                }

                Section("units_label") {
                    Picker("units_label", selection: $useLb) {
                        Text("unit_kg").tag(false)
                        Text("unit_lb").tag(true)
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Button {
                        showGoals = true
                    } label: {
                        Label("personal_goals_title", systemImage: "target")
                    }
                    Button {
                        showPlateCalc = true
                    } label: {
                        Label("plate_calc_title", systemImage: "scalemass.fill")
                    }
                    Button {
                        showBackup = true
                    } label: {
                        Label("backup_title", systemImage: "lock.shield")
                    }
                    Button {
                        dismiss()
                        onOpenBridge()
                    } label: {
                        Label("watch_bridge_title", systemImage: "applewatch")
                    }
                }
            }
            .navigationTitle("settings_title")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("ok") { dismiss() }
                }
            }
            .sheet(isPresented: $showGoals) {
                PhoneGoalsSheet(store: store)
                    .tint(FormaTheme.primary)
            }
            .sheet(isPresented: $showBackup) {
                PhoneBackupSheet(store: store)
                    .tint(FormaTheme.primary)
            }
            .sheet(isPresented: $showPlateCalc) {
                PhonePlateCalculatorSheet()
                    .tint(FormaTheme.primary)
            }
        }
    }
}

/// Shares CSV straight from memory; no staging file is written by Forma.
struct PhoneTrainingCsvFile: Transferable {
    let text: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { Data($0.text.utf8) }
            .suggestedFileName("forma-training.csv")
    }
}

struct PhoneNutritionCsvFile: Transferable {
    let text: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { Data($0.text.utf8) }
            .suggestedFileName("forma-nutrition.csv")
    }
}

struct PhoneMeasurementsCsvFile: Transferable {
    let text: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { Data($0.text.utf8) }
            .suggestedFileName("forma-measurements.csv")
    }
}
