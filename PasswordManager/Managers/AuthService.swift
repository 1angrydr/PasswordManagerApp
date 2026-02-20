//
//  AuthService.swift
//  PasswordManager
//

import Foundation
import LocalAuthentication
import Security

class AuthService: ObservableObject {
    @Published var isAuthenticated = false
    @Published var needsOnboarding = true
    
    private let hasCompletedOnboardingKey = "hasCompletedOnboarding"
    
    init() {
        needsOnboarding = !UserDefaults.standard.bool(forKey: hasCompletedOnboardingKey)
    }
    
    // MARK: - Onboarding
    
    func completeOnboarding(username: String, password: String, pin: String) -> Bool {
        guard saveToKeychain(username: username, password: password, pin: pin) else {
            return false
        }
        UserDefaults.standard.set(true, forKey: hasCompletedOnboardingKey)
        needsOnboarding = false
        isAuthenticated = true
        return true
    }
    
    // MARK: - PIN Authentication
    
    func authenticateWithPIN(_ pin: String) -> Bool {
        guard let savedPIN = getFromKeychain(key: "userPIN") else {
            return false
        }
        if pin == savedPIN {
            isAuthenticated = true
            return true
        }
        return false
    }
    
    // MARK: - Biometric Authentication
    
    func authenticateWithBiometrics(completion: @escaping (Bool) -> Void) {
        let context = LAContext()
        var error: NSError?
        
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            completion(false)
            return
        }
        
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Unlock Password Manager") { success, error in
            DispatchQueue.main.async {
                if success {
                    self.isAuthenticated = true
                }
                completion(success)
            }
        }
    }
    
    func biometricsAvailable() -> Bool {
        let context = LAContext()
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
    }
    
    func biometricType() -> String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        
        switch context.biometryType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        default:
            return "Biometrics"
        }
    }
    
    // MARK: - Logout
    
    func logout() {
        isAuthenticated = false
    }
    
    // MARK: - Keychain Helpers
    
    private func saveToKeychain(username: String, password: String, pin: String) -> Bool {
        let credentials = [
            "username": username,
            "password": password,
            "userPIN": pin
        ]
        
        for (key, value) in credentials {
            let data = value.data(using: .utf8)!
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrAccount as String: key,
                kSecValueData as String: data
            ]
            
            SecItemDelete(query as CFDictionary)
            let status = SecItemAdd(query as CFDictionary, nil)
            
            if status != errSecSuccess {
                return false
            }
        }
        return true
    }
    
    private func getFromKeychain(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        return value
    }
}
