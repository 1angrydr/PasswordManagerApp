//
//  CSVImporter.swift
//  PasswordManager
//

import Foundation
import UniformTypeIdentifiers

struct CSVImporter {

    /// Parses an Apple Passwords CSV file and returns PasswordEntry array.
    /// Apple format: Title,URL,Username,Password,Notes,OTPAuth
    /// We map: Title→site, URL→url, Username→username, Password→password
    static func importApplePasswords(from data: Data) throws -> [PasswordEntry] {
        guard let content = String(data: data, encoding: .utf8) else {
            throw CSVImportError.invalidEncoding
        }

        let rows = parseCSV(content)

        guard rows.count > 1 else {
            throw CSVImportError.emptyFile
        }

        // Normalize headers to lowercase for flexible matching
        let headers = rows[0].map { $0.trimmingCharacters(in: .whitespaces).lowercased() }

        guard let titleIdx = headers.firstIndex(of: "title"),
              let urlIdx = headers.firstIndex(of: "url"),
              let usernameIdx = headers.firstIndex(of: "username"),
              let passwordIdx = headers.firstIndex(of: "password") else {
            throw CSVImportError.missingHeaders
        }

        let maxIdx = max(titleIdx, urlIdx, usernameIdx, passwordIdx)

        var entries: [PasswordEntry] = []
        let now = Date()

        for i in 1..<rows.count {
            let cols = rows[i]
            guard cols.count > maxIdx else { continue }

            let title = cols[titleIdx].trimmingCharacters(in: .whitespaces)
            let urlValue = cols[urlIdx].trimmingCharacters(in: .whitespaces)
            let username = cols[usernameIdx].trimmingCharacters(in: .whitespaces)
            let password = cols[passwordIdx].trimmingCharacters(in: .whitespaces)

            // Skip rows where all key fields are empty
            guard !title.isEmpty || !username.isEmpty || !password.isEmpty else { continue }

            let entry = PasswordEntry(
                site: title,
                url: urlValue,
                username: username,
                password: password,
                dateCreated: now,
                dateModified: now
            )
            entries.append(entry)
        }

        guard !entries.isEmpty else {
            throw CSVImportError.noValidEntries
        }

        return entries
    }

    // MARK: - CSV Parser (handles quoted fields with commas and newlines)

    private static func parseCSV(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var inQuotes = false
        let chars = Array(text)
        var i = 0

        while i < chars.count {
            let c = chars[i]

            if inQuotes {
                if c == "\"" {
                    // Check for escaped quote ""
                    if i + 1 < chars.count && chars[i + 1] == "\"" {
                        currentField.append("\"")
                        i += 2
                        continue
                    } else {
                        inQuotes = false
                        i += 1
                        continue
                    }
                } else {
                    currentField.append(c)
                    i += 1
                    continue
                }
            }

            // Not in quotes
            if c == "\"" {
                inQuotes = true
                i += 1
            } else if c == "," {
                currentRow.append(currentField)
                currentField = ""
                i += 1
            } else if c == "\r" {
                // Handle \r\n or lone \r
                currentRow.append(currentField)
                currentField = ""
                if !currentRow.allSatisfy({ $0.isEmpty }) || currentRow.count > 1 {
                    rows.append(currentRow)
                }
                currentRow = []
                if i + 1 < chars.count && chars[i + 1] == "\n" {
                    i += 2
                } else {
                    i += 1
                }
            } else if c == "\n" {
                currentRow.append(currentField)
                currentField = ""
                if !currentRow.allSatisfy({ $0.isEmpty }) || currentRow.count > 1 {
                    rows.append(currentRow)
                }
                currentRow = []
                i += 1
            } else {
                currentField.append(c)
                i += 1
            }
        }

        // Don't forget the last field/row
        currentRow.append(currentField)
        if !currentRow.allSatisfy({ $0.isEmpty }) || currentRow.count > 1 {
            rows.append(currentRow)
        }

        return rows
    }
}

// MARK: - Errors

enum CSVImportError: LocalizedError {
    case invalidEncoding
    case emptyFile
    case missingHeaders
    case noValidEntries

    var errorDescription: String? {
        switch self {
        case .invalidEncoding:
            return "Could not read the file. Make sure it's a valid CSV text file."
        case .emptyFile:
            return "The file is empty or has no data rows."
        case .missingHeaders:
            return "Missing required headers. Apple Passwords CSV needs: Title, URL, Username, Password."
        case .noValidEntries:
            return "No valid password entries found in the file."
        }
    }
}
