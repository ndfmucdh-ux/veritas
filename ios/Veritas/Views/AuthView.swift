import SwiftUI

struct AuthView: View {
    @ObservedObject var auth = AuthManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var isSignUp: Bool = false
    @State private var awaitingOTP: Bool = false
    @State private var fullName: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var otpCode: String = ""
    @State private var resetSentMessage: String? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    // Brand mark
                    VStack(spacing: 12) {
                        Image("BrandIcon")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 76, height: 76)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .shadow(color: VeritasPalette.gold.opacity(0.3), radius: 16, y: 6)

                        Text("Welcome to Veritas")
                            .font(.system(size: 28, weight: .semibold, design: .serif))
                            .foregroundStyle(VeritasPalette.foreground)

                        Text(awaitingOTP ? "Enter the verification code sent to your email" : (isSignUp ? "Create your free account to sync across devices" : "Sign in to sync highlights, prayers, plans & AI Guide"))
                            .font(.subheadline)
                            .foregroundStyle(VeritasPalette.muted)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 12)

                    if !awaitingOTP {
                        // Google OAuth (native ASWebAuthenticationSession)
                        Button {
                            auth.signInWithOAuth(provider: "google")
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "g.circle.fill")
                                    .font(.title3)
                                Text("Continue with Google")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(VeritasPalette.card)
                            .foregroundStyle(VeritasPalette.foreground)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(VeritasPalette.hairline, lineWidth: 1)
                            )
                        }
                        .disabled(auth.isLoading)

                        HStack {
                            Rectangle().fill(VeritasPalette.hairline).frame(height: 1)
                            Text("or")
                                .font(.caption)
                                .foregroundStyle(VeritasPalette.muted)
                                .padding(.horizontal, 8)
                            Rectangle().fill(VeritasPalette.hairline).frame(height: 1)
                        }
                    }

                    // Form
                    VStack(spacing: 14) {
                        if awaitingOTP {
                            field(title: "Verification Code", icon: "number.circle", text: $otpCode, isSecure: false, keyboard: .numberPad)
                        } else {
                            if isSignUp {
                                field(title: "Full Name", icon: "person", text: $fullName, isSecure: false, keyboard: .default)
                            }
                            field(title: "Email", icon: "envelope", text: $email, isSecure: false, keyboard: .emailAddress)
                            field(title: "Password", icon: "lock", text: $password, isSecure: true, keyboard: .default)
                        }
                    }

                    if let error = auth.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(VeritasPalette.softRed)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if let resetSentMessage {
                        Text(resetSentMessage)
                            .font(.footnote)
                            .foregroundStyle(VeritasPalette.sage)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Submit Button
                    Button {
                        Task {
                            if awaitingOTP {
                                await auth.verifyOTP(email: email, code: otpCode)
                            } else if isSignUp {
                                let needsOTP = await auth.registerWithEmail(email: email, password: password, fullName: fullName)
                                if needsOTP { awaitingOTP = true }
                            } else {
                                await auth.loginWithEmail(email: email, password: password)
                            }
                        }
                    } label: {
                        Group {
                            if auth.isLoading {
                                ProgressView().tint(.black)
                            } else {
                                Text(awaitingOTP ? "Verify Email" : (isSignUp ? "Create Account" : "Sign In"))
                                    .font(.headline)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(VeritasPalette.gold)
                        .foregroundStyle(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .disabled(auth.isLoading || email.trimmingCharacters(in: .whitespaces).isEmpty)

                    if !awaitingOTP {
                        HStack {
                            Button(isSignUp ? "Already have an account? Sign In" : "New here? Create an account") {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    isSignUp.toggle()
                                    auth.errorMessage = nil
                                }
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(VeritasPalette.gold)
                        }

                        if !isSignUp {
                            Button {
                                Task {
                                    guard !email.trimmingCharacters(in: .whitespaces).isEmpty else {
                                        auth.errorMessage = "Enter your email first to reset your password."
                                        return
                                    }
                                    try? await Base44Client.shared.requestPasswordReset(email: email)
                                    resetSentMessage = "If an account exists for \(email), a reset link has been sent."
                                }
                            } label: {
                                Text("Forgot password?")
                                    .font(.footnote.weight(.medium))
                                    .underline(false)
                                    .foregroundStyle(VeritasPalette.muted)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
            .background(VeritasPalette.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Text(LocalizationManager.shared.s("done"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: false, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func field(title: String, icon: String, text: Binding<String>, isSecure: Bool, keyboard: UIKeyboardType) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(VeritasPalette.muted)
                .frame(width: 20)
            if isSecure {
                SecureField(title, text: text)
                    .textContentType(.password)
            } else {
                TextField(title, text: text)
                    .keyboardType(keyboard)
                    .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                    .autocorrectionDisabled(keyboard == .emailAddress)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(VeritasPalette.card)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(VeritasPalette.hairline, lineWidth: 1)
        )
    }
}
