//
//  PasswordEntry.swift
//  PasswordManager
//

import Foundation

struct PasswordEntry: Identifiable, Codable {
    var id = UUID()
    var site: String
    var url: String = ""
    var username: String
    var password: String
    var dateCreated: Date = Date()
    var dateModified: Date = Date()

    var recordName: String {
        id.uuidString
    }
}
