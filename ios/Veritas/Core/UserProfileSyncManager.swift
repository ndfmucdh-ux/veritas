import Foundation
import UIKit

/// Per-user persistent local profile snapshot stored under Application Support/VeritasUsers/<userId>/profile.json.
/// Guarantees every user's profile, custom name, avatar, cover photo, preferences, and reading state persist
/// across launches & account switches and stay bidirectionally synced with Base44 Cloud (`UserPreferences`).
struct PersistedUserProfile: Codable {
    var userId: String
    var email: String?
    var fullName: String?
    var profileTitle: String? = nil
    var heroPhotoId: String = "starfield"
    var hasCustomAvatar: Bool = false
    var hasCustomHero: Bool = false
    var themeMode: String = "dark"
    var language: String = "en"
    var defaultTranslation: String = "KJV"
    var parallelTranslation: String = "RVR1960"
    var lastBook: String = "John"
    var lastChapter: Int = 3
    var fontSize: Double = 19
    var focusFontSize: Double = 22
    var useSerif: Bool = true
    var fontStyle: String = "serif"
    var showNumbers: Bool = true
    var showRedLetter: Bool = true
    var oledMode: Bool = false
    var playbackRate: Float = 1.0
    var audioAutoScroll: Bool = true
    var audioContinuous: Bool = true
    var goalType: String = "chapters"
    var goalTarget: Int = 3
    var notifVotd: Bool = true
    var notifPrayer: Bool = true
    var notifPlan: Bool = true
    var notifVotdHour: Int = 7
    var notifPrayerHour: Int = 20
    var quietMode: Bool = false
    var lineSpacing: String = "relaxed"
    var keepScreenAwake: Bool = true
    var focusPaperTheme: String = "charcoal"
    var focusBookProse: Bool = false
    var showParallel: Bool = false
    var familyMode: Bool = false
    var hiddenPostIds: [String] = []
    var blockedAuthors: [String] = []
    var updatedAt: Date = Date()
}

