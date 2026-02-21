//
//  PasswordManager.swift
//  PasswordManager
//
//  UPDATED WITH SHARING SUPPORT
//

import Foundation
import Combine
import CloudKit

class PasswordManager: ObservableObject {
    @Published var entries: [PasswordEntry] = []
    @Published var settings: PasswordSettings = PasswordSettings()
    @Published var isSyncing = false
    @Published var syncError: String?
    @Published var sharingURL: URL?
    
    private let settingsKey = "passwordSettings"
    private let cloudKit = CloudKitManager.shared
    
    init() {
        loadSettings()
        Task {
            await syncFromCloud()
        }
    }
    
    private func loadSettings() {
        if let data = UserDefaults.standard.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(PasswordSettings.self, from: data) {
            settings = decoded
        }
    }
    
    func saveSettings() {
        if let encoded = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(encoded, forKey: settingsKey)
        }
    }
    
    func syncFromCloud() async {
        await MainActor.run { isSyncing = true }
        
        do {
            let cloudEntries = try await cloudKit.fetchEntries()
            await MainActor.run {
                self.entries = Self.mergeKeepingLatest(local: self.entries, remote: cloudEntries)
                self.isSyncing = false
                self.syncError = nil
            }
        } catch {
            await MainActor.run {
                self.syncError = error.localizedDescription
                self.isSyncing = false
            }
        }
    }

    /// Merges local and remote entries by ID, keeping the version with the latest dateModified.
    private static func mergeKeepingLatest(local: [PasswordEntry], remote: [PasswordEntry]) -> [PasswordEntry] {
        var byID: [UUID: PasswordEntry] = [:]
        for e in local { byID[e.id] = e }
        for e in remote {
            if let existing = byID[e.id] {
                byID[e.id] = e.dateModified > existing.dateModified ? e : existing
            } else {
                byID[e.id] = e
            }
        }
        return byID.values.sorted { $0.site.localizedCaseInsensitiveCompare($1.site) == .orderedAscending }
    }
    
    /// Saves locally and to CloudKit. Clears syncError on success; throws on CloudKit failure.
    func addEntry(_ entry: PasswordEntry) async throws {
        var newEntry = entry
        newEntry.dateModified = Date()
        
        await MainActor.run {
            var updated = entries
            updated.insert(newEntry, at: 0)
            entries = updated
        }
        
        do {
            try await cloudKit.saveEntry(newEntry)
            await MainActor.run {
                self.syncError = nil
            }
        } catch {
            await MainActor.run {
                self.syncError = "Failed to save: \(error.localizedDescription)"
            }
            throw error
        }
    }
    
    /// Updates locally and in CloudKit. Clears syncError on success; throws on CloudKit failure.
    func updateEntry(_ entry: PasswordEntry) async throws {
        var updatedEntry = entry
        updatedEntry.dateModified = Date()
        
        await MainActor.run {
            guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
            var updated = entries
            updated[index] = updatedEntry
            entries = updated
        }
        
        do {
            try await cloudKit.saveEntry(updatedEntry)
            await MainActor.run {
                self.syncError = nil
            }
        } catch {
            await MainActor.run {
                self.syncError = "Failed to update: \(error.localizedDescription)"
            }
            throw error
        }
    }
    
    func deleteEntry(at offsets: IndexSet) {
        let entriesToDelete = offsets.map { entries[$0] }
        entries.remove(atOffsets: offsets)
        
        Task {
            for entry in entriesToDelete {
                do {
                    try await cloudKit.deleteEntry(entry)
                } catch {
                    await MainActor.run {
                        self.syncError = "Failed to delete: \(error.localizedDescription)"
                    }
                }
            }
        }
    }
    
    func deleteEntry(_ entry: PasswordEntry) {
        entries.removeAll { $0.id == entry.id }

        Task {
            do {
                try await cloudKit.deleteEntry(entry)
            } catch {
                await MainActor.run {
                    self.syncError = "Failed to delete: \(error.localizedDescription)"
                }
            }
        }
    }

    // MARK: - Import

    func importEntries(_ newEntries: [PasswordEntry]) {
        // Deduplicate: skip entries that match an existing site+username
        let existingKeys = Set(entries.map { "\($0.site.lowercased())|\($0.username.lowercased())" })
        var added = 0

        for entry in newEntries {
            let key = "\(entry.site.lowercased())|\(entry.username.lowercased())"
            if existingKeys.contains(key) { continue }

            entries.insert(entry, at: 0)
            added += 1

            // Save each to CloudKit
            let entryToSave = entry
            Task {
                do { try await cloudKit.saveEntry(entryToSave) }
                catch {
                    await MainActor.run {
                        self.syncError = "Failed to save imported entry: \(error.localizedDescription)"
                    }
                }
            }
        }

        if added == 0 {
            syncError = "All entries already exist — nothing imported."
        }
    }

    // MARK: - Sharing
    
    func shareEntry(_ entry: PasswordEntry) async {
        do {
            let share = try await cloudKit.createShare(for: entry)
            
            if let url = share.url {
                await MainActor.run {
                    self.sharingURL = url
                }
            }
        } catch {
            await MainActor.run {
                self.syncError = "Failed to create share: \(error.localizedDescription)"
            }
        }
    }
    
    func generatePassword() -> String {
        let chars = settings.characterSet
        guard !chars.isEmpty else { return "" }
        
        return String((0..<settings.length).map { _ in chars.randomElement()! })
    }
}
