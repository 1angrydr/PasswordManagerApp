//
//  LockScreenView.swift
//  PasswordManager
//

import SwiftUI

struct LockScreenView: View {
    @ObservedObject var authService: AuthService
    
    @State private var pin = ""
    @State private var showError = false
    @State private var shake = false
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.blue.opacity(0.8), Color.purple.opacity(0.8)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 40) {
                Spacer()
                
                // Logo
                VStack(spacing: 15) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.white)
                    Text("Password Manager")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
                
                Spacer()
                
                // PIN Display
                VStack(spacing: 20) {
                    Text("Enter PIN")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    HStack(spacing: 20) {
                        ForEach(0..<4) { index in
                            Circle()
                                .fill(index < pin.count ? Color.white : Color.white.opacity(0.3))
                                .frame(width: 20, height: 20)
                        }
                    }
                    .offset(x: shake ? -10 : 0)
                }
                
                // Number Pad
                VStack(spacing: 15) {
                    ForEach(0..<3) { row in
                        HStack(spacing: 15) {
                            ForEach(1..<4) { col in
                                let number = row * 3 + col
                                NumberButton(number: "\(number)") {
                                    addDigit(String(number))
                                }
                            }
                        }
                    }
                    
                    HStack(spacing: 15) {
                        if authService.biometricsAvailable() {
                            BiometricButton(type: authService.biometricType()) {
                                authService.authenticateWithBiometrics { success in
                                    if !success {
                                        triggerError()
                                    }
                                }
                            }
                        } else {
                            Color.clear.frame(width: 80, height: 80)
                        }
                        
                        NumberButton(number: "0") {
                            addDigit("0")
                        }
                        
                        Button(action: deleteDigit) {
                            Image(systemName: "delete.left.fill")
                                .font(.title)
                                .foregroundColor(.white)
                                .frame(width: 80, height: 80)
                        }
                    }
                }
                
                Spacer()
            }
            .padding()
        }
    }
    
    private func addDigit(_ digit: String) {
        guard pin.count < 4 else { return }
        pin += digit
        
        if pin.count == 4 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                verifyPIN()
            }
        }
    }
    
    private func deleteDigit() {
        if !pin.isEmpty {
            pin.removeLast()
        }
    }
    
    private func verifyPIN() {
        if authService.authenticateWithPIN(pin) {
            pin = ""
        } else {
            triggerError()
        }
    }
    
    private func triggerError() {
        pin = ""
        withAnimation(.easeInOut(duration: 0.1).repeatCount(3, autoreverses: true)) {
            shake = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            shake = false
        }
    }
}

struct NumberButton: View {
    let number: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(number)
                .font(.title)
                .fontWeight(.semibold)
                .foregroundColor(.white)
                .frame(width: 80, height: 80)
                .background(Color.white.opacity(0.2))
                .clipShape(Circle())
        }
    }
}

struct BiometricButton: View {
    let type: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(systemName: type == "Face ID" ? "faceid" : "touchid")
                .font(.title)
                .foregroundColor(.white)
                .frame(width: 80, height: 80)
                .background(Color.white.opacity(0.2))
                .clipShape(Circle())
        }
    }
}
