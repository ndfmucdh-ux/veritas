import SwiftUI

// MARK: - Kingdom Family Auto-Moderation & Community Safety Engine

/// Real-time client + cloud-aligned safety guard for Kingdom Family:
/// - Bilingual (EN/ES) profanity, slur, hate-speech & harassment detection with leetspeak normalization
/// - Spam & flood protection (rate-limiting + duplicate message detection + external scam link blocker)
/// - Image safety enforcement (only verified Veritas curated artwork IDs permitted in shared verse images)
/// - Auto-blocking on harassment reports + Family-Safe Mode enforcement
@MainActor
final class KingdomModerationEngine {
    static let shared = KingdomModerationEngine()

    private var recentPostTimestamps: [Date] = []
    private var recentPostHashes: [String] = []

    /// Bilingual safety lexicon covering profanity, harassment, hate speech, explicit terms, and spam scams.
    private let blockedTerms: [String] = [
        // EN profanity, explicit, slurs & harassment
        "fuck", "shit", "bitch", "asshole", "bastard", "dick", "pussy", "cunt", "whore", "slut",
        "porn", "nude", "nudes", "xxx", "sexting", "kill yourself", "kys", "die bitch", "hate you",
        "faggot", "nigger", "retard", "scam", "crypto giveaway", "free money", "whatsapp me",
        // ES profanity, explicit, harassment & spam
        "puta", "puto", "mierda", "pendejo", "pendeja", "cabron", "cabrón", "chinga", "chingar",
        "verga", "culero", "malparido", "gonorrea", "zorra", "maricon", "maricón", "perra",
        "porno", "desnuda", "desnudo", "matate", "mátate", "idiota", "imbecil", "estupido",
        "estúpido", "basura humana", "dinero facil", "dinero fácil"
    ]

    struct ModerationResult {
        let allowed: Bool
        let reasonEN: String
        let reasonES: String
    }

    private func normalize(_ text: String) -> String {
        let lowered = text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .lowercased()
        let leetMap: [Character: Character] = ["0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "@": "a", "$": "s"]
        let mapped = String(lowered.map { leetMap[$0] ?? $0 })
        return mapped
    }

    func validateText(_ raw: String, checkSpam: Bool = true) -> ModerationResult {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ModerationResult(allowed: false, reasonEN: "Please write a message before sharing.", reasonES: "Escribe un mensaje antes de compartir.")
        }
        guard trimmed.count <= 900 else {
            return ModerationResult(allowed: false, reasonEN: "Please keep posts concise (under 900 characters).", reasonES: "Mantén las publicaciones por debajo de 900 caracteres.")
        }

        let norm = normalize(trimmed)

        // 1. Improper language / harassment / explicit content filter
        for term in blockedTerms {
            let cleanTerm = term.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current).lowercased()
            if norm.range(of: "\\b\(NSRegularExpression.escapedPattern(for: cleanTerm))\\b", options: .regularExpression) != nil
                || (cleanTerm.contains(" ") && norm.contains(cleanTerm)) {
                return ModerationResult(
                    allowed: false,
                    reasonEN: "Blocked by Kingdom Family Auto-Moderation: Please keep language respectful, clean, and uplifting.",
                    reasonES: "Bloqueado por Auto-Moderación de Familia del Reino: Mantén un lenguaje respetuoso, sano y edificante."
                )
            }
        }

        // 2. External link / spam guard (prevents phishing & unsolicited promo links)
        let lower = trimmed.lowercased()
        if lower.contains("http://") || lower.contains("https://") || lower.contains("bit.ly") || lower.contains("t.me/") || lower.contains("wa.me/") {
            return ModerationResult(
                allowed: false,
                reasonEN: "External links are blocked to protect Kingdom Family from spam.",
                reasonES: "Los enlaces externos están bloqueados para proteger a Familia del Reino contra spam."
            )
        }

        // 3. Repeated-character shouting spam guard (e.g. "AAAAAAAAAAAA")
        if trimmed.range(of: #"(.)\1{9,}"#, options: .regularExpression) != nil {
            return ModerationResult(
                allowed: false,
                reasonEN: "Spam protection: Please avoid repetitive characters.",
                reasonES: "Protección anti-spam: Evita repetir caracteres innecesariamente."
            )
        }

        if checkSpam {
            // 4. Rate limit (max 3 posts per 60 seconds)
            let now = Date()
            recentPostTimestamps = recentPostTimestamps.filter { now.timeIntervalSince($0) < 60 }
            if recentPostTimestamps.count >= 3 {
                return ModerationResult(
                    allowed: false,
                    reasonEN: "Spam protection: Please wait a moment before posting again.",
                    reasonES: "Protección anti-spam: Espera un momento antes de publicar de nuevo."
                )
            }
            // 5. Duplicate post guard
            if recentPostHashes.contains(norm) {
                return ModerationResult(
                    allowed: false,
                    reasonEN: "You already shared this exact message recently.",
                    reasonES: "Ya compartiste este mismo mensaje recientemente."
                )
            }
        }

        return ModerationResult(allowed: true, reasonEN: "", reasonES: "")
    }

    func recordAcceptedPost(_ raw: String) {
        recentPostTimestamps.append(Date())
        let norm = normalize(raw.trimmingCharacters(in: .whitespacesAndNewlines))
        recentPostHashes.append(norm)
        if recentPostHashes.count > 12 { recentPostHashes.removeFirst() }
    }

    /// Validates shared verse images so ONLY verified, safe Veritas curated backgrounds are allowed.
    func isSafePhotoId(_ photoId: String) -> Bool {
        VeritasPhotoCatalog.urls[photoId] != nil
    }

    /// Filters incoming community posts cleanly (also enforces Family-Safe Mode when enabled in Settings).
    func isSafeToDisplay(_ text: String) -> Bool {
        let familyMode = UserDefaults.standard.bool(forKey: "veritas_family_mode")
        let result = validateText(text, checkSpam: false)
        if !result.allowed { return false }
        if familyMode {
            let lower = normalize(text)
            let extraStrict = ["suicide", "self harm", "alcohol", "drugs", "drogas", "suicidio"]
            if extraStrict.contains(where: { lower.contains($0) }) { return false }
        }
        return true
    }
}

// MARK: - Kingdom Family (Full Social Feed, Verse Art Sharing, Public/Private Groups, Friends & Auto-Moderation)

struct CommunityView: View {
    var embedded: Bool = false

    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var profileSync = UserProfileSyncManager.shared

