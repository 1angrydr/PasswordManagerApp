import Foundation
import SwiftData
import CryptoKit
import SwiftUI

@Model
final class UserProfile {
    var id: UUID
    var name: String
    var colorHex: String
    var pinHash: String?
    var useBiometrics: Bool
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Credential.owner)
    var ownedCredentials: [Credential] = []

    @Relationship(deleteRule: .cascade, inverse: \SharedCredential.sharedByUser)
    var sharedByMe: [SharedCredential] = []

    @Relationship(deleteRule: .cascade, inverse: \SharedCredential.sharedWithUser)
    var sharedWithMe: [SharedCredential] = []

    init(name: String, colorHex: String, pin: String? = nil, useBiometrics: Bool = true) {
        self.id = UUID()
        self.name = name
        self.colorHex = colorHex
        self.useBiometrics = useBiometrics
        self.createdAt = Date()

        if let pin {
            let data = Data(pin.utf8)
            let hash = SHA256.hash(data: data)
            self.pinHash = hash.compactMap { String(format: "%02x", $0) }.joined()
        }
    }

    func verifyPin(_ pin: String) -> Bool {
        guard let pinHash else { return true }
        let data = Data(pin.utf8)
        let hash = SHA256.hash(data: data)
        let inputHash = hash.compactMap { String(format: "%02x", $0) }.joined()
        return inputHash == pinHash
    }

    func setPin(_ pin: String?) {
        if let pin {
            let data = Data(pin.utf8)
            let hash = SHA256.hash(data: data)
            self.pinHash = hash.compactMap { String(format: "%02x", $0) }.joined()
        } else {
            self.pinHash = nil
        }
    }

    var color: Color {
        Color(hex: colorHex) ?? .blue
    }

    var initial: String {
        String(name.prefix(1)).uppercased()
    }
}

// MARK: - Color Hex Extension

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")

        guard hexSanitized.count == 6 else { return nil }

        var rgb: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgb)

        self.init(
            red: Double((rgb & 0xFF0000) >> 16) / 255.0,
            green: Double((rgb & 0x00FF00) >> 8) / 255.0,
            blue: Double(rgb & 0x0000FF) / 255.0
        )
    }
}
