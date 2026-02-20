//
//  AddEditEntryView.swift
//  PasswordManager
//

import SwiftUI

struct AddEditEntryView: View {
    /// Called on save with the final field values. The parent handles manager operations.
    var onSave: (String, String, String, String) -> Void
    var onCancel: () -> Void

    let navigationTitle: String

    @State private var site: String
    @State private var url: String
    @State private var username: String
    @State private var password: String

    // Cached password-gen settings — completely disconnected from manager
    private let cachedSettings: PasswordSettings

    init(
        entry: PasswordEntry?,
        settings: PasswordSettings,
        onSave: @escaping (String, String, String, String) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.onSave = onSave
        self.onCancel = onCancel
        self.cachedSettings = settings
        self.navigationTitle = entry == nil ? "Add Password" : "Edit Password"
        _site = State(initialValue: entry?.site ?? "")
        _url = State(initialValue: entry?.url ?? "")
        _username = State(initialValue: entry?.username ?? "")
        _password = State(initialValue: entry?.password ?? "")
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Site")) {
                    TextField("Website or App", text: $site)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Section(header: Text("URL")) {
                    TextField("https://example.com", text: $url)
                        .autocapitalization(.none)
                        .keyboardType(.URL)
                        .disableAutocorrection(true)
                }

                Section(header: Text("Username")) {
                    TextField("Email or Username", text: $username)
                        .autocapitalization(.none)
                        .keyboardType(.emailAddress)
                        .disableAutocorrection(true)
                }

                Section(header: Text("Password")) {
                    TextField("Password", text: $password)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .font(.system(.body, design: .monospaced))

                    Button(action: {
                        password = generateLocalPassword()
                    }) {
                        Label("Generate Password", systemImage: "wand.and.stars")
                    }
                }

                Section {
                    Button(role: .destructive, action: {
                        site = ""
                        url = ""
                        username = ""
                        password = ""
                    }) {
                        Label("Clear All Fields", systemImage: "xmark.circle")
                    }
                }
            }
            .navigationTitle(navigationTitle)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(site, url, username, password)
                    }
                    .disabled(site.isEmpty || username.isEmpty || password.isEmpty)
                    .fontWeight(.bold)
                }
            }
        }
    }

    private func generateLocalPassword() -> String {
        let chars = cachedSettings.characterSet
        guard !chars.isEmpty else { return "" }
        return String((0..<cachedSettings.length).map { _ in chars.randomElement()! })
    }
}
