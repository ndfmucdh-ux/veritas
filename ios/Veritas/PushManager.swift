import Foundation
import UIKit
import UserNotifications

@MainActor
final class PushManager: NSObject, ObservableObject {
    static let shared = PushManager()

    @Published private(set) var deviceTokenHex: String?
    @Published var pendingDeepLinkURL: URL?

    func requestPermissionAndRegister() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            guard granted else { return }
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }

    /// Schedules real local iOS daily devotional, reading plan & prayer notifications using UNCalendarNotificationTrigger.
    func scheduleLocalDevotionalReminders(
        votdEnabled: Bool,
        votdHour: Int,
        planEnabled: Bool = true,
        prayerEnabled: Bool,
        prayerHour: Int,
        quietMode: Bool,
        language: AppLanguage
    ) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["veritas_daily_votd", "veritas_daily_plan", "veritas_daily_prayer"])
        guard !quietMode else { return }

        let es = (language == .es)
        if votdEnabled {
            let content = UNMutableNotificationContent()
            content.title = es ? "Veritas · Versículo del Día" : "Veritas · Verse of the Day"
            content.body = es ? "Comienza tu mañana en la Palabra del Padre." : "Begin your morning anchored in the Father's Word."
            content.sound = .default
            var comps = DateComponents()
            comps.hour = votdHour
            comps.minute = 0
            let req = UNNotificationRequest(identifier: "veritas_daily_votd", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true))
            center.add(req)
        }

        if planEnabled {
            let content = UNMutableNotificationContent()
            content.title = es ? "Veritas · Tu Plan de Lectura" : "Veritas · Your Reading Plan"
            content.body = es ? "Toma unos minutos hoy para continuar tu plan devocional." : "Take a quiet moment today to continue your devotional plan."
            content.sound = .default
            var comps = DateComponents()
            comps.hour = min(max(votdHour + 5, 9), 18)
            comps.minute = 0
            let req = UNNotificationRequest(identifier: "veritas_daily_plan", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true))
            center.add(req)
        }

        if prayerEnabled {
            let content = UNMutableNotificationContent()
            content.title = es ? "Veritas · Momento de Oración" : "Veritas · Evening Prayer"
            content.body = es ? "Haz una pausa para agradecer y descansar en Su paz." : "Pause to give thanks and rest in His peace tonight."
            content.sound = .default
            var comps = DateComponents()
            comps.hour = prayerHour
            comps.minute = 0
            let req = UNNotificationRequest(identifier: "veritas_daily_prayer", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true))
            center.add(req)
        }
    }

    func didRegister(deviceToken: Data) {
        let hex = deviceToken.map { String(format: "%02x", $0) }.joined()
        self.deviceTokenHex = hex
        UserDefaults.standard.set(hex, forKey: "veritas_apns_token")

        let config = BrandConfig.shared
        guard config.pushRegistrationMode == "base44",
              let endpoint = URL(string: "\(config.pushApiUrl)/api/apps/\(config.pushAppId)/push/register")
        else { return }

        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = Base44Client.shared.accessToken, !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let payload: [String: Any] = [
            "token": hex,
            "platform": "ios",
            "bundleId": Bundle.main.bundleIdentifier ?? "",
            "appVersion": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "3.0.0"
        ]
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        URLSession.shared.dataTask(with: req).resume()
    }

    func handleIncomingURL(_ url: URL) {
        let config = BrandConfig.shared
        if let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http" {
            pendingDeepLinkURL = url
            return
        }
        var components = URLComponents(url: config.appUrl, resolvingAgainstBaseURL: false)
        let incoming = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let rawHost = incoming?.host?.lowercased() ?? ""
        if rawHost != "auth-callback" {
            let combinedPath = [incoming?.host, incoming?.path]
                .compactMap { $0 }
                .filter { !$0.isEmpty }
                .joined(separator: "/")
            if !combinedPath.isEmpty {
                components?.path = "/" + combinedPath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            }
        }
        components?.queryItems = incoming?.queryItems
        if let resolved = components?.url {
            pendingDeepLinkURL = resolved
        }
    }
}