    private var es: Bool { loc.language == .es }

    @State private var tab: String = "wall" // wall | groups | friends
    @State private var wallPosts: [PrayerWallPostItem] = []
    @State private var groups: [CommunityGroupItem] = []
    @State private var friends: [CommunityFriend] = []
    @State private var incomingRequests: [CommunityFriend] = []
    @State private var outgoingRequests: [CommunityFriend] = []
    @State private var followingIds: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "veritas_following_ids") ?? [])
    @State private var likedPostIds: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "veritas_liked_posts") ?? [])
    @State private var joinedGroupIds: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "veritas_joined_groups") ?? [])
    @State private var isLoading: Bool = false

    // Composers & Sheets
    @State private var showNewPost: Bool = false
    @State private var showShareVerseArt: Bool = false
    @State private var showCreateGroup: Bool = false
    @State private var showAddFriend: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var pendingActionAfterRules: (() -> Void)? = nil
    @State private var activeGroup: CommunityGroupItem? = nil

    // Post Drafts
    @State private var newPrayerText: String = ""
    @State private var newPrayerRef: String = ""
    @State private var shareVerseRef: String = "John 3:16"
    @State private var shareVerseText: String = ""
    @State private var shareVersePhoto: String = "goldenhour"
    @State private var shareVerseCaption: String = ""

    // Group Drafts
    @State private var groupName: String = ""
    @State private var groupDesc: String = ""
    @State private var groupIsPublic: Bool = true
    @State private var groupPlanTitle: String = ""
    @State private var joinCodeInput: String = ""

    // Friend Request Draft
    @State private var friendQueryInput: String = ""

    // Moderation & Safety State
    @AppStorage("veritas_accepted_kingdom_rules") private var acceptedRules: Bool = false
    @State private var moderatingPost: PrayerWallPostItem? = nil
    @State private var hiddenPostIds: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "veritas_hidden_wall_posts") ?? [])
    @State private var blockedAuthors: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "veritas_blocked_authors") ?? [])
    @State private var moderationToast: String? = nil
    @State private var validationWarning: String? = nil

    private var visibleWallPosts: [PrayerWallPostItem] {
        wallPosts.filter { post in
            guard (post.group_id ?? "").isEmpty else { return false }
            guard !hiddenPostIds.contains(post.id) else { return false }
            guard !blockedAuthors.contains((post.author_name ?? "").lowercased()) else { return false }
            return KingdomModerationEngine.shared.isSafeToDisplay(post.displayBody)
        }
    }

    private var visibleGroups: [CommunityGroupItem] {
        groups.filter { grp in
            (grp.is_public ?? true) || joinedGroupIds.contains(grp.id)
        }
    }

    var body: some View {
        Group {
            if embedded {
                contentBody
            } else {
                VeritasPullToRefreshScrollView(showsIndicators: false) {
                    await loadCommunity()
                } content: {
                    contentBody
                        .padding(16)
                        .padding(.bottom, 128)
                }
                .veritasHideScrollEdgeEffects()
                .background(VeritasPalette.background.ignoresSafeArea())
                .navigationTitle(loc.s("community"))
                .navigationBarTitleDisplayMode(.large)
            }
        }
        .task(id: auth.user?.id ?? "guest") {
            hiddenPostIds = Set(UserDefaults.standard.stringArray(forKey: "veritas_hidden_wall_posts") ?? [])
            blockedAuthors = Set(UserDefaults.standard.stringArray(forKey: "veritas_blocked_authors") ?? [])
            await loadCommunity()
        }
        .sheet(isPresented: $showNewPost) { newWallPostSheet }
        .sheet(isPresented: $showShareVerseArt) { shareVerseArtSheet }
        .sheet(isPresented: $showCreateGroup) { createGroupSheet }
        .sheet(isPresented: $showAddFriend) { addFriendSheet }
        .sheet(isPresented: $showRulesSheet) { rulesCovenantSheet }
        .sheet(item: $activeGroup) { grp in groupDetailSheet(grp) }
        .confirmationDialog(
            es ? "Protección de Familia del Reino" : "Kingdom Family Safety",
            isPresented: Binding(get: { moderatingPost != nil }, set: { if !$0 { moderatingPost = nil } }),
            titleVisibility: .visible
        ) {
            if let post = moderatingPost {
                Button(es ? "Reportar acoso (auto-bloquear usuario)" : "Report Harassment (Auto-Block User)", role: .destructive) {
                    handleModerationReport(post: post, reason: "harassment", autoBlockAuthor: true)
                }
                Button(es ? "Reportar lenguaje o imagen inapropiada" : "Report Improper Language / Image", role: .destructive) {
                    handleModerationReport(post: post, reason: "improper_content", autoBlockAuthor: false)
                }
                Button(es ? "Reportar spam" : "Report Spam", role: .destructive) {
                    handleModerationReport(post: post, reason: "spam", autoBlockAuthor: false)
                }
                if let author = post.author_name, !author.isEmpty {
                    Button(es ? "Bloquear y ocultar a \(author)" : "Block & Hide \(author)", role: .destructive) {
                        blockAuthor(author)
                    }
                }
            }
            Button(loc.s("cancel"), role: .cancel) { moderatingPost = nil }
        }
    }

    // MARK: - Main Content Body

    private var contentBody: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Pill Navigation + Safety Rules Shield
            HStack(spacing: 8) {
                communityActionPill(
                    title: es ? "Muro" : "Feed",
                    icon: "hands.sparkles",
                    active: tab == "wall",
                    id: "comm_pill_wall"
                ) { tab = "wall" }

                communityActionPill(
                    title: es ? "Grupos" : "Groups",
                    icon: "person.3",
                    active: tab == "groups",
                    id: "comm_pill_groups"
                ) { tab = "groups" }

                communityActionPill(
                    title: es ? "Amigos" : "Friends",
                    icon: "person.2",
                    active: tab == "friends",
                    id: "comm_pill_friends"
                ) { tab = "friends" }

                Button {
                    showRulesSheet = true
                } label: {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(VeritasPalette.sage)
                        .frame(width: 40, height: 40)
                        .background(VeritasPalette.surface)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(VeritasPalette.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("comm_rules_btn")
            }

            if let moderationToast {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(VeritasPalette.sage)
                    Text(moderationToast)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(VeritasPalette.foreground)
                    Spacer()
                }
                .padding(12)
                .background(VeritasPalette.sage.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if tab == "wall" {
                HStack(spacing: 10) {
                    Button {
                        requireRulesThen { showNewPost = true }
                    } label: {
                        Label(es ? "Oración" : "Share Prayer", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 12)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("comm_share_prayer_btn")

                    Button {
                        requireRulesThen { showShareVerseArt = true }
                    } label: {
                        Label(es ? "Arte Bíblico" : "Verse Image", systemImage: "photo.artframe")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .veritasCleanPill(prominent: false, horizontalPadding: 14, verticalPadding: 12)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("comm_share_verse_btn")
                }
            }

            if isLoading && wallPosts.isEmpty && groups.isEmpty {
                ProgressView().tint(VeritasPalette.gold).frame(maxWidth: .infinity).padding(.vertical, 40)
            } else if tab == "wall" {
                prayerWallSection
            } else if tab == "groups" {
                groupsSection
            } else {
                friendsSection
            }
        }
    }

    private func requireRulesThen(_ action: @escaping () -> Void) {
        if !auth.isAuthenticated {
            auth.showAuthSheet = true
            return
        }
        if acceptedRules {
            validationWarning = nil
            action()
        } else {
            pendingActionAfterRules = action
            showRulesSheet = true
        }
    }

    private func communityActionPill(title: String, icon: String, active: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.easeInOut(duration: 0.16)) { action() }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .underline(false)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 8)
            .background(active ? VeritasPalette.activePillBg : VeritasPalette.surface)
            .foregroundStyle(active ? VeritasPalette.activePillFg : VeritasPalette.foreground)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(active ? Color.clear : VeritasPalette.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: - 1. Feed (Prayers + Shared Verse Images + Likes + Moderation)

    @ViewBuilder
    private var prayerWallSection: some View {
        if visibleWallPosts.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "hands.sparkles.fill")
                    .font(.title2)
                    .foregroundStyle(VeritasPalette.gold)
                Text(es ? "Bienvenido a Familia del Reino" : "Welcome to Kingdom Family")
                    .font(.system(size: 19, weight: .semibold, design: .serif))
                    .foregroundStyle(VeritasPalette.foreground)
                Text(es ? "Comparte una petición de oración o una imagen bíblica para animar a la comunidad en un espacio seguro y moderado." : "Share a prayer request or a curated verse image to encourage believers in a safe, auto-moderated space.")
                    .font(.subheadline)
                    .foregroundStyle(VeritasPalette.muted)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(26)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
        } else {
            LazyVStack(spacing: 14) {
                ForEach(visibleWallPosts) { post in
                    let isLiked = likedPostIds.contains(post.id)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 10) {
                            Circle()
                                .fill(VeritasPalette.gold.opacity(0.18))
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Text(String((post.author_name ?? (es ? "F" : "K")).prefix(1)).uppercased())
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(VeritasPalette.gold)
                                )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(post.author_name ?? (es ? "Familia del Reino" : "Kingdom Family"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.foreground)
                                if let ref = post.verse_ref, !ref.isEmpty {
                                    Button {
                                        router.openVerseRef(ref)
                                    } label: {
                                        Text(loc.localizedBookRef(ref))
                                            .font(.caption.weight(.semibold))
                                            .underline(false)
                                            .foregroundStyle(VeritasPalette.gold)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            Spacer()
                            Button {
                                moderatingPost = post
                            } label: {
                                Image(systemName: "ellipsis")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.muted)
                                    .frame(width: 32, height: 32)
                                    .background(VeritasPalette.surface)
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                        }

                        // Verified Safe Shared Verse Art Card (if verse_art post)
                        if let photoId = post.photo_id,
                           KingdomModerationEngine.shared.isSafePhotoId(photoId),
                           let urlStr = VeritasPhotoCatalog.urls[photoId] {
                            Button {
                                if let ref = post.verse_ref, !ref.isEmpty {
                                    router.openVerseRef(ref)
                                }
                            } label: {
                                ZStack(alignment: .center) {
                                    CachedPhotoBackground(urlString: urlStr, grayscale: false, contrast: 1.05)
                                    LinearGradient(colors: [Color.black.opacity(0.32), Color.black.opacity(0.68)], startPoint: .top, endPoint: .bottom)
                                    VStack(spacing: 10) {
                                        Text("“\(post.verse_text ?? post.displayBody)”")
                                            .font(.system(size: 18, weight: .medium, design: .serif))
                                            .multilineTextAlignment(.center)
                                            .foregroundStyle(Color.white)
                                            .lineSpacing(4)
                                            .padding(.horizontal, 16)
                                        if let ref = post.verse_ref, !ref.isEmpty {
                                            Text(loc.localizedBookRef(ref).uppercased())
                                                .font(.caption2.weight(.bold))
                                                .tracking(1.4)
                                                .foregroundStyle(Color(hex: "#E0BD7D"))
                                        }
                                    }
                                    .padding(18)
                                }
                                .frame(height: 196)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }

                        if !post.displayBody.isEmpty {
                            Text(post.displayBody)
                                .font(.subheadline)
                                .lineSpacing(4)
                                .foregroundStyle(VeritasPalette.foreground.opacity(0.94))
                        }

                        // Action Row: Like (Heart) + Prayed + Share
                        HStack(spacing: 10) {
                            Button {
                                Task { await toggleLike(post) }
                            } label: {
                                Label("\((post.likes_count ?? 0))", systemImage: isLiked ? "heart.fill" : "heart")
                                    .font(.caption.weight(.semibold))
                                    .veritasCleanPill(
                                        prominent: false,
                                        fill: isLiked ? VeritasPalette.ember.opacity(0.18) : VeritasPalette.surface,
                                        foreground: isLiked ? VeritasPalette.ember : VeritasPalette.foreground,
                                        horizontalPadding: 13,
                                        verticalPadding: 7
                                    )
                            }
                            .buttonStyle(.plain)

                            Button {
                                Task { await prayForPost(post) }
                            } label: {
                                Label("\(es ? "Oré" : "Prayed") · \(post.prayed_count ?? 0)", systemImage: "hands.sparkles.fill")
                                    .font(.caption.weight(.semibold))
                                    .veritasCleanPill(
                                        prominent: false,
                                        fill: VeritasPalette.sage.opacity(0.16),
                                        foreground: VeritasPalette.sage,
                                        horizontalPadding: 13,
                                        verticalPadding: 7
                                    )
                            }
                            .buttonStyle(.plain)

                            Spacer()
                        }
                    }
                    .padding(16)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                }
            }
        }
    }

    // MARK: - 2. Groups (Public & Private Creation + Invite Code Join + Shared Reading Plans)

    @ViewBuilder
    private var groupsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Button {
                    requireRulesThen { showCreateGroup = true }
                } label: {
                    Label(es ? "Crear Grupo" : "Create Group", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 11)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("comm_create_group_btn")
            }

            // Private Group Invite Code Bar
            HStack(spacing: 8) {
                Image(systemName: "lock.shield")
                    .foregroundStyle(VeritasPalette.gold)
                TextField(es ? "Código de grupo privado (ej. VER-402)" : "Private group code (e.g. VER-402)", text: $joinCodeInput)
                    .font(.subheadline)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                Button {
                    joinPrivateGroupByCode()
                } label: {
                    Text(es ? "Unirme" : "Join")
                        .font(.caption.weight(.bold))
                        .veritasCleanPill(prominent: !joinCodeInput.isEmpty, horizontalPadding: 14, verticalPadding: 7)
                }
                .buttonStyle(.plain)
                .disabled(joinCodeInput.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

            if visibleGroups.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "person.3.fill")
                        .font(.title2)
                        .foregroundStyle(VeritasPalette.gold)
                    Text(es ? "Crea un grupo público o privado para leer planes juntos y orar en Familia del Reino." : "Create a public or private group to read Bible plans together and pray in Kingdom Family.")
                        .font(.subheadline)
                        .foregroundStyle(VeritasPalette.muted)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(26)
                .background(VeritasPalette.card)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(visibleGroups) { grp in
                        let isPrivate = !(grp.is_public ?? true)
                        let joined = joinedGroupIds.contains(grp.id)
                        Button {
                            activeGroup = grp
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Label(isPrivate ? (es ? "Privado" : "Private") : (es ? "Público" : "Public"),
                                          systemImage: isPrivate ? "lock.fill" : "globe")
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(isPrivate ? VeritasPalette.gold.opacity(0.18) : VeritasPalette.sage.opacity(0.16))
                                        .foregroundStyle(isPrivate ? VeritasPalette.gold : VeritasPalette.sage)
                                        .clipShape(Capsule())
                                    Spacer()
                                    Text("\(grp.member_count ?? 1) \(es ? "miembros" : "members")")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(VeritasPalette.muted)
                                }

                                Text(grp.name)
                                    .font(.system(size: 18, weight: .semibold, design: .serif))
                                    .foregroundStyle(VeritasPalette.foreground)
                                    .multilineTextAlignment(.leading)

                                if let desc = grp.description, !desc.isEmpty {
                                    Text(desc)
                                        .font(.caption)
                                        .foregroundStyle(VeritasPalette.muted)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }

                                HStack {
                                    if let planTitle = grp.plan_title, !planTitle.isEmpty {
                                        Label(planTitle, systemImage: "book.pages.fill")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(VeritasPalette.gold)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    Text(joined ? (es ? "Miembro ›" : "Joined ›") : (es ? "Abrir ›" : "Open ›"))
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(VeritasPalette.gold)
                                }
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(VeritasPalette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 3. Friends (Friend Requests, Accept/Decline, Following & Read Plans Together)

    @ViewBuilder
    private var friendsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Button {
                    if auth.isAuthenticated { showAddFriend = true } else { auth.showAuthSheet = true }
                } label: {
                    Label(es ? "Agregar Amigo" : "Add Friend", systemImage: "person.badge.plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 11)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("comm_add_friend_btn")

                Button {
                    router.openPlans()
                } label: {
                    Label(es ? "Plan Juntos" : "Plan Together", systemImage: "book.pages")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .veritasCleanPill(prominent: false, horizontalPadding: 14, verticalPadding: 11)
                }
                .buttonStyle(.plain)
            }

            // Incoming Friend Requests
            if !incomingRequests.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(es ? "SOLICITUDES DE AMISTAD" : "FRIEND REQUESTS")
                        .font(.caption.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(VeritasPalette.gold)

                    ForEach(incomingRequests) { req in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(VeritasPalette.gold.opacity(0.2))
                                .frame(width: 40, height: 40)
                                .overlay(Text(String((req.name ?? "K").prefix(1)).uppercased()).font(.headline).foregroundStyle(VeritasPalette.gold))
                            Text(req.name ?? (es ? "Creyente" : "Believer"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(VeritasPalette.foreground)
                            Spacer()
                            Button {
                                Task { await respondToFriendRequest(req, accept: true) }
                            } label: {
                                Text(es ? "Aceptar" : "Accept")
                                    .font(.caption.weight(.bold))
                                    .veritasCleanPill(prominent: true, horizontalPadding: 12, verticalPadding: 7)
                            }
                            .buttonStyle(.plain)
                            Button {
                                Task { await respondToFriendRequest(req, accept: false) }
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(VeritasPalette.muted)
                                    .frame(width: 30, height: 30)
                                    .background(VeritasPalette.surface)
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(14)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }

            if !auth.isAuthenticated {
                VStack(spacing: 12) {
                    Image(systemName: "person.2.fill")
                        .font(.title2)
                        .foregroundStyle(VeritasPalette.gold)
                    Text(es ? "Inicia sesión para enviar solicitudes de amistad, seguir amigos y leer planes devocionales juntos." : "Sign in to send friend requests, follow friends, and read devotional plans together.")
                        .font(.subheadline)
                        .foregroundStyle(VeritasPalette.muted)
                        .multilineTextAlignment(.center)
                    Button {
                        auth.showAuthSheet = true
                    } label: {
                        Text(es ? "Iniciar sesión para conectar" : "Sign In to Connect")
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 20, verticalPadding: 11)
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)
                .padding(26)
                .background(VeritasPalette.card)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
            } else if friends.isEmpty && outgoingRequests.isEmpty {
                VStack(spacing: 10) {
                    Text(es ? "Aún no tienes amigos conectados. Toca 'Agregar Amigo' para invitar por correo o nombre." : "No friends connected yet. Tap 'Add Friend' to send a request by email or name.")
                        .font(.subheadline)
                        .foregroundStyle(VeritasPalette.muted)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(26)
                .background(VeritasPalette.card)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(friends) { friend in
                        let isFollowing = followingIds.contains(friend.id)
                        HStack(spacing: 12) {
                            Circle()
                                .fill(VeritasPalette.gold.opacity(0.2))
                                .frame(width: 42, height: 42)
                                .overlay(Text(String((friend.name ?? "K").prefix(1)).uppercased()).font(.headline).foregroundStyle(VeritasPalette.gold))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(friend.name ?? (es ? "Creyente" : "Believer"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.foreground)
                                Text(isFollowing ? (es ? "Siguiendo" : "Following") : (es ? "Amigo en Familia del Reino" : "Kingdom Family Friend"))
                                    .font(.caption2)
                                    .foregroundStyle(VeritasPalette.muted)
                            }
                            Spacer()
                            Button {
                                toggleFollow(friend)
                            } label: {
                                Text(isFollowing ? (es ? "Siguiendo" : "Following") : (es ? "Seguir" : "Follow"))
                                    .font(.caption.weight(.semibold))
                                    .veritasCleanPill(prominent: !isFollowing, horizontalPadding: 13, verticalPadding: 7)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(14)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                    }

                    ForEach(outgoingRequests) { pending in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(VeritasPalette.surface)
                                .frame(width: 40, height: 40)
                                .overlay(Image(systemName: "clock").font(.caption).foregroundStyle(VeritasPalette.muted))
                            Text(pending.name ?? pending.email ?? (es ? "Invitación" : "Invitation"))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(VeritasPalette.foreground)
                            Spacer()
                            Text(es ? "Pendiente" : "Pending")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(VeritasPalette.gold)
                        }
                        .padding(14)
                        .background(VeritasPalette.card.opacity(0.75))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
        }
    }

    // MARK: - Sheets (Zero Underlines, Clean VeritasSheetHeader, Auto-Moderated!)

    private var newWallPostSheet: some View {
        VStack(spacing: 0) {
            VeritasSheetHeader(
                title: es ? "Compartir Petición" : "Share Prayer Request",
                leadingTitle: loc.s("cancel"),
                onLeading: { showNewPost = false },
                trailingTitle: es ? "Publicar" : "Post",
                trailingDisabled: newPrayerText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ) {
                Task { await submitPrayerPost() }
            }
            Divider().overlay(VeritasPalette.hairline)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    if let validationWarning {
                        Label(validationWarning, systemImage: "exclamationmark.shield.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(VeritasPalette.softRed)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(VeritasPalette.softRed.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    TextField(es ? "Versículo relacionado (opcional, ej. Salmos 23:1)" : "Related Verse (optional, e.g. Psalms 23:1)", text: $newPrayerRef)
                        .font(.subheadline)
                        .padding(14)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    TextEditor(text: $newPrayerText)
                        .frame(minHeight: 160)
                        .padding(10)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

                    Label(es ? "Protegido por auto-moderación para cuidar a Familia del Reino." : "Protected by Kingdom Family auto-moderation for a safe community.", systemImage: "checkmark.shield.fill")
                        .font(.caption)
                        .foregroundStyle(VeritasPalette.muted)
                }
                .padding(16)
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }

    private var shareVerseArtSheet: some View {
        let safePhotos = ["goldenhour", "sunrise", "sea_boat", "mountains", "lily", "forest", "starfield", "pray_chapel"]
        let previewQuote = shareVerseText.trimmingCharacters(in: .whitespaces).isEmpty
            ? (es ? "Porque de tal manera amó Dios al mundo..." : "For God so loved the world...")
            : shareVerseText

        return VStack(spacing: 0) {
            VeritasSheetHeader(
                title: es ? "Compartir Arte Bíblico" : "Share Verse Image",
                leadingTitle: loc.s("cancel"),
                onLeading: { showShareVerseArt = false },
                trailingTitle: es ? "Compartir" : "Share",
                trailingDisabled: shareVerseRef.trimmingCharacters(in: .whitespaces).isEmpty
            ) {
                Task { await submitVerseArtPost() }
            }
            Divider().overlay(VeritasPalette.hairline)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    if let validationWarning {
                        Label(validationWarning, systemImage: "exclamationmark.shield.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(VeritasPalette.softRed)
                    }

                    // Live Safe Curated Verse Art Preview
                    ZStack {
                        if let url = VeritasPhotoCatalog.urls[shareVersePhoto] {
                            CachedPhotoBackground(urlString: url, grayscale: false, contrast: 1.05)
                        }
                        LinearGradient(colors: [Color.black.opacity(0.32), Color.black.opacity(0.70)], startPoint: .top, endPoint: .bottom)
                        VStack(spacing: 10) {
                            Text("“\(previewQuote)”")
                                .font(.system(size: 18, weight: .medium, design: .serif))
                                .multilineTextAlignment(.center)
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 16)
                            Text(loc.localizedBookRef(shareVerseRef).uppercased())
                                .font(.caption2.weight(.bold))
                                .tracking(1.3)
                                .foregroundStyle(Color(hex: "#E0BD7D"))
                        }
                    }
                    .frame(height: 196)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(safePhotos, id: \.self) { pid in
                                Button {
                                    shareVersePhoto = pid
                                } label: {
                                    ZStack {
                                        if let url = VeritasPhotoCatalog.urls[pid] {
                                            CachedPhotoBackground(urlString: url, grayscale: false, contrast: 1.05)
                                        }
                                    }
                                    .frame(width: 60, height: 60)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(shareVersePhoto == pid ? VeritasPalette.gold : VeritasPalette.hairline, lineWidth: shareVersePhoto == pid ? 2.5 : 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    TextField(es ? "Referencia (ej. Juan 3:16)" : "Verse Reference (e.g. John 3:16)", text: $shareVerseRef)
                        .padding(13)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    TextField(es ? "Texto del versículo" : "Verse text", text: $shareVerseText, axis: .vertical)
                        .lineLimit(2...4)
                        .padding(13)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    TextField(es ? "Reflexión breve (opcional)" : "Short reflection (optional)", text: $shareVerseCaption, axis: .vertical)
                        .lineLimit(2...3)
                        .padding(13)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(16)
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .presentationDetents([.large])
    }

    private var createGroupSheet: some View {
        let langCode = es ? "es" : "en"
        let planOptions = BibleCatalog.presetPlans.filter { $0.lang == langCode }.map(\.title)

        return VStack(spacing: 0) {
            VeritasSheetHeader(
                title: es ? "Crear Grupo" : "Create Group",
                leadingTitle: loc.s("cancel"),
                onLeading: { showCreateGroup = false },
                trailingTitle: es ? "Crear" : "Create",
                trailingDisabled: groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ) {
                Task { await submitCreateGroup() }
            }
            Divider().overlay(VeritasPalette.hairline)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    if let validationWarning {
                        Label(validationWarning, systemImage: "exclamationmark.shield.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(VeritasPalette.softRed)
                    }

                    TextField(es ? "Nombre del grupo" : "Group Name", text: $groupName)
                        .padding(14)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    TextField(es ? "Propósito o descripción" : "Description / Focus", text: $groupDesc, axis: .vertical)
                        .lineLimit(2...4)
                        .padding(14)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Text(es ? "PRIVACIDAD DEL GRUPO" : "GROUP VISIBILITY")
                        .font(.caption.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(VeritasPalette.muted)

                    HStack(spacing: 10) {
                        Button {
                            groupIsPublic = true
                        } label: {
                            Label(es ? "Grupo Público" : "Public Group", systemImage: "globe")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .veritasCleanPill(prominent: groupIsPublic, horizontalPadding: 14, verticalPadding: 11)
                        }
                        .buttonStyle(.plain)

                        Button {
                            groupIsPublic = false
                        } label: {
                            Label(es ? "Grupo Privado" : "Private Group", systemImage: "lock.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .veritasCleanPill(prominent: !groupIsPublic, horizontalPadding: 14, verticalPadding: 11)
                        }
                        .buttonStyle(.plain)
                    }

                    Text(groupIsPublic
                         ? (es ? "Cualquier miembro de Familia del Reino podrá encontrar y unirse a este grupo." : "Any Kingdom Family member can discover and join this group.")
                         : (es ? "Se generará un código privado exclusivo para invitar solo a tus amigos o familia." : "A private invite code will be generated so only invited friends or family can join."))
                        .font(.caption)
                        .foregroundStyle(VeritasPalette.muted)

                    Text(es ? "PLAN DE LECTURA COMPARTIDO (OPCIONAL)" : "SHARED READING PLAN (OPTIONAL)")
                        .font(.caption.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(VeritasPalette.muted)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(planOptions.prefix(6), id: \.self) { pTitle in
                                Button {
                                    groupPlanTitle = (groupPlanTitle == pTitle) ? "" : pTitle
                                } label: {
                                    Text(pTitle)
                                        .font(.caption.weight(.semibold))
                                        .veritasCleanPill(prominent: groupPlanTitle == pTitle, horizontalPadding: 12, verticalPadding: 8)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .presentationDetents([.large])
    }

    private var addFriendSheet: some View {
        VStack(spacing: 0) {
            VeritasSheetHeader(
                title: es ? "Enviar Solicitud de Amistad" : "Send Friend Request",
                leadingTitle: loc.s("cancel"),
                onLeading: { showAddFriend = false },
                trailingTitle: es ? "Enviar" : "Send",
                trailingDisabled: friendQueryInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ) {
                Task { await sendFriendRequest() }
            }
            Divider().overlay(VeritasPalette.hairline)

            VStack(alignment: .leading, spacing: 14) {
                Text(es ? "Ingresa el correo electrónico o nombre de usuario de tu amigo en Veritas." : "Enter your friend's email address or Veritas display name.")
                    .font(.subheadline)
                    .foregroundStyle(VeritasPalette.muted)
                TextField(es ? "Correo o nombre" : "Email or name", text: $friendQueryInput)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(14)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                Spacer()
            }
            .padding(16)
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .presentationDetents([.medium])
    }

    private var rulesCovenantSheet: some View {
        let rules: [(icon: String, titleEN: String, titleES: String, bodyEN: String, bodyES: String)] = [
            ("heart.fill", "Grace & Honor", "Gracia y Honor", "Speak with Christlike kindness, encouragement, and love toward every member.", "Habla con bondad, ánimo y amor de Cristo hacia cada miembro."),
            ("hand.raised.fill", "Zero Harassment (Auto-Block)", "Cero Acoso (Auto-Bloqueo)", "Harassment or abuse is immediately blocked and reported to protect our community.", "El acoso o abuso se bloquea y reporta de inmediato para proteger a todos."),
            ("text.badge.checkmark", "Clean & Pure Language", "Lenguaje Sano y Puro", "Profanity, slurs, and hate speech are filtered automatically before posting.", "El lenguaje ofensivo y de odio se filtra automáticamente antes de publicar."),
            ("photo.badge.checkmark", "Safe Sacred Media", "Imágenes Seguras y Edificantes", "Only curated Veritas Scripture artwork is allowed in shared verse images.", "Solo se permite arte bíblico verificado de Veritas en imágenes compartidas."),
            ("shield.checkered", "Zero Spam or Scams", "Cero Spam o Enlaces Peligrosos", "External promo links and repetitive flooding are blocked automatically.", "Los enlaces externos promocionales y el spam se bloquean automáticamente.")
        ]

        return VStack(spacing: 0) {
            VeritasSheetHeader(
                title: es ? "Pacto de Familia del Reino" : "Kingdom Family Covenant",
                trailingTitle: loc.s("done"),
                trailingProminent: false
            ) {
                showRulesSheet = false
            }
            Divider().overlay(VeritasPalette.hairline)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(rules.enumerated()), id: \.offset) { _, r in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: r.icon)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(VeritasPalette.gold)
                                .frame(width: 34, height: 34)
                                .background(VeritasPalette.gold.opacity(0.16))
                                .clipShape(Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text(es ? r.titleES : r.titleEN)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.foreground)
                                Text(es ? r.bodyES : r.bodyEN)
                                    .font(.caption)
                                    .foregroundStyle(VeritasPalette.muted)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Button {
                        acceptedRules = true
                        showRulesSheet = false
                        let next = pendingActionAfterRules
                        pendingActionAfterRules = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            next?()
                        }
                    } label: {
                        Text(es ? "Acepto las Reglas de Familia del Reino" : "I Agree to Kingdom Family Rules")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .veritasCleanPill(prominent: true, horizontalPadding: 18, verticalPadding: 13)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 6)
                }
                .padding(16)
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .presentationDetents([.large])
    }

    private func groupDetailSheet(_ grp: CommunityGroupItem) -> some View {
        let joined = joinedGroupIds.contains(grp.id)
        return VStack(spacing: 0) {
            VeritasSheetHeader(
                title: grp.name,
                trailingTitle: loc.s("done"),
                trailingProminent: true
            ) {
                activeGroup = nil
            }
            Divider().overlay(VeritasPalette.hairline)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    if let desc = grp.description, !desc.isEmpty {
                        Text(desc)
                            .font(.subheadline)
                            .foregroundStyle(VeritasPalette.foreground)
                    }

                    if !(grp.is_public ?? true), let code = grp.invite_code, !code.isEmpty {
                        HStack {
                            Label("\(es ? "Código privado" : "Private Invite Code"): \(code)", systemImage: "key.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(VeritasPalette.gold)
                            Spacer()
                            Button {
                                UIPasteboard.general.string = code
                                moderationToast = es ? "Código copiado: \(code)" : "Invite code copied: \(code)"
                            } label: {
                                Text(es ? "Copiar" : "Copy")
                                    .font(.caption.weight(.semibold))
                                    .veritasCleanPill(prominent: false, horizontalPadding: 12, verticalPadding: 6)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(14)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    if let planTitle = grp.plan_title, !planTitle.isEmpty {
                        Button {
                            activeGroup = nil
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                router.openPlans(planTitle: planTitle)
                            }
                        } label: {
                            HStack {
                                Label("\(es ? "Plan compartido" : "Shared Plan"): \(planTitle)", systemImage: "book.pages.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.gold)
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(VeritasPalette.gold)
                            }
                            .padding(14)
                            .background(VeritasPalette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        toggleJoinGroup(grp)
                    } label: {
                        Text(joined ? (es ? "Salir del Grupo" : "Leave Group") : (es ? "Unirme al Grupo" : "Join Group"))
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .veritasCleanPill(prominent: !joined, horizontalPadding: 16, verticalPadding: 12)
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }

    // MARK: - Actions & Base44 Backend Sync

    private func submitPrayerPost() async {
        let check = KingdomModerationEngine.shared.validateText(newPrayerText)
        guard check.allowed else {
            validationWarning = es ? check.reasonES : check.reasonEN
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            return
        }
        validationWarning = nil
        KingdomModerationEngine.shared.recordAcceptedPost(newPrayerText)

        let author = profileSync.resolvedDisplayName(fallback: es ? "Familia del Reino" : "Kingdom Family")
        var payload: [String: Any] = [
            "prayer_text": newPrayerText,
            "author_name": author,
            "post_type": "prayer",
            "prayed_count": 0,
            "likes_count": 0
        ]
        if !newPrayerRef.trimmingCharacters(in: .whitespaces).isEmpty { payload["verse_ref"] = newPrayerRef }

        if let created: PrayerWallPostItem = try? await Base44Client.shared.createEntity("PrayerWallPost", data: payload) {
            wallPosts.insert(created, at: 0)
        } else {
            let local = PrayerWallPostItem(id: UUID().uuidString, author_name: author, prayer_text: newPrayerText, verse_ref: newPrayerRef.isEmpty ? nil : newPrayerRef, post_type: "prayer", prayed_count: 0, likes_count: 0)
            wallPosts.insert(local, at: 0)
        }
        newPrayerText = ""; newPrayerRef = ""; showNewPost = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func submitVerseArtPost() async {
        let captionText = shareVerseCaption.trimmingCharacters(in: .whitespacesAndNewlines)
        let verseBody = shareVerseText.trimmingCharacters(in: .whitespacesAndNewlines)
        let combined = "\(verseBody) \(captionText)".trimmingCharacters(in: .whitespaces)
        if !combined.isEmpty {
            let check = KingdomModerationEngine.shared.validateText(combined)
            guard check.allowed else {
                validationWarning = es ? check.reasonES : check.reasonEN
                return
            }
            KingdomModerationEngine.shared.recordAcceptedPost(combined)
        }
        guard KingdomModerationEngine.shared.isSafePhotoId(shareVersePhoto) else { return }
        validationWarning = nil

        let author = profileSync.resolvedDisplayName(fallback: es ? "Familia del Reino" : "Kingdom Family")
        let payload: [String: Any] = [
            "author_name": author,
            "post_type": "verse_art",
            "verse_ref": shareVerseRef,
            "verse_text": verseBody.isEmpty ? shareVerseRef : verseBody,
            "photo_id": shareVersePhoto,
            "prayer_text": captionText,
            "prayed_count": 0,
            "likes_count": 1
        ]
        if let created: PrayerWallPostItem = try? await Base44Client.shared.createEntity("PrayerWallPost", data: payload) {
            wallPosts.insert(created, at: 0)
        } else {
            let local = PrayerWallPostItem(id: UUID().uuidString, author_name: author, prayer_text: captionText, verse_ref: shareVerseRef, verse_text: verseBody.isEmpty ? shareVerseRef : verseBody, photo_id: shareVersePhoto, post_type: "verse_art", prayed_count: 0, likes_count: 1)
            wallPosts.insert(local, at: 0)
        }
        shareVerseCaption = ""; shareVerseText = ""; showShareVerseArt = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func submitCreateGroup() async {
        let check = KingdomModerationEngine.shared.validateText("\(groupName) \(groupDesc)")
        guard check.allowed else {
            validationWarning = es ? check.reasonES : check.reasonEN
            return
        }
        validationWarning = nil
        let inviteCode = groupIsPublic ? nil : "VER-\(Int.random(in: 100...999))"
        var payload: [String: Any] = [
            "name": groupName.trimmingCharacters(in: .whitespacesAndNewlines),
            "description": groupDesc.trimmingCharacters(in: .whitespacesAndNewlines),
            "is_public": groupIsPublic,
            "member_count": 1
        ]
        if let inviteCode { payload["invite_code"] = inviteCode }
        if !groupPlanTitle.isEmpty { payload["plan_title"] = groupPlanTitle }

        let created: CommunityGroupItem
        if let remote: CommunityGroupItem = try? await Base44Client.shared.createEntity("StudyGroup", data: payload) {
            created = remote
        } else {
            created = CommunityGroupItem(id: UUID().uuidString, name: groupName, description: groupDesc, category: "general", member_count: 1, is_public: groupIsPublic, invite_code: inviteCode, plan_title: groupPlanTitle.isEmpty ? nil : groupPlanTitle, created_date: ISO8601DateFormatter().string(from: Date()))
        }
        groups.insert(created, at: 0)
        joinedGroupIds.insert(created.id)
        UserDefaults.standard.set(Array(joinedGroupIds), forKey: "veritas_joined_groups")
        moderationToast = inviteCode != nil
            ? (es ? "Grupo privado creado · Código: \(inviteCode!)" : "Private group created · Code: \(inviteCode!)")
            : (es ? "Grupo público creado" : "Public group created")
        groupName = ""; groupDesc = ""; groupPlanTitle = ""; showCreateGroup = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func joinPrivateGroupByCode() {
        let code = joinCodeInput.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if let found = groups.first(where: { ($0.invite_code ?? "").uppercased() == code }) {
            joinedGroupIds.insert(found.id)
            UserDefaults.standard.set(Array(joinedGroupIds), forKey: "veritas_joined_groups")
            joinCodeInput = ""
            activeGroup = found
            moderationToast = es ? "Te uniste a \(found.name)" : "Joined \(found.name)"
        } else {
            moderationToast = es ? "No se encontró un grupo con el código \(code)." : "No private group found with code \(code)."
        }
    }

    private func toggleJoinGroup(_ grp: CommunityGroupItem) {
        if joinedGroupIds.contains(grp.id) {
            joinedGroupIds.remove(grp.id)
        } else {
            joinedGroupIds.insert(grp.id)
            if let idx = groups.firstIndex(where: { $0.id == grp.id }) {
                let nextCount = (groups[idx].member_count ?? 1) + 1
                groups[idx].member_count = nextCount
                if auth.isAuthenticated {
                    Task {
                        _ = try? await Base44Client.shared.updateEntity("StudyGroup", id: grp.id, data: ["member_count": nextCount]) as CommunityGroupItem
                    }
                }
            }
        }
        UserDefaults.standard.set(Array(joinedGroupIds), forKey: "veritas_joined_groups")
    }

    private func sendFriendRequest() async {
        let target = friendQueryInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !target.isEmpty else { return }
        if auth.isAuthenticated {
            let _: GenericEntity? = try? await Base44Client.shared.invokeFunction("community", payload: [
                "action": "friends.request",
                "target": target
            ])
        }
        outgoingRequests.insert(CommunityFriend(id: UUID().uuidString, userId: nil, name: target, email: target, is_following: true), at: 0)
        friendQueryInput = ""
        showAddFriend = false
        moderationToast = es ? "Solicitud de amistad enviada a \(target)" : "Friend request sent to \(target)"
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func respondToFriendRequest(_ req: CommunityFriend, accept: Bool) async {
        incomingRequests.removeAll { $0.id == req.id }
        if accept {
            friends.insert(req, at: 0)
            followingIds.insert(req.id)
            UserDefaults.standard.set(Array(followingIds), forKey: "veritas_following_ids")
        }
        if auth.isAuthenticated {
            let _: GenericEntity? = try? await Base44Client.shared.invokeFunction("community", payload: [
                "action": accept ? "friends.accept" : "friends.decline",
                "requestId": req.id
            ])
        }
    }

    private func toggleFollow(_ friend: CommunityFriend) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if followingIds.contains(friend.id) {
            followingIds.remove(friend.id)
        } else {
            followingIds.insert(friend.id)
        }
        UserDefaults.standard.set(Array(followingIds), forKey: "veritas_following_ids")
    }

    private func handleModerationReport(post: PrayerWallPostItem, reason: String, autoBlockAuthor: Bool) {
        hiddenPostIds.insert(post.id)
        UserDefaults.standard.set(Array(hiddenPostIds), forKey: "veritas_hidden_wall_posts")
        if autoBlockAuthor, let author = post.author_name, !author.isEmpty {
            blockedAuthors.insert(author.lowercased())
            UserDefaults.standard.set(Array(blockedAuthors), forKey: "veritas_blocked_authors")
        }
        UserProfileSyncManager.shared.persistCurrentState(syncToCloud: false)
        Task {
            let _: GenericEntity? = try? await Base44Client.shared.createEntity("ContentReport", data: [
                "post_id": post.id,
                "author_name": post.author_name ?? "",
                "reporter_id": auth.user?.id ?? "guest",
                "reason": reason,
                "auto_blocked": autoBlockAuthor
            ])
        }
        moderationToast = autoBlockAuthor
            ? (es ? "Acoso reportado y usuario auto-bloqueado." : "Harassment reported and author auto-blocked.")
            : (es ? "Contenido reportado y ocultado." : "Content reported and hidden.")
        moderatingPost = nil
    }

    private func blockAuthor(_ author: String) {
        blockedAuthors.insert(author.lowercased())
        UserDefaults.standard.set(Array(blockedAuthors), forKey: "veritas_blocked_authors")
        UserProfileSyncManager.shared.persistCurrentState(syncToCloud: false)
        moderationToast = es ? "\(author) fue bloqueado." : "\(author) has been blocked."
        moderatingPost = nil
    }

    private func loadCommunity() async {
        isLoading = true
        defer { isLoading = false }
        async let wallTask: [PrayerWallPostItem] = (try? Base44Client.shared.listEntities("PrayerWallPost", sort: "-created_date", limit: 50)) ?? []
        async let grpTask: [CommunityGroupItem] = (try? Base44Client.shared.listEntities("StudyGroup", sort: "-created_date", limit: 50)) ?? []
        let (posts, grps) = await (wallTask, grpTask)
        wallPosts = posts
        groups = grps

        if auth.isAuthenticated,
           let res: CommunityFriendsResponse = try? await Base44Client.shared.invokeFunction("community", payload: ["action": "friends.list"]) {
            friends = res.friends ?? []
            incomingRequests = res.incoming ?? []
            outgoingRequests = res.outgoing ?? []
        }
    }

    private func toggleLike(_ post: PrayerWallPostItem) async {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let wasLiked = likedPostIds.contains(post.id)
        if wasLiked { likedPostIds.remove(post.id) } else { likedPostIds.insert(post.id) }
        UserDefaults.standard.set(Array(likedPostIds), forKey: "veritas_liked_posts")
        let next = max(0, (post.likes_count ?? 0) + (wasLiked ? -1 : 1))
        if let idx = wallPosts.firstIndex(where: { $0.id == post.id }) {
            wallPosts[idx].likes_count = next
        }
        if auth.isAuthenticated {
            _ = try? await Base44Client.shared.updateEntity("PrayerWallPost", id: post.id, data: ["likes_count": next]) as PrayerWallPostItem
        }
    }

    private func prayForPost(_ post: PrayerWallPostItem) async {
        let next = (post.prayed_count ?? 0) + 1
        if let idx = wallPosts.firstIndex(where: { $0.id == post.id }) {
            wallPosts[idx].prayed_count = next
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if auth.isAuthenticated {
            _ = try? await Base44Client.shared.updateEntity("PrayerWallPost", id: post.id, data: ["prayed_count": next]) as PrayerWallPostItem
        }
    }
}
