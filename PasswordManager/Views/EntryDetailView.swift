//
//  EntryDetailView.swift
//  PasswordManager
//

import SwiftUI
import CloudKit

struct EntryDetailView: View {
    let entryID: UUID
    @ObservedObject var manager: PasswordManager
    var onDismiss: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var showingEditSheet = false
    @State private var showingShareSheet = false
    @State private var showingDeleteConfirmation = false
    @State private var editSaveError: String?

    /// Live lookup from the manager's entries array so edits are reflected immediately
    private var entry: PasswordEntry? {
        manager.entries.first { $0.id == entryID }
    }

    var body: some View {
        Group {
            if let entry {
                List {
                    siteSection(entry)
                    urlSection(entry)
                    usernameSection(entry)
                    passwordSection(entry)
                    copySection(entry)
                    shareSection(entry)
                    infoSection(entry)
                    deleteSection(entry)
                }
                .navigationTitle("Details")
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Edit") {
                            showingEditSheet = true
                        }
                    }
                }
                .sheet(isPresented: $showingEditSheet) {
                    AddEditEntryView(
                        entry: entry,
                        settings: manager.settings,
                        onSave: { site, url, username, password in
                            var updated = entry
                            updated.site = site
                            updated.url = url
                            updated.username = username
                            updated.password = password
                            Task {
                                do {
                                    try await manager.updateEntry(updated)
                                    await MainActor.run { showingEditSheet = false }
                                } catch {
                                    await MainActor.run {
                                        editSaveError = error.localizedDescription
                                        manager.syncError = "Failed to update: \(error.localizedDescription)"
                                    }
                                }
                            }
                        },
                        onCancel: { showingEditSheet = false }
                    )
                }
                .sheet(isPresented: $showingShareSheet) {
                    if let url = manager.sharingURL {
                        ShareSheet(items: [url])
                    }
                }
                .onDisappear { onDismiss?() }
                .alert("Update Failed", isPresented: .init(
                    get: { editSaveError != nil },
                    set: { if !$0 { editSaveError = nil } }
                )) {
                    Button("OK") { editSaveError = nil }
                } message: {
                    if let msg = editSaveError { Text(msg) }
                }
                .alert("Delete Password?", isPresented: $showingDeleteConfirmation) {
                    Button("Cancel", role: .cancel) {}
                    Button("Delete", role: .destructive) {
                        manager.deleteEntry(entry)
                        dismiss()
                    }
                } message: {
                    Text("This will permanently delete the password for \(entry.site). This cannot be undone.")
                }
            } else {
                // Entry was deleted — auto-dismiss
                Color.clear.onAppear { dismiss() }
            }
        }
    }

    private func siteSection(_ entry: PasswordEntry) -> some View {
        Section(header: Text("Site")) {
            Text(entry.site)
                .textSelection(.enabled)
        }
    }

    private func urlSection(_ entry: PasswordEntry) -> some View {
        Section(header: Text("URL")) {
            if entry.url.isEmpty {
                Text("—")
                    .foregroundColor(.gray)
            } else {
                Text(entry.url)
                    .textSelection(.enabled)
            }
        }
    }

    private func usernameSection(_ entry: PasswordEntry) -> some View {
        Section(header: Text("Username")) {
            Text(entry.username)
                .textSelection(.enabled)
        }
    }

    private func passwordSection(_ entry: PasswordEntry) -> some View {
        Section(header: Text("Password")) {
            Text(entry.password)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
        }
    }

    private func copySection(_ entry: PasswordEntry) -> some View {
        Section {
            Button(action: {
                UIPasteboard.general.string = entry.password
            }) {
                Label("Copy Password", systemImage: "doc.on.doc")
            }
            Button(action: {
                UIPasteboard.general.string = entry.username
            }) {
                Label("Copy Username", systemImage: "doc.on.doc")
            }
        }
    }

    private func shareSection(_ entry: PasswordEntry) -> some View {
        Section(header: Text("Sharing")) {
            Button(action: {
                Task {
                    await manager.shareEntry(entry)
                    showingShareSheet = true
                }
            }) {
                Label("Share with Family", systemImage: "person.2")
            }
        }
    }

    private func infoSection(_ entry: PasswordEntry) -> some View {
        Section(header: Text("Info")) {
            HStack {
                Text("Created")
                Spacer()
                Text(entry.dateCreated, style: .date)
                    .foregroundColor(.gray)
            }
            HStack {
                Text("Modified")
                Spacer()
                Text(entry.dateModified, style: .date)
                    .foregroundColor(.gray)
            }
        }
    }

    private func deleteSection(_ entry: PasswordEntry) -> some View {
        Section {
            Button(role: .destructive, action: {
                showingDeleteConfirmation = true
            }) {
                Label("Delete Password", systemImage: "trash")
                    .foregroundColor(.red)
            }
        }
    }
}

// Share Sheet for iOS
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