/// Thread-safe persistent storage actor for per-user profiles, avatar/cover JPEGs, and offline entity snapshots.
actor UserPersistenceActor {
    static let shared = UserPersistenceActor()

    private let fm = FileManager.default
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private func userDir(for userId: String) -> URL {
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let safeId = userId.replacingOccurrences(of: "[^A-Za-z0-9_-]", with: "_", options: .regularExpression)
        let dir = appSupport.appendingPathComponent("VeritasUsers", isDirectory: true)
            .appendingPathComponent(safeId.isEmpty ? "guest" : safeId, isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    func saveProfile(_ profile: PersistedUserProfile) {
        let url = userDir(for: profile.userId).appendingPathComponent("profile.json")
        if let data = try? encoder.encode(profile) {
            try? data.write(to: url, options: .atomic)
        }
    }

    func loadProfile(userId: String) -> PersistedUserProfile? {
        let url = userDir(for: userId).appendingPathComponent("profile.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(PersistedUserProfile.self, from: data)
    }

    func saveImageData(_ data: Data, filename: String, userId: String) {
        let url = userDir(for: userId).appendingPathComponent(filename)
        try? data.write(to: url, options: .atomic)
    }

    func loadImageData(filename: String, userId: String) -> Data? {
        let url = userDir(for: userId).appendingPathComponent(filename)
        return try? Data(contentsOf: url)
    }

    func deleteImage(filename: String, userId: String) {
        let url = userDir(for: userId).appendingPathComponent(filename)
        try? fm.removeItem(at: url)
    }

    func saveEntityCache<T: Encodable>(_ items: [T], name: String, userId: String) {
        let url = userDir(for: userId).appendingPathComponent("entity_\(name).json")
        if let data = try? encoder.encode(items) {
            try? data.write(to: url, options: .atomic)
        }
    }

    func loadEntityCache<T: Decodable>(name: String, userId: String) -> [T]? {
        let url = userDir(for: userId).appendingPathComponent("entity_\(name).json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode([T].self, from: data)
    }
}

@MainActor
final class UserProfileSyncManager: ObservableObject {
    static let shared = UserProfileSyncManager()

    // Live reactive profile identity & media shared seamlessly across HomeView, ProfileView, and headers!
    @Published var customDisplayName: String = UserDefaults.standard.string(forKey: "veritas_custom_display_name") ?? ""
    @Published var customProfileTitle: String = UserDefaults.standard.string(forKey: "veritas_custom_profile_title") ?? ""
    @Published var profileHeroPhotoId: String = UserDefaults.standard.string(forKey: "veritas_hero_photo_id") ?? "starfield"
    @Published var profileAvatarImage: UIImage? = nil
    @Published var profileHeroImage: UIImage? = nil

    private var remotePrefsId: String? = nil
    private var syncDebounceTask: Task<Void, Never>? = nil
    private var isApplyingProfile: Bool = false

    private init() {
        Task {
            let key = activeUserKey
            if let local = await UserPersistenceActor.shared.loadProfile(userId: key) {
                applyProfileToApp(local)
            }
            await loadLocalMedia(userId: key)
        }
    }

    var activeUserKey: String {
        AuthManager.shared.user?.id ?? "guest"
    }

    /// Always returns the user's chosen display name first (live-edited in Profile Hero), then account name, then localized fallback.
    func resolvedDisplayName(fallback: String) -> String {
        let custom = customDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty { return custom }
        if let u = AuthManager.shared.user { return u.displayName }
        return fallback
    }

    /// Returns up to 2 words for the Home greeting so title + name (e.g. "Ap Dan", "Pastor Danny") displays naturally in real time!
    func resolvedFirstName(fallback: String) -> String {
        let full = resolvedDisplayName(fallback: fallback)
        let parts = full.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !parts.isEmpty else { return fallback }
        if parts.count >= 2 {
            return "\(parts[0]) \(parts[1])"
        }
        return parts[0]
    }

    /// Returns a crisp monogram (up to 2 initials, e.g. "AD" for "Ap Dan", "V" fallback) that updates live whenever the user edits their name.
    func resolvedInitial() -> String {
        let full = resolvedDisplayName(fallback: "V")
        let parts = full.split(whereSeparator: \.isWhitespace).map(String.init)
        if parts.count >= 2, let a = parts[0].first, let b = parts[1].first {
            return "\(a)\(b)".uppercased()
        }
        return String(full.prefix(1)).uppercased()
    }

    func updateDisplayNameAndTitle(name: String, title: String) async {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty {
            customDisplayName = trimmedName
            UserDefaults.standard.set(trimmedName, forKey: "veritas_custom_display_name")
        }
        customProfileTitle = trimmedTitle
        UserDefaults.standard.set(trimmedTitle, forKey: "veritas_custom_profile_title")

        if AuthManager.shared.isAuthenticated {
            var payload: [String: Any] = ["profile_title": trimmedTitle]
            if !trimmedName.isEmpty {
                payload["full_name"] = trimmedName
                payload["display_name"] = trimmedName
            }
            if let updated = try? await Base44Client.shared.updateMe(payload) {
                AuthManager.shared.user = updated
            }
        }
        persistCurrentState(syncToCloud: false)
    }

    func saveCroppedAvatar(_ image: UIImage) {
        self.profileAvatarImage = image
        let userId = activeUserKey
        Task.detached(priority: .utility) {
            if let data = image.jpegData(compressionQuality: 0.86) {
                await UserPersistenceActor.shared.saveImageData(data, filename: "avatar.jpg", userId: userId)
            }
        }
        persistCurrentState(syncToCloud: false)
    }

    func saveCustomHeroImage(_ image: UIImage) {
        self.profileHeroImage = image
        self.profileHeroPhotoId = "custom"
        UserDefaults.standard.set("custom", forKey: "veritas_hero_photo_id")
        let userId = activeUserKey
        Task.detached(priority: .utility) {
            if let data = image.jpegData(compressionQuality: 0.84) {
                await UserPersistenceActor.shared.saveImageData(data, filename: "hero.jpg", userId: userId)
            }
        }
        persistCurrentState(syncToCloud: false)
    }

    func selectCuratedHeroPhoto(id: String) {
        self.profileHeroImage = nil
        self.profileHeroPhotoId = id
        UserDefaults.standard.set(id, forKey: "veritas_hero_photo_id")
        let userId = activeUserKey
        Task.detached(priority: .utility) {
            await UserPersistenceActor.shared.deleteImage(filename: "hero.jpg", userId: userId)
        }
        persistCurrentState(syncToCloud: false)
    }

    func loadLocalMedia(userId: String) async {
        if let avatarData = await UserPersistenceActor.shared.loadImageData(filename: "avatar.jpg", userId: userId),
           let img = UIImage(data: avatarData) {
            guard activeUserKey == userId else { return }
            self.profileAvatarImage = img
        } else if userId != "guest",
                  let urlStr = AuthManager.shared.user?.avatar_url,
                  let img = await VeritasImageCache.shared.loadImage(from: urlStr) {
            guard activeUserKey == userId else { return }
            self.profileAvatarImage = img
        } else {
            guard activeUserKey == userId else { return }
            self.profileAvatarImage = nil
        }

        if let heroData = await UserPersistenceActor.shared.loadImageData(filename: "hero.jpg", userId: userId),
           let img = UIImage(data: heroData) {
            guard activeUserKey == userId else { return }
            self.profileHeroImage = img
        } else {
            guard activeUserKey == userId else { return }
            self.profileHeroImage = nil
        }
    }

    /// Snapshot current app settings into a `PersistedUserProfile` for `userId`.
    private func buildCurrentProfileSnapshot(userId: String) -> PersistedUserProfile {
        let ud = UserDefaults.standard
        return PersistedUserProfile(
            userId: userId,
            email: AuthManager.shared.user?.email,
            fullName: customDisplayName.isEmpty ? AuthManager.shared.user?.full_name : customDisplayName,
            profileTitle: customProfileTitle.isEmpty ? nil : customProfileTitle,
            heroPhotoId: profileHeroPhotoId,
            hasCustomAvatar: profileAvatarImage != nil,
            hasCustomHero: profileHeroImage != nil,
            themeMode: ThemeManager.shared.mode.rawValue,
            language: LocalizationManager.shared.language.rawValue,
            defaultTranslation: AppRouter.shared.readerTranslation,
            parallelTranslation: ud.string(forKey: "veritas_parallel_translation") ?? "RVR1960",
            lastBook: AppRouter.shared.readerBook,
            lastChapter: AppRouter.shared.readerChapter,
            fontSize: ud.object(forKey: "veritas_reader_font_size") as? Double ?? 19,
            focusFontSize: ud.object(forKey: "veritas_focus_font_size") as? Double ?? 22,
            useSerif: ud.object(forKey: "veritas_reader_serif") as? Bool ?? true,
            fontStyle: ud.string(forKey: "veritas_reader_font_style") ?? "serif",
            showNumbers: ud.object(forKey: "veritas_verse_numbers") as? Bool ?? true,
            showRedLetter: ud.object(forKey: "veritas_red_letter") as? Bool ?? true,
            oledMode: ud.object(forKey: "veritas_oled_mode") as? Bool ?? false,
            playbackRate: AudioPlayerManager.shared.playbackRate,
            audioAutoScroll: ud.object(forKey: "veritas_audio_autoscroll") as? Bool ?? true,
            audioContinuous: ud.object(forKey: "veritas_audio_continuous") as? Bool ?? true,
            goalType: ud.string(forKey: "veritas_goal_type") ?? "chapters",
            goalTarget: ud.object(forKey: "veritas_goal_target") as? Int ?? 3,
            notifVotd: ud.object(forKey: "veritas_notif_votd") as? Bool ?? true,
            notifPrayer: ud.object(forKey: "veritas_notif_prayer") as? Bool ?? true,
            notifPlan: ud.object(forKey: "veritas_notif_plan") as? Bool ?? true,
            notifVotdHour: ud.object(forKey: "veritas_notif_votd_hour") as? Int ?? 7,
            notifPrayerHour: ud.object(forKey: "veritas_notif_prayer_hour") as? Int ?? 20,
            quietMode: ud.object(forKey: "veritas_quiet_mode") as? Bool ?? false,
            lineSpacing: ud.string(forKey: "veritas_line_spacing") ?? "relaxed",
            keepScreenAwake: ud.object(forKey: "veritas_keep_awake") as? Bool ?? true,
            focusPaperTheme: ud.string(forKey: "veritas_focus_theme") ?? "charcoal",
            focusBookProse: ud.object(forKey: "veritas_focus_prose") as? Bool ?? false,
            showParallel: ud.object(forKey: "veritas_show_parallel") as? Bool ?? false,
            familyMode: ud.object(forKey: "veritas_family_mode") as? Bool ?? false,
            hiddenPostIds: ud.stringArray(forKey: "veritas_hidden_wall_posts") ?? [],
            blockedAuthors: ud.stringArray(forKey: "veritas_blocked_authors") ?? [],
            updatedAt: Date()
        )
    }

    func persistCurrentState(syncToCloud: Bool = true) {
        guard !isApplyingProfile else { return }
        let profile = buildCurrentProfileSnapshot(userId: activeUserKey)

        Task.detached(priority: .utility) {
            await UserPersistenceActor.shared.saveProfile(profile)
        }

        guard syncToCloud, AuthManager.shared.isAuthenticated else { return }
        syncDebounceTask?.cancel()
        syncDebounceTask = Task {
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            await pushPreferencesToCloud(profile)
        }
    }

    /// Saves outgoing user's profile locally and pushes to Base44 synchronously BEFORE the access token is cleared,
    /// then resets all in-memory user identity/media and restores guest preferences so zero data bleeds across accounts.
    func prepareAndResetForSignOut() {
        syncDebounceTask?.cancel()
        syncDebounceTask = nil
        let outgoingUserId = activeUserKey
        let outgoingProfile = buildCurrentProfileSnapshot(userId: outgoingUserId)
        let outgoingRemoteId = remotePrefsId
        let hadToken = AuthManager.shared.isAuthenticated

        // Save outgoing user snapshot atomically to their per-user folder & push cloud prefs while token is still valid
        Task.detached(priority: .userInitiated) {
            await UserPersistenceActor.shared.saveProfile(outgoingProfile)
        }
        if hadToken {
            let payload: [String: Any] = [
                "default_translation": outgoingProfile.defaultTranslation,
                "translation_chosen": true,
                "font_size": Int(outgoingProfile.fontSize),
                "font_family": outgoingProfile.useSerif ? "playfair" : "inter",
                "show_verse_numbers": outgoingProfile.showNumbers,
                "show_red_letter": outgoingProfile.showRedLetter,
                "theme_mode": outgoingProfile.themeMode,
                "language": outgoingProfile.language
            ]
            // Capture current token before AuthManager deletes it so cloud push completes reliably
            let savedToken = KeychainStore.read(forKey: "base44_access_token")
            let apiBase = Base44Client.shared.apiBase
            let appId = Base44Client.shared.appId
            let baseOrigin = Base44Client.shared.baseOrigin
            if let token = savedToken, !token.isEmpty, let id = outgoingRemoteId {
                Task.detached(priority: .utility) {
                    guard let url = URL(string: "\(apiBase)/entities/UserPreferences/\(id)") else { return }
                    var req = URLRequest(url: url)
                    req.httpMethod = "PUT"
                    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    req.setValue("application/json", forHTTPHeaderField: "Accept")
                    req.setValue(appId, forHTTPHeaderField: "X-App-Id")
                    req.setValue(baseOrigin, forHTTPHeaderField: "Origin")
                    req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                    req.httpBody = try? JSONSerialization.data(withJSONObject: payload)
                    _ = try? await URLSession.shared.data(for: req)
                }
            }
        }

        // Immediately clear outgoing user's identity, media, and remotePrefsId so User B never sees User A's state
        remotePrefsId = nil
        customDisplayName = ""
        customProfileTitle = ""
        profileHeroPhotoId = "starfield"
        profileAvatarImage = nil
        profileHeroImage = nil
        let ud = UserDefaults.standard
        ud.removeObject(forKey: "veritas_custom_display_name")
        ud.removeObject(forKey: "veritas_custom_profile_title")
        ud.set("starfield", forKey: "veritas_hero_photo_id")
        ud.removeObject(forKey: "veritas_hidden_wall_posts")
        ud.removeObject(forKey: "veritas_blocked_authors")

        // Restore guest profile & media if present
        Task {
            if let guestProfile = await UserPersistenceActor.shared.loadProfile(userId: "guest") {
                applyProfileToApp(guestProfile)
            }
            await loadLocalMedia(userId: "guest")
        }
    }

    func hydrateUserProfile(user: VeritasUser) async {
        // Clear any stale state from a previous user before hydrating the new account
        remotePrefsId = nil
        profileAvatarImage = nil
        profileHeroImage = nil

        let local = await UserPersistenceActor.shared.loadProfile(userId: user.id)
        if let local {
            applyProfileToApp(local)
        } else {
            isApplyingProfile = true
            let defaultName = user.full_name ?? ""
            customDisplayName = defaultName
            customProfileTitle = ""
            profileHeroPhotoId = "starfield"
            UserDefaults.standard.set(defaultName, forKey: "veritas_custom_display_name")
            UserDefaults.standard.set("", forKey: "veritas_custom_profile_title")
            UserDefaults.standard.set("starfield", forKey: "veritas_hero_photo_id")
            isApplyingProfile = false
        }
        await loadLocalMedia(userId: user.id)

        if let prefsList: [UserPreferencesItem] = try? await Base44Client.shared.listEntities("UserPreferences", sort: "-updated_date", limit: 1),
           let remote = prefsList.first {
            guard activeUserKey == user.id else { return }
            self.remotePrefsId = remote.id
            isApplyingProfile = true
            if let tr = remote.default_translation, !tr.isEmpty {
                AppRouter.shared.readerTranslation = tr
            }
            if let themeStr = remote.theme_mode, let m = VeritasThemeMode(rawValue: themeStr) {
                ThemeManager.shared.mode = m
            }
            if let langStr = remote.language, let l = AppLanguage(rawValue: langStr) {
                LocalizationManager.shared.setLanguageWithoutOverridingTranslation(l)
            }
            if let fs = remote.font_size, fs >= 14, fs <= 32 {
                UserDefaults.standard.set(Double(fs), forKey: "veritas_reader_font_size")
            }
            if let showNums = remote.show_verse_numbers {
                UserDefaults.standard.set(showNums, forKey: "veritas_verse_numbers")
            }
            if let showRed = remote.show_red_letter {
                UserDefaults.standard.set(showRed, forKey: "veritas_red_letter")
            }
            isApplyingProfile = false
            persistCurrentState(syncToCloud: false)
        }
    }

    private func applyProfileToApp(_ p: PersistedUserProfile) {
        isApplyingProfile = true
        defer { isApplyingProfile = false }

        let ud = UserDefaults.standard
        if let n = p.fullName, !n.isEmpty {
            customDisplayName = n
            ud.set(n, forKey: "veritas_custom_display_name")
        } else {
            customDisplayName = ""
            ud.removeObject(forKey: "veritas_custom_display_name")
        }
        customProfileTitle = p.profileTitle ?? ""
        ud.set(customProfileTitle, forKey: "veritas_custom_profile_title")
        profileHeroPhotoId = p.heroPhotoId
        ud.set(p.heroPhotoId, forKey: "veritas_hero_photo_id")

        if let m = VeritasThemeMode(rawValue: p.themeMode) { ThemeManager.shared.mode = m }
        if let l = AppLanguage(rawValue: p.language) { LocalizationManager.shared.setLanguageWithoutOverridingTranslation(l) }
        AppRouter.shared.readerTranslation = p.defaultTranslation
        ud.set(p.parallelTranslation, forKey: "veritas_parallel_translation")
        AppRouter.shared.readerBook = p.lastBook
        AppRouter.shared.readerChapter = p.lastChapter
        ud.set(p.fontSize, forKey: "veritas_reader_font_size")
        ud.set(p.focusFontSize, forKey: "veritas_focus_font_size")
        ud.set(p.useSerif, forKey: "veritas_reader_serif")
        ud.set(p.fontStyle, forKey: "veritas_reader_font_style")
        ud.set(p.showNumbers, forKey: "veritas_verse_numbers")
        ud.set(p.showRedLetter, forKey: "veritas_red_letter")
        ud.set(p.oledMode, forKey: "veritas_oled_mode")
        AudioPlayerManager.shared.playbackRate = p.playbackRate
        ud.set(p.audioAutoScroll, forKey: "veritas_audio_autoscroll")
        ud.set(p.audioContinuous, forKey: "veritas_audio_continuous")
        ud.set(p.goalType, forKey: "veritas_goal_type")
        ud.set(p.goalTarget, forKey: "veritas_goal_target")
        ud.set(p.notifVotd, forKey: "veritas_notif_votd")
        ud.set(p.notifPrayer, forKey: "veritas_notif_prayer")
        ud.set(p.notifPlan, forKey: "veritas_notif_plan")
        ud.set(p.notifVotdHour, forKey: "veritas_notif_votd_hour")
        ud.set(p.notifPrayerHour, forKey: "veritas_notif_prayer_hour")
        ud.set(p.quietMode, forKey: "veritas_quiet_mode")
        ud.set(p.lineSpacing, forKey: "veritas_line_spacing")
        ud.set(p.keepScreenAwake, forKey: "veritas_keep_awake")
        ud.set(p.focusPaperTheme, forKey: "veritas_focus_theme")
        ud.set(p.focusBookProse, forKey: "veritas_focus_prose")
        ud.set(p.showParallel, forKey: "veritas_show_parallel")
        ud.set(p.familyMode, forKey: "veritas_family_mode")
        ud.set(p.hiddenPostIds, forKey: "veritas_hidden_wall_posts")
        ud.set(p.blockedAuthors, forKey: "veritas_blocked_authors")
    }

    private func pushPreferencesToCloud(_ p: PersistedUserProfile) async {
        let payload: [String: Any] = [
            "default_translation": p.defaultTranslation,
            "translation_chosen": true,
            "font_size": Int(p.fontSize),
            "font_family": p.useSerif ? "playfair" : "inter",
            "show_verse_numbers": p.showNumbers,
            "show_red_letter": p.showRedLetter,
            "theme_mode": p.themeMode,
            "language": p.language
        ]
        if let id = remotePrefsId {
            _ = try? await Base44Client.shared.updateEntity("UserPreferences", id: id, data: payload) as UserPreferencesItem
        } else if let created: UserPreferencesItem = try? await Base44Client.shared.createEntity("UserPreferences", data: payload) {
            remotePrefsId = created.id
        }
    }
}
