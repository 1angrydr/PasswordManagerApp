import Foundation
import SwiftData

@Model
final class Credential {
    var id: UUID
    var siteName: String
    var username: String
    var keychainID: String
    var createdAt: Date
    var updatedAt: Date

    // Owner relationship
    var owner: UserProfile?

    // Apple Passwords import fields
    var url: String?
    var notes: String?

    // Sharing relationship
    @Relationship(deleteRule: .cascade, inverse: \SharedCredential.credential)
    var shares: [SharedCredential] = []

    init(siteName: String, username: String, keychainID: String, owner: UserProfile? = nil, url: String? = nil, notes: String? = nil) {
        self.id = UUID()
        self.siteName = siteName
        self.username = username
        self.keychainID = keychainID
        self.createdAt = Date()
        self.updatedAt = Date()
        self.owner = owner
        self.url = url
        self.notes = notes
    }
}
