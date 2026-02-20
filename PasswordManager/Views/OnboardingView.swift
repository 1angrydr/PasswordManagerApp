//
//  OnboardingView.swift
//  PasswordManager
//

import SwiftUI

struct OnboardingView: View {
    @ObservedObject var authService: AuthService
    
    @State private var username = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var pin = ""
    @State private var confirmPIN = ""
    @State private var currentStep = 1
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.blue.opacity(0.3), Color.purple.opacity(0.3)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // Logo/Title
                VStack(spacing: 10) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.black)
                    Text("Password Manager")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.black)
                    Text("Secure Setup")
                        .font(.headline)
                        .foregroundColor(.black.opacity(0.7))
                }
                
                Spacer()
                
                // Steps
                if currentStep == 1 {
                    step1View
                } else if currentStep == 2 {
                    step2View
                } else {
                    step3View
                }
                
                Spacer()
                
                // Progress Indicator
                HStack(spacing: 8) {
                    ForEach(1...3, id: \.self) { step in
                        Circle()
                            .fill(step == currentStep ? Color.black : Color.black.opacity(0.3))
                            .frame(width: 10, height: 10)
                    }
                }
                .padding(.bottom, 40)
            }
            .padding()
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private var step1View: some View {
        VStack(spacing: 20) {
            Text("Create Your Account")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.black)
            
            VStack(spacing: 15) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Username")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.black)
                    TextField("Enter username", text: $username)
                        .textFieldStyle(RoundedTextFieldStyle())
                        .autocapitalization(.none)
                }
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("Password")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.black)
                    SecureField("Enter password", text: $password)
                        .textFieldStyle(RoundedTextFieldStyle())
                }
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("Confirm Password")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.black)
                    SecureField("Re-enter password", text: $confirmPassword)
                        .textFieldStyle(RoundedTextFieldStyle())
                }
            }
            
            Button(action: validateStep1) {
                Text("Continue")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.black)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                    .fontWeight(.semibold)
            }
            .disabled(username.isEmpty || password.isEmpty || confirmPassword.isEmpty)
            .opacity(username.isEmpty || password.isEmpty || confirmPassword.isEmpty ? 0.5 : 1)
        }
        .padding()
    }
    
    private var step2View: some View {
        VStack(spacing: 20) {
            Text("Create Your PIN")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.black)
            
            Text("You'll use this 4-digit PIN to quickly unlock the app")
                .font(.subheadline)
                .foregroundColor(.black.opacity(0.7))
                .multilineTextAlignment(.center)
            
            VStack(spacing: 15) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("4-Digit PIN")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.black)
                    SecureField("Enter 4 digits", text: $pin)
                        .textFieldStyle(RoundedTextFieldStyle())
                        .keyboardType(.numberPad)
                }
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("Confirm PIN")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.black)
                    SecureField("Re-enter 4 digits", text: $confirmPIN)
                        .textFieldStyle(RoundedTextFieldStyle())
                        .keyboardType(.numberPad)
                }
            }
            
            Button(action: validateStep2) {
                Text("Continue")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.black)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                    .fontWeight(.semibold)
            }
            .disabled(pin.count != 4 || confirmPIN.count != 4)
            .opacity(pin.count != 4 || confirmPIN.count != 4 ? 0.5 : 1)
            
            Button(action: { currentStep = 1 }) {
                Text("Back")
                    .foregroundColor(.black.opacity(0.7))
            }
        }
        .padding()
    }
    
    private var step3View: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(.black)
            
            Text("All Set!")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.black)
            
            Text("Your password manager is ready to use")
                .font(.subheadline)
                .foregroundColor(.black.opacity(0.7))
                .multilineTextAlignment(.center)
            
            Button(action: completeOnboarding) {
                Text("Get Started")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.black)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                    .fontWeight(.semibold)
            }
            .padding(.top, 20)
        }
        .padding()
    }
    
    private func validateStep1() {
        if password != confirmPassword {
            errorMessage = "Passwords don't match"
            showError = true
            return
        }
        if password.count < 8 {
            errorMessage = "Password must be at least 8 characters"
            showError = true
            return
        }
        currentStep = 2
    }
    
    private func validateStep2() {
        if pin != confirmPIN {
            errorMessage = "PINs don't match"
            showError = true
            return
        }
        if pin.count != 4 {
            errorMessage = "PIN must be exactly 4 digits"
            showError = true
            return
        }
        currentStep = 3
    }
    
    private func completeOnboarding() {
        if authService.completeOnboarding(username: username, password: password, pin: pin) {
            // Success - auth service will update state
        } else {
            errorMessage = "Failed to save credentials. Please try again."
            showError = true
        }
    }
}

struct RoundedTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding()
            .background(Color.white.opacity(0.9))
            .cornerRadius(12)
            .foregroundColor(.black)
    }
}

