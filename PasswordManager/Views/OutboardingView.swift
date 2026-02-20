//
//  OnboardingView.swift
//  PasswordManager
//

import SwiftUI

struct OnboardingView: View {
    @ObservedObject var authService: AuthService
    @FocusState private var focusedField: Field?
    
    @State private var username = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var pin = ""
    @State private var confirmPIN = ""
    @State private var currentStep = 1
    @State private var showError = false
    @State private var errorMessage = ""
    
    enum Field: Hashable {
        case username, password, confirmPassword, pin, confirmPIN
    }
    
    var body: some View {
        ZStack {
            Color(red: 0.4, green: 0.1, blue: 0.2)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                VStack(spacing: 10) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.white)
                    Text("Password Manager")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    Text("Secure Setup")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.8))
                }
                
                Spacer()
                
                if currentStep == 1 {
                    step1View
                } else if currentStep == 2 {
                    step2View
                } else {
                    step3View
                }
                
                Spacer()
                
                HStack(spacing: 8) {
                    ForEach(1...3, id: \.self) { step in
                        Circle()
                            .fill(step == currentStep ? Color.white : Color.white.opacity(0.3))
                            .frame(width: 10, height: 10)
                    }
                }
                .padding(.bottom, 40)
            }
            .padding()
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedField = nil
                    }
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
        .onTapGesture {
            focusedField = nil
        }
    }
    
    private var step1View: some View {
        VStack(spacing: 20) {
            Text("Create Your Account")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            
            Text("This is your MASTER password for this app only")
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
            
            VStack(spacing: 15) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Username")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                    TextField("Enter username", text: $username)
                        .textFieldStyle(CompactTextFieldStyle())
                        .autocapitalization(.none)
                        .focused($focusedField, equals: .username)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .password }
                }
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("Password")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                    SecureField("Enter password", text: $password)
                        .textFieldStyle(CompactTextFieldStyle())
                        .focused($focusedField, equals: .password)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .confirmPassword }
                }
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("Confirm Password")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                    SecureField("Re-enter password", text: $confirmPassword)
                        .textFieldStyle(CompactTextFieldStyle())
                        .focused($focusedField, equals: .confirmPassword)
                        .submitLabel(.done)
                        .onSubmit { focusedField = nil }
                }
            }
            
            Button(action: {
                focusedField = nil
                validateStep1()
            }) {
                Text("Continue")
                    .font(.body)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white)
                    .foregroundColor(Color(red: 0.4, green: 0.1, blue: 0.2))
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
                .foregroundColor(.white)
            
            Text("You'll use this 4-digit PIN to quickly unlock the app")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
            
            VStack(spacing: 15) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("4-Digit PIN")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                    SecureField("Enter 4 digits", text: $pin)
                        .textFieldStyle(CompactTextFieldStyle())
                        .keyboardType(.numberPad)
                        .focused($focusedField, equals: .pin)
                        .onChange(of: pin) { oldValue, newValue in
                            if newValue.count > 4 {
                                pin = String(newValue.prefix(4))
                            }
                            if newValue.count == 4 {
                                focusedField = .confirmPIN
                            }
                        }
                }
                
                VStack(alignment: .leading, spacing: 5) {
                    Text("Confirm PIN")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                    SecureField("Re-enter 4 digits", text: $confirmPIN)
                        .textFieldStyle(CompactTextFieldStyle())
                        .keyboardType(.numberPad)
                        .focused($focusedField, equals: .confirmPIN)
                        .onChange(of: confirmPIN) { oldValue, newValue in
                            if newValue.count > 4 {
                                confirmPIN = String(newValue.prefix(4))
                            }
                            if newValue.count == 4 {
                                focusedField = nil
                            }
                        }
                }
            }
            
            Button(action: {
                focusedField = nil
                validateStep2()
            }) {
                Text("Continue")
                    .font(.body)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white)
                    .foregroundColor(Color(red: 0.4, green: 0.1, blue: 0.2))
                    .cornerRadius(12)
                    .fontWeight(.semibold)
            }
            .disabled(pin.count != 4 || confirmPIN.count != 4)
            .opacity(pin.count != 4 || confirmPIN.count != 4 ? 0.5 : 1)
            
            Button(action: {
                focusedField = nil
                currentStep = 1
            }) {
                Text("Back")
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding()
    }
    
    private var step3View: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(.white)
            
            Text("All Set!")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text("Your password manager is ready to use")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
            
            Button(action: completeOnboarding) {
                Text("Get Started")
                    .font(.body)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white)
                    .foregroundColor(Color(red: 0.4, green: 0.1, blue: 0.2))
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
            // Success
        } else {
            errorMessage = "Failed to save credentials. Please try again."
            showError = true
        }
    }
}

struct CompactTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .font(.body)
            .background(Color.white.opacity(0.95))
            .cornerRadius(10)
            .foregroundColor(.black)
    }
}

