//
//  CloudKitManager.swift
//  PasswordManager
//

import CloudKit
import Foundation

class CloudKitManager {
    static let shared = CloudKitManager()
    private let container: CKContainer
    private let privateDatabase: CKDatabase
    private let sharedDatabase: CKDatabase
    
    private init() {
        container = CKContainer.default()
        privateDatabase = container.privateCloudDatabase
        sharedDatabase = container.sharedCloudDatabase
    }
    
    // MARK: - Save Entry
    
    /// Saves or updates a record. Fetches existing record first to avoid "record insert already exists" when updating.
    func saveEntry(_ entry: PasswordEntry) async throws {
        let recordID = CKRecord.ID(recordName: entry.recordName)
        let record: CKRecord

        if let existing = try? await privateDatabase.record(for: recordID) {
            record = existing
        } else {
            record = CKRecord(recordType: "PasswordEntry", recordID: recordID)
        }

        record["site"] = entry.site as CKRecordValue
        record["url"] = entry.url as CKRecordValue
        record["username"] = entry.username as CKRecordValue
        record["password"] = entry.password as CKRecordValue
        record["dateCreated"] = entry.dateCreated as CKRecordValue
        record["dateModified"] = entry.dateModified as CKRecordValue
        record["entryID"] = entry.id.uuidString as CKRecordValue
        try await privateDatabase.save(record)
    }
    
    // MARK: - Fetch Entries
    
    func fetchEntries() async throws -> [PasswordEntry] {
        // Fetch private entries normally
        let privateEntries = try await fetchFromPrivateDatabase()
        
        // Fetch shared entries differently (shared DB needs zone-specific queries)
        let sharedEntries = try await fetchFromSharedDatabase()
        
        let all = privateEntries + sharedEntries
        
        // Sort in memory
        let sorted = all.sorted { $0.dateModified > $1.dateModified }
        
        // Remove duplicates
        var seen = Set<UUID>()
        return sorted.filter { entry in
            guard !seen.contains(entry.id) else { return false }
            seen.insert(entry.id)
            return true
        }
    }
    
    private func fetchFromPrivateDatabase() async throws -> [PasswordEntry] {
        let query = CKQuery(
            recordType: "PasswordEntry",
            predicate: NSPredicate(value: true)
        )
        let results = try await privateDatabase.records(matching: query)
        return results.matchResults.compactMap { _, result in
            guard let record = try? result.get() else { return nil }
            return passwordEntryFromRecord(record)
        }
    }
    
    private func fetchFromSharedDatabase() async throws -> [PasswordEntry] {
        // Shared database requires fetching zones first, then querying each zone
        var entries: [PasswordEntry] = []
        
        let zones = try await sharedDatabase.allRecordZones()
        
        for zone in zones {
            let query = CKQuery(
                recordType: "PasswordEntry",
                predicate: NSPredicate(value: true)
            )
            let results = try await sharedDatabase.records(
                matching: query,
                inZoneWith: zone.zoneID
            )
            let zoneEntries = results.matchResults.compactMap { _, result -> PasswordEntry? in
                guard let record = try? result.get() else { return nil }
                return passwordEntryFromRecord(record)
            }
            entries.append(contentsOf: zoneEntries)
        }
        
        return entries
    }
    
    // MARK: - Delete Entry
    
    func deleteEntry(_ entry: PasswordEntry) async throws {
        let recordID = CKRecord.ID(recordName: entry.recordName)
        _ = try? await privateDatabase.deleteRecord(withID: recordID)
        _ = try? await sharedDatabase.deleteRecord(withID: recordID)
    }
    
    // MARK: - Sharing
    
    func createShare(for entry: PasswordEntry) async throws -> CKShare {
        let recordID = CKRecord.ID(recordName: entry.recordName)
        let record = try await privateDatabase.record(for: recordID)
        
        let share = CKShare(rootRecord: record)
        share[CKShare.SystemFieldKey.title] = "Password for \(entry.site)" as CKRecordValue
        share.publicPermission = .none
        
        _ = try await privateDatabase.modifyRecords(saving: [record, share], deleting: [])
        return share
    }
    
    func acceptShare(metadata: CKShare.Metadata) async throws {
        let acceptOp = CKAcceptSharesOperation(shareMetadatas: [metadata])
        return try await withCheckedThrowingContinuation { continuation in
            acceptOp.perShareResultBlock = { _, result in
                switch result {
                case .success: continuation.resume()
                case .failure(let error): continuation.resume(throwing: error)
                }
            }
            container.add(acceptOp)
        }
    }
    
    // MARK: - Helper
    
    private func passwordEntryFromRecord(_ record: CKRecord) -> PasswordEntry? {
        guard let site = record["site"] as? String,
              let username = record["username"] as? String,
              let password = record["password"] as? String,
              let dateCreated = record["dateCreated"] as? Date,
              let dateModified = record["dateModified"] as? Date,
              let entryIDString = record["entryID"] as? String,
              let entryID = UUID(uuidString: entryIDString) else { return nil }

        let url = record["url"] as? String ?? ""

        return PasswordEntry(
            id: entryID,
            site: site,
            url: url,
            username: username,
            password: password,
            dateCreated: dateCreated,
            dateModified: dateModified
        )
    }
}

