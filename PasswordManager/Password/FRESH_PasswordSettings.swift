//
//  PasswordSettings.swift
//  PasswordManager
//

import Foundation

struct PasswordSettings: Codable {
    var length: Int = 16
    var includeUppercase: Bool = true
    var includeLowercase: Bool = true
    var includeNumbers: Bool = true
    var includeSymbols: Bool = true
    
    var characterSet: String {
        var chars = ""
        if includeLowercase { chars += "abcdefghijklmnopqrstuvwxyz" }
        if includeUppercase { chars += "ABCDEFGHIJKLMNOPQRSTUVWXYZ" }
        if includeNumbers { chars += "0123456789" }
        if includeSymbols { chars += "!@#$%^&*()_+-=[]{}|;:,.<>?" }
        return chars
    }
}
