import AVFoundation
import SwiftUI
import UIKit
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self

        // Configure high-performance shared HTTP/image cache (48MB RAM / 200MB disk)
        URLCache.shared = URLCache(
            memoryCapacity: 48 * 1024 * 1024,
            diskCapacity: 200 * 1024 * 1024,
            diskPath: "VeritasURLCache"
        )

        // Configure translucent edge-to-edge navigation bar appearance
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithDefaultBackground()
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        let scrollAppearance = UINavigationBarAppearance()
        scrollAppearance.configureWithTransparentBackground()
        UINavigationBar.appearance().scrollEdgeAppearance = scrollAppearance

        // Prepare audio playback category off the main thread WITHOUT activating the session
        // at launch so user's existing background music/podcasts are never interrupted.
        Task.detached(priority: .utility) {
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .spokenAudio)
            } catch {
                // Non-fatal on simulator
            }
        }
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Task { @MainActor in
            PushManager.shared.didRegister(deviceToken: deviceToken)
        }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        // Expected on Simulator
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        if let urlStr = (userInfo["url"] as? String) ?? (userInfo["deepLink"] as? String),
           let url = URL(string: urlStr) {
            Task { @MainActor in
                PushManager.shared.handleIncomingURL(url)
            }
        }
        completionHandler()
    }
}

@main
struct VeritasApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    Task { @MainActor in
                        if let scheme = url.scheme?.lowercased(),
                           scheme == AuthManager.shared.oauthCallbackScheme.lowercased() || scheme == "veritas" {
                            let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
                            if comps?.queryItems?.contains(where: { $0.name == "access_token" || $0.name == "token" }) == true {
                                await AuthManager.shared.handleOAuthCallback(url)
                                return
                            }
                        }
                        PushManager.shared.handleIncomingURL(url)
                    }
                }
        }
    }
}
