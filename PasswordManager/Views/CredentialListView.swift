//
//  CredentialListView.swift
//  PasswordManager
//

import SwiftUI

struct CredentialListView: View {
    @StateObject private var manager = PasswordManager()
    @State private var showingAddSheet = false
    @State private var showingSettings = false
    @State private var searchText = ""
    @State private var selectedEntryID: UUID?
    @State private var saveError: String?
    @State private var showingSaveError = false
    @EnvironmentObject var authService: AuthService

    /// Entries sorted alphabetically by site (A–Z), then filtered by search
    private var displayedEntries: [PasswordEntry] {
        let sorted = manager.entries.sorted { $0.site.localizedCaseInsensitiveCompare($1.site) == .orderedAscending }
        guard !searchText.isEmpty else { return sorted }
        let query = searchText.lowercased()
        return sorted.filter {
            $0.site.lowercased().contains(query) ||
            $0.username.lowercased().contains(query) ||
            $0.url.lowercased().contains(query)
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                listContent
                errorOverlay
            }
            .navigationTitle("Passwords")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    HStack {
                        settingsButton
                        logoutButton
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    trailingButtons
                }
            }
            .refreshable {
                await manager.syncFromCloud()
            }
            .sheet(isPresented: $showingAddSheet) {
                AddEditEntryView(
                    entry: nil,
                    settings: manager.settings,
                    onSave: { site, url, username, password in
                        let newEntry = PasswordEntry(site: site, url: url, username: username, password: password)
                        Task {
                            do {
                                try await manager.addEntry(newEntry)
                                await MainActor.run {
                                    showingAddSheet = false
                                    selectedEntryID = newEntry.id
                                }
                            } catch {
                                await MainActor.run {
                                    saveError = error.localizedDescription
                                    showingSaveError = true
                                }
                            }
                        }
                    },
                    onCancel: { showingAddSheet = false }
                )
            }
            .alert("Save Failed", isPresented: $showingSaveError) {
                Button("OK") { saveError = nil }
            } message: {
                if let msg = saveError { Text(msg) }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView(manager: manager)
            }
        }
    }
    
    private var listContent: some View {
        VStack(spacing: 0) {
            List {
                ForEach(displayedEntries) { entry in
                    NavigationLink(
                        destination: EntryDetailView(entryID: entry.id, manager: manager, onDismiss: { selectedEntryID = nil }),
                        tag: entry.id,
                        selection: $selectedEntryID
                    ) {
                        credentialRow(for: entry)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            manager.deleteEntry(entry)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }

            searchBar
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField("Search sites, usernames, URLs", text: $searchText)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(10)
        .background(Color(.systemGray6))
    }
    
    private func credentialRow(for entry: PasswordEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(entry.site)
                .font(.headline)
            Text(entry.username)
                .font(.subheadline)
                .foregroundColor(.gray)
        }
    }
    
    private var settingsButton: some View {
        Button(action: { showingSettings = true }) {
            Image(systemName: "gear")
        }
    }
    
    private var logoutButton: some View {
        Button(action: { authService.logout() }) {
            Image(systemName: "lock.fill")
        }
    }
    
    private var trailingButtons: some View {
        HStack {
            if manager.isSyncing {
                ProgressView()
                    .scaleEffect(0.8)
            } else {
                syncButton
            }
            addButton
        }
    }

    private var syncButton: some View {
        Button(action: {
            Task { await manager.syncFromCloud() }
        }) {
            Image(systemName: "arrow.triangle.2.circlepath")
        }
    }

    private var addButton: some View {
        Button(action: { showingAddSheet = true }) {
            Image(systemName: "plus")
        }
    }
    
    @ViewBuilder
    private var errorOverlay: some View {
        if let error = manager.syncError {
            VStack {
                Spacer()
                errorBanner(error)
            }
        }
    }
    
    private func errorBanner(_ message: String) -> some View {
        Text(message)
            .font(.caption)
            .foregroundColor(.white)
            .padding()
            .background(Color.red)
            .cornerRadius(8)
            .padding()
    }
}
