//
//  SettingsView.swift
//  PasswordManager
//

import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @ObservedObject var manager: PasswordManager
    @Environment(\.dismiss) var dismiss

    @State private var showingFilePicker = false
    @State private var importResult: ImportResult?
    @State private var isImporting = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Password Length")) {
                    Stepper("\(manager.settings.length) characters", value: $manager.settings.length, in: 6...64)
                        .onChange(of: manager.settings.length) { oldValue, newValue in
                            manager.saveSettings()
                        }
                }

                Section(header: Text("Character Types")) {
                    Toggle("Uppercase (A-Z)", isOn: $manager.settings.includeUppercase)
                        .onChange(of: manager.settings.includeUppercase) { oldValue, newValue in
                            manager.saveSettings()
                        }
                    Toggle("Lowercase (a-z)", isOn: $manager.settings.includeLowercase)
                        .onChange(of: manager.settings.includeLowercase) { oldValue, newValue in
                            manager.saveSettings()
                        }
                    Toggle("Numbers (0-9)", isOn: $manager.settings.includeNumbers)
                        .onChange(of: manager.settings.includeNumbers) { oldValue, newValue in
                            manager.saveSettings()
                        }
                    Toggle("Symbols (!@#$...)", isOn: $manager.settings.includeSymbols)
                        .onChange(of: manager.settings.includeSymbols) { oldValue, newValue in
                            manager.saveSettings()
                        }
                }

                Section(header: Text("Import")) {
                    Button(action: {
                        showingFilePicker = true
                    }) {
                        HStack {
                            Label("Import from Apple Passwords", systemImage: "square.and.arrow.down")
                            if isImporting {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isImporting)

                    if let result = importResult {
                        Text(result.message)
                            .font(.caption)
                            .foregroundColor(result.isError ? .red : .green)
                    }

                    Text("Export passwords from Apple Passwords app as CSV, then import here.")
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                Section(header: Text("CloudKit Sync")) {
                    Button(action: {
                        Task {
                            await manager.syncFromCloud()
                        }
                    }) {
                        HStack {
                            Label("Sync Now", systemImage: "arrow.clockwise.icloud")
                            if manager.isSyncing {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }

                    if let error = manager.syncError {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                    }

                    Text("Syncs passwords across all your devices using iCloud")
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                Section {
                    Button(action: {
                        let sample = manager.generatePassword()
                        UIPasteboard.general.string = sample
                    }) {
                        Label("Generate Sample Password", systemImage: "arrow.clockwise")
                    }
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .fileImporter(
                isPresented: $showingFilePicker,
                allowedContentTypes: [UTType.commaSeparatedText, UTType.plainText],
                allowsMultipleSelection: false
            ) { result in
                handleFileImport(result)
            }
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let fileURL = urls.first else { return }
            isImporting = true
            importResult = nil

            // Read file with security-scoped access
            let accessing = fileURL.startAccessingSecurityScopedResource()
            defer {
                if accessing { fileURL.stopAccessingSecurityScopedResource() }
            }

            do {
                let data = try Data(contentsOf: fileURL)
                let entries = try CSVImporter.importApplePasswords(from: data)
                manager.importEntries(entries)
                importResult = ImportResult(
                    message: "Successfully imported \(entries.count) passwords.",
                    isError: false
                )
            } catch {
                importResult = ImportResult(
                    message: error.localizedDescription,
                    isError: true
                )
            }

            isImporting = false

        case .failure(let error):
            importResult = ImportResult(
                message: "File picker error: \(error.localizedDescription)",
                isError: true
            )
        }
    }
}

private struct ImportResult {
    let message: String
    let isError: Bool
}
