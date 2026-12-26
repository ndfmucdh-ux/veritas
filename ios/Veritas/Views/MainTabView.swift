import SwiftUI
import WebKit

/// Modern Liquid-Glass 5-Tab Shell: Home | Bible | Plans | Discover | You
/// Uses a single active NavigationStack per tab (proven rock-solid on iOS 26/27 for native hit-testing & swipe-back!)
/// paired with a floating frosted-glass capsule bottom dock.
struct MainTabView: View {
    @ObservedObject var router: AppRouter
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var theme = ThemeManager.shared
    @ObservedObject var profileSync = UserProfileSyncManager.shared

    var body: some View {
        ZStack(alignment: .bottom) {
            // Single active tab root — prevents multi-stack gesture/invalidation glitches on iOS 27
            Group {
                switch router.selectedTab {
                case .home:
                    NavigationStack(path: $router.homePath) {
                        HomeView()
                            .navigationDestination(for: HomePushRoute.self) { route in
                                destinationView(for: route)
                            }
                    }

                case .read:
                    NavigationStack {
                        BibleReaderView()
                    }

                case .plans:
                    NavigationStack {
                        PlansView()
                    }

                case .discover:
                    NavigationStack {
                        DiscoverView()
                    }

                case .you:
                    NavigationStack(path: $router.youPath) {
                        YouHubView()
                            .navigationDestination(for: MoreDestination.self) { dest in
                                youDestinationView(for: dest)
                            }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(VeritasPalette.background.ignoresSafeArea())

            // Floating Golden V AI Guide FAB + Floating Frosted Glass Tab Dock
            if !router.isFocusReadingMode {
                VStack(spacing: 10) {
                    HStack {
                        Spacer()
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            router.assistantInitialAgent = "veritas_guide"
                            router.showAssistant = true
                        } label: {
                            Image("BrandIcon")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 46, height: 46)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(VeritasGoldPulseOverlay(cornerRadius: 14, intensity: 1.15, animated: true))
                                .shadow(color: Color.black.opacity(0.28), radius: 10, y: 4)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("veritas_ai_fab")
                        .accessibilityLabel(loc.language == .es ? "Abrir Guía IA Veritas" : "Open Veritas AI Guide")
                    }
                    .padding(.horizontal, 16)

                    VeritasGlassTabBar(
                        selectedTab: $router.selectedTab,
                        avatarImage: profileSync.profileAvatarImage,
                        initial: profileSync.resolvedInitial(),
                        loc: loc
                    ) { tapped in
                        if tapped == router.selectedTab {
                            if tapped == .home { router.homePath = [] }
                            if tapped == .you { router.youPath = [] }
                        } else {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            router.selectedTab = tapped
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, max(VeritasSafeArea.bottom - 18, 8))
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .sheet(isPresented: $router.showAssistant) {
            AssistantView(selectedAgentId: router.assistantInitialAgent)
        }
        .sheet(isPresented: $auth.showAuthSheet) {
            AuthView()
        }
    }

    @ViewBuilder
    private func destinationView(for route: HomePushRoute) -> some View {
        switch route {
        case .search: SearchView()
        case .plans: PlansView()
        case .prayerJournal: PrayerJournalView()
        case .studyCenter: StudyCenterView()
        case .community: CommunityView()
        case .verseArt: VerseArtView()
        case .profile: ProfileView()
        case .offlineDownloads: OfflineDownloadsView()
        case .audioStudio: AudioBibleStudioView()
        case .notes: LibraryView()
        case .give: SowASeedView()
        case .bibleCharacters: BibleCharactersView()
        case .bibleCharacterDetail(let charId):
            if let profile = BibleCharactersCatalog.character(byId: charId) {
                BibleCharacterDetailView(character: profile)
            } else {
                BibleCharactersView()
            }
        case .discoverCategory(let cat):
            DemographicHubView(category: cat)
        }
    }

    @ViewBuilder
    private func youDestinationView(for dest: MoreDestination) -> some View {
        switch dest {
        case .search: SearchView()
        case .plans: PlansView()
        case .prayerJournal: PrayerJournalView()
        case .studyCenter: StudyCenterView()
        case .community: CommunityView()
        case .verseArt: VerseArtView()
        case .profile: ProfileView()
        case .offlineDownloads: OfflineDownloadsView()
        case .audioStudio: AudioBibleStudioView()
        case .notes: LibraryView()
        case .give: SowASeedView()
        case .bibleCharacters: BibleCharactersView()
        case .assistant: AssistantView()
        }
    }
}

// MARK: - Floating Liquid-Glass 5-Tab Capsule Dock

private struct VeritasGlassTabBar: View {
    @Binding var selectedTab: MainTab
    let avatarImage: UIImage?
    let initial: String
    @ObservedObject var loc: LocalizationManager
    let onSelect: (MainTab) -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let isDark = colorScheme == .dark
        HStack(spacing: 4) {
            tabButton(.home, title: loc.tabTitle("home"), icon: "house", activeIcon: "house.fill", id: "tab_home")
            tabButton(.read, title: loc.tabTitle("read"), icon: "book.closed", activeIcon: "book.closed.fill", id: "tab_read")
            tabButton(.plans, title: loc.tabTitle("plans"), icon: "checkmark.square", activeIcon: "checkmark.square.fill", id: "tab_plans")
            tabButton(.discover, title: loc.tabTitle("discover"), icon: "magnifyingglass", activeIcon: "magnifyingglass", id: "tab_discover")
            youTabButton
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule().fill(isDark ? Color(hex: "#191714").opacity(0.76) : Color(hex: "#FFFDF9").opacity(0.84))
            }
        )
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(
                    LinearGradient(
                        colors: [
                            isDark ? Color.white.opacity(0.18) : Color(hex: "#9A742E").opacity(0.22),
                            isDark ? Color(hex: "#E0BD7D").opacity(0.16) : Color.black.opacity(0.06)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
        )
        .shadow(color: Color.black.opacity(isDark ? 0.42 : 0.14), radius: 20, y: 8)
        .frame(maxWidth: 480)
    }

    private func tabButton(_ tab: MainTab, title: String, icon: String, activeIcon: String, id: String) -> some View {
        let active = selectedTab == tab
        return Button {
            onSelect(tab)
        } label: {
            VStack(spacing: 3) {
                Image(systemName: active ? activeIcon : icon)
                    .font(.system(size: 18, weight: active ? .semibold : .regular))
                Text(title)
                    .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(active ? VeritasPalette.foreground : VeritasPalette.muted)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(active ? VeritasPalette.surfaceHigh.opacity(colorScheme == .dark ? 0.92 : 0.85) : Color.clear)
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private var youTabButton: some View {
        let active = selectedTab == .you
        return Button {
            onSelect(.you)
        } label: {
            VStack(spacing: 3) {
                Group {
                    if let avatarImage {
                        Image(uiImage: avatarImage)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } else {
                        ZStack {
                            Circle()
                                .fill(active ? VeritasPalette.gold.opacity(0.28) : VeritasPalette.surface)
                            Text(initial)
                                .font(.system(size: 11, weight: .bold, design: .serif))
                                .foregroundStyle(active ? VeritasPalette.gold : VeritasPalette.muted)
                        }
                    }
                }
                .frame(width: 22, height: 22)
                .clipShape(Circle())
                .overlay(
                    Circle().stroke(active ? VeritasPalette.gold : VeritasPalette.muted.opacity(0.35), lineWidth: active ? 1.4 : 0.8)
                )

                Text(loc.tabTitle("you"))
                    .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(active ? VeritasPalette.foreground : VeritasPalette.muted)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(active ? VeritasPalette.surfaceHigh.opacity(colorScheme == .dark ? 0.92 : 0.85) : Color.clear)
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("tab_you")
    }
}

// MARK: - Personal Sanctuary ("You" Tab Hub — Notes, Prayer, Study, Offline & Profile)

struct YouHubView: View {
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var theme = ThemeManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var profileSync = UserProfileSyncManager.shared
    @Environment(\.horizontalSizeClass) private var hSizeClass

    private var es: Bool { loc.language == .es }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack(alignment: .center) {
                    Text(loc.tabTitle("you"))
                        .font(.system(size: 32, weight: .bold, design: .serif))
                        .foregroundStyle(VeritasPalette.foreground)
                    Spacer()
                    Button {
                        router.youPath.append(.profile)
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(VeritasPalette.gold)
                            .frame(width: 40, height: 40)
                            .background(VeritasPalette.surface)
                            .clipShape(Circle())
                            .overlay(VeritasGoldPulseOverlay(isCapsule: true, intensity: 0.7))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("you_settings_btn")
                }

                // Warm Profile Identity Hero Card
                Button {
                    if auth.isAuthenticated {
                        router.youPath.append(.profile)
                    } else {
                        auth.showAuthSheet = true
                    }
                } label: {
                    ZStack(alignment: .bottomLeading) {
                        if let customHero = profileSync.profileHeroImage {
                            Image(uiImage: customHero)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 158)
                                .clipped()
                        } else if let urlStr = VeritasPhotoCatalog.urls[profileSync.profileHeroPhotoId] ?? VeritasPhotoCatalog.urls["goldenhour"] {
                            CachedPhotoBackground(urlString: urlStr, grayscale: false, contrast: 1.04)
                                .frame(height: 158)
                        } else {
                            LinearGradient(colors: [Color(hex: "#2C2319"), Color(hex: "#161310")], startPoint: .topLeading, endPoint: .bottomTrailing)
                                .frame(height: 158)
                        }

                        LinearGradient(
                            colors: [Color.black.opacity(0.15), Color.black.opacity(0.76)],
                            startPoint: .top,
                            endPoint: .bottom
                        )

                        HStack(spacing: 14) {
                            Group {
                                if let avatar = profileSync.profileAvatarImage {
                                    Image(uiImage: avatar)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                } else {
                                    ZStack {
                                        Color(hex: "#25201A")
                                        Text(profileSync.resolvedInitial())
                                            .font(.system(size: 24, weight: .bold, design: .serif))
                                            .foregroundStyle(Color(hex: "#E0BD7D"))
                                    }
                                }
                            }
                            .frame(width: 58, height: 58)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color(hex: "#E0BD7D"), lineWidth: 1.8))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(profileSync.resolvedDisplayName(fallback: loc.s("beloved")))
                                    .font(.system(size: 21, weight: .semibold, design: .serif))
                                    .foregroundStyle(Color.white)
                                Text(auth.isAuthenticated
                                     ? (profileSync.customProfileTitle.isEmpty ? (es ? "Editar perfil, tema e idioma" : "Edit profile, theme & language") : profileSync.customProfileTitle)
                                     : loc.s("signIn"))
                                    .font(.caption)
                                    .foregroundStyle(Color.white.opacity(0.84))
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color(hex: "#E0BD7D"))
                        }
                        .padding(16)
                    }
                    .frame(height: 158)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(VeritasGoldPulseOverlay(cornerRadius: 22, intensity: 0.72))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("you_profile_hero")

                // Primary 2x2 Sanctuary Cards (Notes, Prayer Journal, Study Center, Offline)
                VStack(alignment: .leading, spacing: 10) {
                    Text(loc.s("yourSanctuary"))
                        .font(.caption.weight(.semibold))
                        .tracking(1.4)
                        .foregroundStyle(VeritasPalette.muted)

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: hSizeClass == .regular ? 4 : 2),
                        spacing: 12
                    ) {
                        sanctuaryTile(
                            title: loc.s("notesLibrary"),
                            subtitle: es ? "Notas, subrayados y marcadores" : "Notes, highlights & bookmarks",
                            icon: "pencil.and.outline",
                            accent: VeritasPalette.gold,
                            dest: .notes,
                            id: "you_notes_tile"
                        )
                        sanctuaryTile(
                            title: loc.s("prayerJournal"),
                            subtitle: loc.s("prayerSub"),
                            icon: "hands.sparkles.fill",
                            accent: VeritasPalette.terracotta,
                            dest: .prayerJournal,
                            id: "you_prayer_tile"
                        )
                        sanctuaryTile(
                            title: loc.s("studyCenter"),
                            subtitle: es ? "Hebreo, Griego y comentarios" : "Hebrew, Greek & commentary",
                            icon: "graduationcap.fill",
                            accent: VeritasPalette.sage,
                            dest: .studyCenter,
                            id: "you_study_tile"
                        )
                        sanctuaryTile(
                            title: loc.s("offlineBiblesAudio"),
                            subtitle: es ? "Biblias y audio sin internet" : "Offline Bibles & audio",
                            icon: "arrow.down.circle.fill",
                            accent: VeritasPalette.softBlue,
                            dest: .offlineDownloads,
                            id: "you_offline_tile"
                        )
                    }
                }

                // Studio & Tools List
                VStack(spacing: 10) {
                    studioRow(
                        title: loc.s("bibleCharacters"),
                        subtitle: loc.s("bibleCharactersSub"),
                        icon: "person.text.rectangle.fill",
                        color: VeritasPalette.gold,
                        dest: .bibleCharacters
                    )
                    studioRow(
                        title: loc.s("sowSeedTitle"),
                        subtitle: loc.s("sowSeedSub"),
                        icon: "heart.fill",
                        color: VeritasPalette.ember,
                        dest: .give
                    )
                    studioRow(
                        title: loc.s("verseArtStudio"),
                        subtitle: es ? "28+ fondos, degradados y arte IA" : "28+ curated photos, gradients & AI art",
                        icon: "photo.artframe",
                        color: VeritasPalette.gold,
                        dest: .verseArt
                    )
                    studioRow(
                        title: es ? "Estudio de Audio Bíblico" : "Audio Bible Studio",
                        subtitle: es ? "Listas de reproducción, temporizador y narración" : "Playlists, sleep timer & studio narration",
                        icon: "headphones",
                        color: VeritasPalette.terracotta,
                        dest: .audioStudio
                    )
                    studioRow(
                        title: loc.s("community"),
                        subtitle: es ? "Muro de oración, grupos y amigos" : "Prayer wall, study groups & friends",
                        icon: "person.3.fill",
                        color: VeritasPalette.sage,
                        dest: .community
                    )
                    Button {
                        router.assistantInitialAgent = "veritas_guide"
                        router.showAssistant = true
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "sparkles")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(VeritasPalette.gold)
                                .frame(width: 40, height: 40)
                                .background(VeritasPalette.gold.opacity(0.16))
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(es ? "Asistentes IA de Veritas" : "Veritas AI Assistants")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.foreground)
                                Text(es ? "Guía, Biblioteca IA, Teología y Oración" : "Guide, Library AI, Theology & Prayer helpers")
                                    .font(.caption)
                                    .foregroundStyle(VeritasPalette.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(VeritasPalette.muted)
                        }
                        .padding(14)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(VeritasGoldPulseOverlay(cornerRadius: 16, intensity: 0.55))
                    }
                    .buttonStyle(.plain)

                    studioRow(
                        title: loc.s("profileSettings"),
                        subtitle: "\(loc.s("theme")): \(theme.mode.label) · \(loc.language.label)",
                        icon: "slider.horizontal.3",
                        color: VeritasPalette.gold,
                        dest: .profile
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 130)
            .frame(maxWidth: hSizeClass == .regular ? 820 : .infinity)
            .frame(maxWidth: .infinity)
        }
        .veritasHideScrollEdgeEffects()
        .background(VeritasPalette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func sanctuaryTile(title: String, subtitle: String, icon: String, accent: Color, dest: MoreDestination, id: String) -> some View {
        Button {
            router.youPath.append(dest)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(accent)
                    .frame(width: 40, height: 40)
                    .background(accent.opacity(0.16))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundStyle(VeritasPalette.foreground)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(VeritasPalette.muted)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(VeritasGoldPulseOverlay(cornerRadius: 18, intensity: 0.62))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func studioRow(title: String, subtitle: String, icon: String, color: Color, dest: MoreDestination) -> some View {
        Button {
            router.youPath.append(dest)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(color)
                    .frame(width: 40, height: 40)
                    .background(color.opacity(0.16))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(VeritasPalette.foreground)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(VeritasPalette.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(VeritasPalette.muted)
            }
            .padding(14)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(VeritasGoldPulseOverlay(cornerRadius: 16, intensity: 0.55))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Sow a Seed / Nonprofit Church Ministry Giving Page (Embedded NDFM Mercantile Bank Portal)

struct SowASeedView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var loc = LocalizationManager.shared

    private let mercantileGivingURL = "https://app.autobooks.co/pay/nacion-de-fe-una-casa-de-hijos"
    private let mercantileLogoURL = "https://media.base44.com/images/public/69d3233a0a95b78e1102b256/b97d02512_uuid873CAAE0-C908-4CAA-8513-11EA4C50DBF9code001library1type1mode1loctruecaptrue.jpeg"

    @State private var mode: String = "vision" // vision | give
    @State private var webLoading: Bool = true
    @State private var webCanGoBack: Bool = false
    @State private var copiedRouting: Bool = false

    private var es: Bool { loc.language == .es }

    var body: some View {
        VStack(spacing: 0) {
            // Clean Editorial Top Header + Pill Switcher
            HStack(spacing: 10) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(VeritasPalette.foreground)
                        .frame(width: 38, height: 38)
                        .background(VeritasPalette.surface)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("sow_seed_back")

                Text(loc.s("sowSeed"))
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(VeritasPalette.foreground)

                Spacer()

                if mode == "give", let url = URL(string: mercantileGivingURL) {
                    Button {
                        UIApplication.shared.open(url)
                    } label: {
                        Label("Safari", systemImage: "safari")
                            .font(.caption.weight(.semibold))
                            .veritasCleanPill(prominent: false, horizontalPadding: 12, verticalPadding: 7)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 10)

            // Contemporary Mode Switcher: Vision & Impact | Give In-App
            HStack(spacing: 8) {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.easeInOut(duration: 0.18)) { mode = "vision" }
                } label: {
                    Label(loc.s("visionImpact"), systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .veritasCleanPill(prominent: mode == "vision", horizontalPadding: 12, verticalPadding: 10)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("sow_tab_vision")

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.easeInOut(duration: 0.18)) { mode = "give" }
                } label: {
                    Label(loc.s("giveInApp"), systemImage: "heart.fill")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .veritasCleanPill(prominent: mode == "give", horizontalPadding: 12, verticalPadding: 10)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("sow_tab_give")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)

            if mode == "give" {
                ZStack(alignment: .top) {
                    VeritasInAppGivingWebView(
                        urlString: mercantileGivingURL,
                        isLoading: $webLoading,
                        canGoBack: $webCanGoBack
                    )
                    .padding(.bottom, 86)

                    if webLoading {
                        ProgressView()
                            .progressViewStyle(.linear)
                            .tint(VeritasPalette.gold)
                    }
                }
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        // Hero Scripture Card
                        VeritasPhotoCard(
                            photo: "wheat",
                            watermarkIcon: "leaf.fill",
                            watermarkSize: 80,
                            cornerRadius: 22,
                            warmColor: true,
                            veilTopOpacity: 0.34,
                            veilBottomOpacity: 0.80
                        ) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(es ? "SIEMBRAS Y OFRENDAS DEL REINO" : "SOWING INTO THE KINGDOM")
                                    .font(.caption2.weight(.bold))
                                    .tracking(1.6)
                                    .foregroundStyle(Color(hex: "#E0BD7D"))

                                Text(es
                                     ? "“Cada uno dé como propuso en su corazón: no con tristeza, ni por necesidad, porque Dios ama al dador alegre.”"
                                     : "“Each of you should give what you have decided in your heart to give, not reluctantly or under compulsion, for God loves a cheerful giver.”")
                                    .font(.system(size: 18, design: .serif).italic())
                                    .foregroundStyle(Color.white)
                                    .lineSpacing(4)

                                Text(es ? "— 2 Corintios 9:7" : "— 2 Corinthians 9:7")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Color(hex: "#E0BD7D"))
                            }
                            .padding(20)
                        }

                        // Primary CTA -> Opens Mercantile Bank Nonprofit Portal Directly In-App
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            withAnimation(.easeInOut(duration: 0.2)) { mode = "give" }
                        } label: {
                            Label(loc.s("giveNow"), systemImage: "heart.fill")
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .veritasCleanPill(prominent: true, horizontalPadding: 20, verticalPadding: 14)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("sow_open_portal_btn")

                        // Ministry Impact Pillars
                        VStack(alignment: .leading, spacing: 12) {
                            Text(es ? "CÓMO CRECE TU SEMILLA" : "HOW YOUR SEED GROWS")
                                .font(.caption.weight(.bold))
                                .tracking(1.2)
                                .foregroundStyle(VeritasPalette.muted)

                            impactRow(
                                icon: "book.pages.fill",
                                title: es ? "Palabra y Audio Sin Costo" : "Free Scripture & Audio for All",
                                body: es ? "Manteniendo Lux Veritas, sus 158+ Biblias, planes y herramientas de estudio accesibles gratuitamente en todo el mundo." : "Keeping Lux Veritas, 158+ Bible versions, plans, and study tools freely accessible worldwide."
                            )
                            impactRow(
                                icon: "person.3.fill",
                                title: es ? "Familia del Reino y Generaciones" : "Kingdom Family & Next Generations",
                                body: es ? "Impulsando recursos para niños, jóvenes, matrimonios, nuevos creyentes y discipulado en nuestra comunidad." : "Fueling discipleship, stories, and devotionals for kids, youth, marriages, and new believers."
                            )
                            impactRow(
                                icon: "globe.americas.fill",
                                title: es ? "Misiones y Proyectos NDFM" : "NDFM Ministry & Outreach Projects",
                                body: es ? "Respaldando los proyectos comunitarios, medios y expansión ministerial de Nación de Fe Una Casa de Hijos." : "Supporting community outreach, media ministry, and church projects through Nación de Fe Una Casa de Hijos."
                            )
                        }

                        // Verified Nonprofit Mercantile Bank Account Card
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                CachedPhotoBackground(urlString: mercantileLogoURL, grayscale: false, contrast: 1.0)
                                    .frame(width: 46, height: 46)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("MERCANTILE BANK OF MICHIGAN")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .tracking(1.3)
                                        .foregroundStyle(VeritasPalette.gold)
                                    Text("Nación de Fe Una Casa de Hijos")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(VeritasPalette.foreground)
                                    Text(es ? "Cuenta Oficial de Iglesia Sin Fines de Lucro" : "Official Nonprofit Church Account")
                                        .font(.caption2)
                                        .foregroundStyle(VeritasPalette.sage)
                                }
                            }

                            Divider().overlay(VeritasPalette.hairline)

                            HStack {
                                Text("\(es ? "Ruta (Routing)" : "Routing"): 072413735")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(VeritasPalette.foreground)
                                Spacer()
                                Button {
                                    UIPasteboard.general.string = "072413735"
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    copiedRouting = true
                                } label: {
                                    Text(copiedRouting ? (es ? "Copiado ✓" : "Copied ✓") : (es ? "Copiar" : "Copy"))
                                        .font(.caption2.weight(.bold))
                                        .veritasCleanPill(prominent: false, horizontalPadding: 11, verticalPadding: 5)
                                }
                                .buttonStyle(.plain)
                            }

                            Text(es
                                 ? "Todas las funciones de Lux Veritas son 100% gratuitas. Toda siembra es una donación voluntaria destinada directamente a nuestra cuenta sin fines de lucro en Mercantile Bank."
                                 : "Every feature in Lux Veritas is 100% free. Donations are voluntary charitable gifts processed directly through our nonprofit church account at Mercantile Bank.")
                                .font(.caption2)
                                .foregroundStyle(VeritasPalette.muted)
                                .lineSpacing(3)
                        }
                        .padding(16)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(VeritasGoldPulseOverlay(cornerRadius: 20, intensity: 0.65))
                    }
                    .padding(16)
                    .padding(.bottom, 134)
                }
                .veritasHideScrollEdgeEffects()
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func impactRow(icon: String, title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(VeritasPalette.gold)
                .frame(width: 38, height: 38)
                .background(VeritasPalette.gold.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(VeritasPalette.foreground)
                Text(body)
                    .font(.caption)
                    .foregroundStyle(VeritasPalette.muted)
                    .lineSpacing(3)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VeritasPalette.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
    }
}

private struct VeritasInAppGivingWebView: UIViewRepresentable {
    let urlString: String
    @Binding var isLoading: Bool
    @Binding var canGoBack: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        let wv = WKWebView(frame: .zero, configuration: cfg)
        wv.navigationDelegate = context.coordinator
        wv.isOpaque = false
        wv.backgroundColor = .clear
        wv.scrollView.backgroundColor = .clear
        if let url = URL(string: urlString) {
            wv.load(URLRequest(url: url))
        }
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        let parent: VeritasInAppGivingWebView
        init(_ parent: VeritasInAppGivingWebView) { self.parent = parent }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            Task { @MainActor in
                parent.isLoading = true
                parent.canGoBack = webView.canGoBack
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { @MainActor in
                parent.isLoading = false
                parent.canGoBack = webView.canGoBack
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                parent.isLoading = false
            }
        }
    }
}
