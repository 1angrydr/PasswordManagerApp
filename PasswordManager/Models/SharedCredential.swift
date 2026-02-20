import Foundation
import SwiftData

@Model
final class SharedCredential {
    var id: UUID
    var credential: Credential?
    var sharedByUser: UserProfile?
    var sharedWithUser: UserProfile?
    var sharedAt: Date

    init(credential: Credential, sharedByUser: UserProfile, sharedWithUser: UserProfile) {
        self.id = UUID()
        self.credential = credential
        self.sharedByUser = sharedByUser
        self.sharedWithUser = sharedWithUser
        self.sharedAt = Date()
    }
}
