import AuthenticationServices
import Foundation
import SwiftUI
import UIKit

@MainActor
final class AuthManager: NSObject, ObservableObject {
    static let shared = AuthManager()

    @Published var user: VeritasUser? = nil
    @Published var isAuthenticated: Bool = false
    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil
    @Published var showAuthSheet: Bool = false
    /// Kept silent (never fetched or displayed) so AssistantView compiles without modification.
    var userXP: UserXPItem? = nil

    private var authSession: ASWebAuthenticationSession?

    private override init() {
        super.init()
        // Instant cold-launch restore from Keychain-backed cached user JSON so profile appears immediately even offline
        if let token = KeychainStore.read(forKey: "base44_access_token"), !token.isEmpty,
           let cachedUserJSON = KeychainStore.read(forKey: "base44_cached_user"),
           let data = cachedUserJSON.data(using: .utf8),
           let cached = try? JSONDecoder().decode(VeritasUser.self, from: data) {
            self.user = cached
            self.isAuthenticated = true
        }
        Task { await restoreSession() }
    }

    private func cacheUserLocally(_ user: VeritasUser) {
        if let data = try? JSONEncoder().encode(user), let str = String(data: data, encoding: .utf8) {
            KeychainStore.save(str, forKey: "base44_cached_user")
        }
    }

    var oauthCallbackScheme: String {
        Bundle.main.bundleIdentifier ?? "com.base69f67135f4b5e8717434ca7b.app"
    }

    func restoreSession() async {
        guard let token = KeychainStore.read(forKey: "base44_access_token"), !token.isEmpty else {
            self.user = nil
            self.isAuthenticated = false
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let me = try await Base44Client.shared.fetchMe()
            self.user = me
            self.isAuthenticated = true
            cacheUserLocally(me)
            await UserProfileSyncManager.shared.hydrateUserProfile(user: me)
        } catch Base44Error.unauthorized {
            KeychainStore.delete(forKey: "base44_access_token")
            KeychainStore.delete(forKey: "base44_cached_user")
            self.user = nil
            self.isAuthenticated = false
        } catch {
            // Offline: hydrate persistent local profile for cached user so app works 100% offline
            if let cached = self.user {
                await UserProfileSyncManager.shared.hydrateUserProfile(user: cached)
            }
        }
    }

    func loginWithEmail(email: String, password: String) async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            let res = try await Base44Client.shared.loginWithEmail(email: email, password: password)
            guard let token = res.resolvedToken, !token.isEmpty else {
                errorMessage = res.detail ?? res.error ?? res.message ?? "Sign in failed. Please check your credentials."
                return
            }
            KeychainStore.save(token, forKey: "base44_access_token")
            if let u = res.user {
                self.user = u
            } else {
                self.user = try? await Base44Client.shared.fetchMe()
            }
            if let u = self.user {
                cacheUserLocally(u)
                await UserProfileSyncManager.shared.hydrateUserProfile(user: u)
            }
            self.isAuthenticated = true
            self.showAuthSheet = false
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func registerWithEmail(email: String, password: String, fullName: String) async -> Bool {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            let res = try await Base44Client.shared.registerWithEmail(email: email, password: password, fullName: fullName)
            if let token = res.resolvedToken, !token.isEmpty {
                KeychainStore.save(token, forKey: "base44_access_token")
                if let u = res.user {
                    self.user = u
                } else {
                    self.user = try? await Base44Client.shared.fetchMe()
                }
                if let u = self.user {
                    cacheUserLocally(u)
                    await UserProfileSyncManager.shared.hydrateUserProfile(user: u)
                }
                self.isAuthenticated = true
                self.showAuthSheet = false
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                return false // no OTP step needed
            }
            return true // OTP verification step needed
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func verifyOTP(email: String, code: String) async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            let res = try await Base44Client.shared.verifyOTP(email: email, otpCode: code)
            if let token = res.resolvedToken, !token.isEmpty {
                KeychainStore.save(token, forKey: "base44_access_token")
                if let u = res.user {
                    self.user = u
                } else {
                    self.user = try? await Base44Client.shared.fetchMe()
                }
                if let u = self.user {
                    cacheUserLocally(u)
                    await UserProfileSyncManager.shared.hydrateUserProfile(user: u)
                }
                self.isAuthenticated = true
                self.showAuthSheet = false
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } else {
                errorMessage = res.detail ?? res.error ?? "Invalid verification code."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signInWithOAuth(provider: String = "google") {
        errorMessage = nil
        let providerPath = provider == "google" ? "" : "/\(provider)"
        // Base44 validates `from_url` against the app's registered HTTPS domain (luxveritas.app).
        // Using iOS 17.4+ ASWebAuthenticationSession.Callback.https(host:path:) paired with
        // luxveritas.app's live Apple App Site Association (AASA) passes Base44's domain check
        // AND captures the ?access_token=... callback cleanly without "Invalid redirect domain".
        let appHost = BrandConfig.shared.primaryHost
        let returnURL = "https://\(appHost)/"
        var components = URLComponents(string: "\(Base44Client.shared.baseOrigin)/api/apps/auth\(providerPath)/login")
        components?.queryItems = [
            URLQueryItem(name: "app_id", value: Base44Client.shared.appId),
            URLQueryItem(name: "from_url", value: returnURL)
        ]
        guard let url = components?.url else {
            errorMessage = "Unable to start sign-in."
            return
        }

        authSession?.cancel()
        isLoading = true
        let callback = ASWebAuthenticationSession.Callback.https(host: appHost, path: "/")
        let session = ASWebAuthenticationSession(url: url, callback: callback) { [weak self] callbackURL, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.authSession = nil
                if let callbackURL {
                    await self.handleOAuthCallback(callbackURL)
                } else {
                    self.isLoading = false
                    if let nsErr = error as NSError?, nsErr.code != ASWebAuthenticationSessionError.canceledLogin.rawValue {
                        self.errorMessage = error?.localizedDescription
                    }
                }
            }
        }
        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = false
        self.authSession = session
        session.start()
    }

    func handleOAuthCallback(_ url: URL) async {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let items = components?.queryItems ?? []
        if let token = items.first(where: { $0.name == "access_token" || $0.name == "token" })?.value, !token.isEmpty {
            KeychainStore.save(token, forKey: "base44_access_token")
            await restoreSession()
            if isAuthenticated {
                showAuthSheet = false
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        } else {
            isLoading = false
            errorMessage = "Sign-in did not return a session token. Please try again."
        }
    }

    func signOut() {
        // Persist & flush outgoing user's profile/cloud prefs BEFORE deleting Keychain token, then cleanly reset to guest
        UserProfileSyncManager.shared.prepareAndResetForSignOut()
        AudioPlayerManager.shared.stop()
        KeychainStore.delete(forKey: "base44_access_token")
        KeychainStore.delete(forKey: "base44_cached_user")
        user = nil
        userXP = nil
        isAuthenticated = false
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}

extension AuthManager: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let activeScene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        if let window = activeScene?.windows.first(where: { $0.isKeyWindow }) ?? activeScene?.windows.first {
            return window
        }
        return ASPresentationAnchor()
    }
}
