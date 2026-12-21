import SwiftUI
import FormaCore
import UniformTypeIdentifiers

/// Shares an encrypted FORMAIB1 archive straight from memory with no plaintext staging file.
struct PhoneEncryptedBackupFile: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .data) { $0.data }
            .suggestedFileName("forma-iphone-backup.formabackup")
    }
}

@MainActor struct PhoneBackupSheet: View {
    @ObservedObject var store: LocalStore
    @Environment(\.dismiss) private var dismiss

    @State private var exportPassword = ""
    @State private var exportConfirm = ""
    @State private var encryptedArchive: Data?
    @State private var exportError: String?

    @State private var showFileImporter = false
    @State private var importedBytes: Data?
    @State private var importPassword = ""
    @State private var previewState: SavedState?
    @State private var importError: String?
    @State private var confirmReplace = false

    private var exportPasswordValid: Bool {
        exportPassword.utf8.count >= ApplePortableBackup.minPasswordBytes && exportPassword == exportConfirm
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("backup_privacy_note")
                        .font(.caption)
                        .foregroundStyle(FormaTheme.textMuted)
                }

                Section("backup_export_section") {
                    SecureField("backup_password_placeholder", text: $exportPassword)
                    SecureField("backup_password_confirm", text: $exportConfirm)
                    if let exportError {
                        Text(exportError).font(.caption).foregroundStyle(.red)
                    }
                    Button("backup_prepare_button") {
                        prepareExport()
                    }
                    .disabled(!exportPasswordValid)
                    if let archive = encryptedArchive {
                        ShareLink(item: PhoneEncryptedBackupFile(data: archive),
                                  preview: SharePreview("forma-iphone-backup.formabackup")) {
                            Label("backup_share_button", systemImage: "lock.doc")
                        }
                    }
                }

                Section("backup_restore_section") {
                    Button("backup_choose_file") {
                        showFileImporter = true
                    }
                    if importedBytes != nil {
                        SecureField("backup_restore_password", text: $importPassword)
                        Button("backup_preview_button") {
                            previewImport()
                        }
                        .disabled(importPassword.utf8.count < ApplePortableBackup.minPasswordBytes)
                    }
                    if let importError {
                        Text(importError).font(.caption).foregroundStyle(.red)
                    }
                    if let preview = previewState {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("backup_preview_heading").font(.subheadline.weight(.bold))
                            Text(String(format: String(localized: "backup_preview_counts"),
                                        preview.workouts.count, preview.meals.count, preview.weights.count, preview.cardio.count))
                                .font(.caption)
                                .foregroundStyle(FormaTheme.textMuted)
                        }
                        Button("backup_replace_button", role: .destructive) {
                            confirmReplace = true
                        }
                    }
                }
            }
            .navigationTitle("backup_title")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("ok") { dismiss() }
                }
            }
            .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                importError = nil
                previewState = nil
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    let accessed = url.startAccessingSecurityScopedResource()
                    defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                    do {
                        let data = try Data(contentsOf: url)
                        guard data.count <= ApplePortableBackup.maxPlaintextBytes + ApplePortableBackup.headerBytes + ApplePortableBackup.tagBytes else {
                            importError = String(localized: "backup_error_invalid")
                            return
                        }
                        importedBytes = data
                    } catch {
                        importError = String(localized: "backup_error_invalid")
                    }
                case .failure:
                    importError = String(localized: "backup_error_invalid")
                }
            }
            .confirmationDialog("backup_replace_confirm", isPresented: $confirmReplace, titleVisibility: .visible) {
                Button("backup_replace_button", role: .destructive) {
                    guard let preview = previewState else { return }
                    do {
                        try store.replaceStateFromBackup(preview)
                        dismiss()
                    } catch {
                        importError = String(localized: "backup_error_invalid")
                    }
                }
            }
        }
    }

    private func prepareExport() {
        exportError = nil
        encryptedArchive = nil
        do {
            encryptedArchive = try store.exportEncryptedBackup(password: exportPassword)
        } catch {
            exportError = String(localized: "backup_error_invalid")
        }
    }

    private func previewImport() {
        importError = nil
        previewState = nil
        guard let bytes = importedBytes else { return }
        do {
            previewState = try store.previewEncryptedBackup(archive: bytes, password: importPassword)
        } catch {
            importError = String(localized: "backup_error_decrypt")
        }
    }
}
