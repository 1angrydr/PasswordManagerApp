//
//  PasswordManagerApp.swift
//  PasswordManager
//

import SwiftUI
import CloudKit

@main
struct PasswordManagerApp: App {
    @StateObject private var authService = AuthService()
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                if authService.needsOnboarding {
                    OnboardingView(authService: authService)
                } else if !authService.isAuthenticated {
                    LockScreenView(authService: authService)
                } else {
                    CredentialListView()
                        .environmentObject(authService)
                        .onOpenURL { url in
                            handleIncomingURL(url)
                        }
                }
            }
        }
    }
    
    private func handleIncomingURL(_ url: URL) {
        guard url.scheme == "https" || url.scheme == "passwordmanager" else { return }
        
        let container = CKContainer.default()
        
        container.fetchShareMetadata(with: url) { metadata, error in
            if let error = error {
                print("❌ Error fetching share metadata: \(error.localizedDescription)")
                return
            }
            
            guard let metadata = metadata else {
                print("❌ No metadata returned")
                return
            }
            
            let acceptOp = CKAcceptSharesOperation(shareMetadatas: [metadata])
            
            acceptOp.perShareResultBlock = { metadata, result in
                switch result {
                case .success:
                    print("✅ Share accepted successfully!")
                case .failure(let error):
                    print("❌ Failed to accept share: \(error.localizedDescription)")
                }
            }
            
            container.add(acceptOp)
        }
    }
}
