import SwiftUI

/// Persistent in-memory store for Home data so switching tabs NEVER reloads or flickers VOTD, Daily Reflection, or Inspiration!
@MainActor
final class HomeDataStore: ObservableObject {
    static let shared = HomeDataStore()

    @Published var dailyVerse: DailyVerse? = nil
    @Published var localizedVotdText: String? = nil
    @Published var morningInspiration: MorningInspiration? = nil
    @Published var inspirationIndex: Int = 0
    @Published var loadingDaily: Bool = false
    @Published var loadingInspiration: Bool = false

    @Published var dailyReflectionPrompt: String = ""
    @Published var dailyReflectionBody: String = ""
    @Published var dailyReflectionVerse: String = ""
    @Published var loadingDailyReflection: Bool = false

    @Published var todayChaptersRead: Int = UserDefaults.standard.integer(forKey: "veritas_today_chapters_read")
    @Published var loadedLanguage: AppLanguage? = nil
    @Published var hasLoadedOnce: Bool = false

    private static let isoFormatter = ISO8601DateFormatter()
    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private init() {
        let todayKey = Self.dayFormatter.string(from: Date())
        if UserDefaults.standard.string(forKey: "veritas_today_chapters_date") != todayKey {
            todayChaptersRead = 0
            UserDefaults.standard.set(0, forKey: "veritas_today_chapters_read")
            UserDefaults.standard.set(todayKey, forKey: "veritas_today_chapters_date")
        }
    }

    func incrementGoalProgress(by delta: Int = 1) {
        let todayKey = Self.dayFormatter.string(from: Date())
        todayChaptersRead = max(0, todayChaptersRead + delta)
        UserDefaults.standard.set(todayChaptersRead, forKey: "veritas_today_chapters_read")
        UserDefaults.standard.set(todayKey, forKey: "veritas_today_chapters_date")
    }

    /// Rich curated bilingual Inspiration pool so tapping Refresh ALWAYS delivers a genuinely fresh Scripture & encouragement.
    static func curatedInspirations(for lang: AppLanguage) -> [MorningInspiration] {
        if lang == .es {
            return [
                MorningInspiration(title: "Fuerza Renovada", message: "Está vestida de fuerza y dignidad, y se ríe de lo por venir.", verse_ref: "Proverbios 31:25"),
                MorningInspiration(title: "Nuevas Misericordias", message: "Por la misericordia de Jehová no hemos sido consumidos; nuevas son cada mañana; grande es tu fidelidad.", verse_ref: "Lamentaciones 3:22-23"),
                MorningInspiration(title: "Paz Perfecta", message: "Tú guardarás en completa paz a aquel cuyo pensamiento en ti persevera; porque en ti ha confiado.", verse_ref: "Isaías 26:3"),
                MorningInspiration(title: "Alas como Águilas", message: "Los que esperan a Jehová tendrán nuevas fuerzas; levantarán alas como las águilas.", verse_ref: "Isaías 40:31"),
                MorningInspiration(title: "Camino Seguro", message: "Fíate de Jehová de todo tu corazón, y no te apoyes en tu propia prudencia. Reconócelo en todos tus caminos.", verse_ref: "Proverbios 3:5-6"),
                MorningInspiration(title: "Luz en el Sendero", message: "Lámpara es a mis pies tu palabra, y lumbrera a mi camino.", verse_ref: "Salmos 119:105"),
                MorningInspiration(title: "Gozo que Fortalece", message: "No os entristezcáis, porque el gozo de Jehová es vuestra fuerza.", verse_ref: "Nehemías 8:10"),
                MorningInspiration(title: "Descanso Verdadero", message: "Venid a mí todos los que estáis trabajados y cargados, y yo os haré descansar.", verse_ref: "Mateo 11:28")
            ]
        }
        return [
            MorningInspiration(title: "Clothed in Strength", message: "Strength and honour are her clothing; and she shall rejoice in time to come.", verse_ref: "Proverbs 31:25"),
            MorningInspiration(title: "New Every Morning", message: "It is of the LORD's mercies that we are not consumed; they are new every morning: great is thy faithfulness.", verse_ref: "Lamentations 3:22-23"),
            MorningInspiration(title: "Perfect Peace", message: "Thou wilt keep him in perfect peace, whose mind is stayed on thee: because he trusteth in thee.", verse_ref: "Isaiah 26:3"),
            MorningInspiration(title: "Renewed Strength", message: "They that wait upon the LORD shall renew their strength; they shall mount up with wings as eagles.", verse_ref: "Isaiah 40:31"),
            MorningInspiration(title: "Straight Paths", message: "Trust in the LORD with all thine heart; and lean not unto thine own understanding.", verse_ref: "Proverbs 3:5-6"),
            MorningInspiration(title: "Lamp to My Feet", message: "Thy word is a lamp unto my feet, and a light unto my path.", verse_ref: "Psalms 119:105"),
            MorningInspiration(title: "Joy Is Strength", message: "Neither be ye sorry; for the joy of the LORD is your strength.", verse_ref: "Nehemiah 8:10"),
            MorningInspiration(title: "Gentle Rest", message: "Come unto me, all ye that labour and are heavy laden, and I will give you rest.", verse_ref: "Matthew 11:28")
        ]
    }

    func loadInitialIfNeeded(language: AppLanguage, isAuthenticated: Bool, force: Bool = false) async {
        if !force && hasLoadedOnce && loadedLanguage == language && dailyVerse != nil {
            return
        }
        let showSpinner = (dailyVerse == nil)
        if showSpinner { loadingDaily = true }
        defer { loadingDaily = false }

        async let votdTask: DailyVerseResponse? = try? Base44Client.shared.invokeFunction("getVerseOfTheDay")
        async let inspTask: MorningInspirationResponse? = try? Base44Client.shared.invokeFunction(
            "getMorningInspiration",
            payload: ["translation": language.defaultTranslation, "language": language.rawValue]
        )
        async let progressTask: [ReadingProgressItem]? = isAuthenticated
            ? (try? Base44Client.shared.listEntities("ReadingProgress", sort: "-created_date", limit: 30))
            : nil

        let (votdRes, inspRes, sessions) = await (votdTask, inspTask, progressTask)

        if let dv = votdRes?.dailyVerse {
            self.dailyVerse = dv
            await localizeVerseOfTheDay(dv, language: language)
        }
        if let insp = inspRes?.resolved, let msg = insp.message, !msg.isEmpty {
            self.morningInspiration = insp
        } else if self.morningInspiration == nil || loadedLanguage != language {
            let pool = Self.curatedInspirations(for: language)
            self.morningInspiration = pool[inspirationIndex % pool.count]
        }
        if let sessions {
            let todayPrefix = Self.isoFormatter.string(from: Date()).prefix(10)
            let todaySet = Set(sessions.filter { ($0.created_date ?? $0.completed_at ?? "").hasPrefix(todayPrefix) }.map { "\($0.book):\($0.chapter)" })
            if todaySet.count > todayChaptersRead {
                todayChaptersRead = todaySet.count
            }
        }
        loadedLanguage = language
        hasLoadedOnce = true

        if isAuthenticated && (dailyReflectionPrompt.isEmpty || force) {
            await loadDailyReflection(language: language, isAuthenticated: isAuthenticated)
        }
    }

    func refreshLocalized(language: AppLanguage, isAuthenticated: Bool) async {
        loadedLanguage = language
        if let dv = dailyVerse {
            await localizeVerseOfTheDay(dv, language: language)
        }
        let pool = Self.curatedInspirations(for: language)
        self.morningInspiration = pool[inspirationIndex % pool.count]
        if isAuthenticated {
            await loadDailyReflection(language: language, isAuthenticated: isAuthenticated)
        }
    }

    /// Always returns a visibly fresh Inspiration immediately when the user taps Refresh!
    func refreshMorningInspiration(language: AppLanguage) async {
        loadingInspiration = true
        defer { loadingInspiration = false }
        let prevMessage = morningInspiration?.message ?? ""
        let pool = Self.curatedInspirations(for: language)

        if let res: MorningInspirationResponse = try? await Base44Client.shared.invokeFunction(
            "getMorningInspiration",
            payload: [
                "translation": language.defaultTranslation,
                "language": language.rawValue,
                "refresh": true,
                "nonce": Int.random(in: 1...999_999)
            ]
        ), let candidate = res.resolved.message, !candidate.isEmpty, candidate != prevMessage {
            self.morningInspiration = res.resolved
            return
        }

        // Rotate cleanly to the next curated Scripture inspiration so tapping Refresh NEVER feels dead!
        inspirationIndex = (inspirationIndex + 1) % pool.count
        var next = pool[inspirationIndex]
        if next.message == prevMessage && pool.count > 1 {
            inspirationIndex = (inspirationIndex + 1) % pool.count
            next = pool[inspirationIndex]
        }
        self.morningInspiration = next
    }

    func loadDailyReflection(language: AppLanguage, isAuthenticated: Bool) async {
        loadingDailyReflection = true
        defer { loadingDailyReflection = false }

        let prevPrompt = dailyReflectionPrompt
        let curatedES: [(String, String, String)] = [
            ("¿Dónde te invita hoy el Padre a cambiar el afán por descanso confiado?", "Cada paso de fidelidad silenciosa importa. Haz una pausa antes de tu próxima tarea y descansa en Su paz.", "Salmos 23:1"),
            ("¿Qué promesa de Dios necesitas volver a creer hoy con todo tu corazón?", "Las misericordias del Padre son nuevas cada mañana. Su fidelidad no depende de tus fuerzas sino de Su amor.", "Lamentaciones 3:22-23"),
            ("¿A quién puedes bendecir hoy con una palabra de gracia y aliento?", "Cuando reflejamos la bondad del Padre hacia otros, nuestro propio corazón se llena de gozo y claridad.", "Proverbios 16:24"),
            ("¿Qué carga silenciosa puedes entregar hoy en las manos de Jesús?", "Nunca fuiste diseñado para cargar solo el peso del mañana. El descanso verdadero comienza al soltar el control.", "Mateo 11:28")
        ]
        let curatedEN: [(String, String, String)] = [
            ("Where is the Father inviting you to trade worry for trust today?", "Every step of quiet faithfulness matters. Pause before your next task and rest in His presence.", "Psalm 23:1"),
            ("Which promise of God do you need to anchor your heart in today?", "The Father's mercies are fresh this morning. His faithfulness rests on His covenant love, never your perfection.", "Lamentations 3:22-23"),
            ("Who can you encourage today with a gentle word of grace?", "As we pour out the Father's kindness toward others, our own souls are refreshed with clarity and joy.", "Proverbs 16:24"),
            ("What quiet weight can you lay down at Jesus' feet right now?", "You were never designed to carry tomorrow's burden today. True rest begins when we release control.", "Matthew 11:28")
        ]

        if isAuthenticated {
            let highlights: [UserHighlight] = (try? await Base44Client.shared.listEntities("UserHighlight", sort: "-created_date", limit: 10)) ?? []
            let refs = highlights.map(\.verse_ref).joined(separator: ", ")
            let prompt = """
            Respond completely in \(language.label). Based on these highlighted verses (\(refs.isEmpty ? "John 3:16, Psalm 23:1" : refs)), write a fresh 3-line personal daily reflection:
            Line 1: A one-sentence reflective question.
            Line 2: A warm 2-sentence reflection.
            Line 3: One Bible reference in \(language.label).
            Do not include labels like "Line 1:".
            """
            if let res = try? await Base44Client.shared.invokeLLM(prompt: prompt) {
                let lines = res.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
                if lines.count >= 3, lines[0] != prevPrompt {
                    dailyReflectionPrompt = lines[0]
                    dailyReflectionBody = lines[1]
                    dailyReflectionVerse = lines[2]
                    return
                }
            }
        }

        // Guaranteed fresh rotation fallback if offline or LLM unavailable
        let pool = (language == .es) ? curatedES : curatedEN
        let next = pool.first(where: { $0.0 != prevPrompt }) ?? pool[Int.random(in: 0..<pool.count)]
        dailyReflectionPrompt = next.0
        dailyReflectionBody = next.1
        dailyReflectionVerse = next.2
    }

    private func localizeVerseOfTheDay(_ dv: DailyVerse, language: AppLanguage) async {
        guard let bookName = dv.book, let chapter = dv.chapter, let verseNum = dv.verse else {
            localizedVotdText = dv.text
            return
        }
        let targetTranslation = language.defaultTranslation
        if targetTranslation == (dv.translation ?? "KJV") {
            localizedVotdText = dv.text
            return
        }

        let dateKey = (dv.date?.isEmpty == false) ? dv.date! : Self.dayFormatter.string(from: Date())
        let cacheKey = "veritas_votd_\(dateKey)_\(language.rawValue)"
        if let cached = UserDefaults.standard.string(forKey: cacheKey), !cached.isEmpty {
            localizedVotdText = cached
            return
        }

        let book = BibleCatalog.book(named: bookName)
        if let localCh = OfflineBibleManager.shared.loadLocalChapter(translation: targetTranslation, bookNum: book.num, chapter: chapter),
           let matched = localCh.first(where: { $0.verse == verseNum }) {
            localizedVotdText = matched.text
            UserDefaults.standard.set(matched.text, forKey: cacheKey)
            return
        }

        if let chapterVerses = try? await Base44Client.shared.fetchBollsChapter(bookNum: book.num, chapter: chapter, translation: targetTranslation),
           let matched = chapterVerses.first(where: { $0.verse == verseNum }) {
            localizedVotdText = matched.text
            UserDefaults.standard.set(matched.text, forKey: cacheKey)
            OfflineBibleManager.shared.saveLocalChapter(translation: targetTranslation, bookNum: book.num, chapter: chapter, verses: chapterVerses)
        } else {
            localizedVotdText = dv.text
        }
    }
}

struct HomeView: View {
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var theme = ThemeManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var profileSync = UserProfileSyncManager.shared
    @ObservedObject var homeStore = HomeDataStore.shared
    @Environment(\.horizontalSizeClass) private var hSizeClass

    @State private var showVotdReflection: Bool = false
    @State private var votdSaved: Bool = false

    // Morning Reminder & Reflection dismissal
    @State private var showMorningReminder: Bool = true
    @State private var dismissedDailyReflection: Bool = false

    // Daily Reading Goal Bar (non-gamified peaceful progress tracker)
    @AppStorage("veritas_goal_type") private var goalType: String = "chapters"
    @AppStorage("veritas_goal_target") private var goalTarget: Int = 3
    @AppStorage("veritas_quiet_mode") private var quietMode: Bool = false
    @State private var showGoalSettings: Bool = false

    private let startBooks = ["John", "Psalms", "Proverbs", "Romans", "Genesis", "Matthew", "Isaiah"]

    private var forYouItems: [(key: String, label: String, icon: String, photo: String)] {
        [
            ("men", loc.s("men"), "shield", "mountains"),
            ("women", loc.s("women"), "heart", "lily"),
            ("youth", loc.s("youth"), "bolt", "sunrise"),
            ("kids", loc.s("kids"), "star", "wheat"),
            ("marriage", loc.s("marriage"), "heart.circle", "marriage_warm"),
            ("new_believer", loc.s("newBeliever"), "leaf", "forest")
        ]
    }

    private var quickAccessItems: [(id: String, title: String, icon: String, photo: String, route: HomePushRoute?)] {
        [
            ("studyCenter", loc.s("studyCenter"), "graduationcap", "scripture", .studyCenter),
            ("readingPlans", loc.s("readingPlans"), "map", "sea_boat", .plans),
            ("discover", loc.s("discover"), "safari", "stillwaters", nil),
            ("verseArt", loc.s("verseArt"), "paintpalette", "sunrise", .verseArt)
        ]
    }

    /// Spotlight plan for the warm "Continue Your Plan" card right on Home.
    private var spotlightPlan: PresetPlan {
        let uid = profileSync.activeUserKey
        if let savedTitle = UserDefaults.standard.string(forKey: "veritas_active_plan_title_\(uid)"),
           let matched = BibleCatalog.presetPlans.first(where: { $0.title == savedTitle }) {
            return matched
        }
        let code = loc.language == .es ? "es" : "en"
        return BibleCatalog.presetPlans.first(where: { $0.lang == code }) ?? BibleCatalog.presetPlans[0]
    }

    private let gold = Color(hex: "#E0BD7D")

    var body: some View {
        ZStack(alignment: .top) {
            // Subtle warm ambient dawn glow behind the top header — welcoming & luminous!
            RadialGradient(
                colors: [
                    VeritasPalette.gold.opacity(0.11),
                    VeritasPalette.ember.opacity(0.04),
                    Color.clear
                ],
                center: .topLeading,
                startRadius: 10,
                endRadius: 340
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VeritasPullToRefreshScrollView(showsIndicators: false) {
                await homeStore.loadInitialIfNeeded(language: loc.language, isAuthenticated: auth.isAuthenticated, force: true)
            } content: {
                VStack(alignment: .leading, spacing: 20) {
                    // 1. Luxury Compact Brand Bar (VERITAS by AWAKEN + Search + Profile Menu)
                    customBrandHeader

                    // 2. Contemporary Segmented Underline Bar (Today | Community)
                    todayCommunitySwitcher

                    if router.homeSegment == .today {
                        greetingHeader
                        heroDailyVerseCard
                        featuredPlanSpotlightCard
                        bibleCharactersHomeHighlightCard
                        homeTilesRow
                        continueReadingCard
                        if showMorningReminder && !quietMode {
                            morningReminderCard
                        }
                        if !dismissedDailyReflection {
                            dailyReflectionCard
                        }
                        forYouSection
                        quickAccessSection
                        belovedVersesSection
                        startReadingSection
                        morningInspirationCard
                        dailyGoalBarCard
                        sowASeedHomeCard
                    } else {
                        CommunityView(embedded: true)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 134)
                .frame(maxWidth: hSizeClass == .regular ? 820 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .veritasHideScrollEdgeEffects()
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await homeStore.loadInitialIfNeeded(language: loc.language, isAuthenticated: auth.isAuthenticated, force: false)
        }
        .onChange(of: loc.language) { _, newLang in
            Task { await homeStore.refreshLocalized(language: newLang, isAuthenticated: auth.isAuthenticated) }
        }
    }

    // MARK: - Compact Brand Header (VERITAS by AWAKEN + Search + Avatar Menu)

    private var customBrandHeader: some View {
        HStack(spacing: 8) {
            Image("BrandIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 28, height: 28)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

            Text("VERITAS")
                .font(.system(size: 16.5, weight: .semibold, design: .serif))
                .tracking(2.0)
                .foregroundStyle(VeritasPalette.foreground)

            Text("by")
                .font(.system(size: 13.5, design: .serif).italic())
                .foregroundStyle(VeritasPalette.muted)

            Image("AwakenLogo")
                .resizable()
                .scaledToFit()
                .frame(height: 22)
                .opacity(0.92)

            Spacer()

            Button {
                router.pushFromHome(.search)
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(VeritasPalette.foreground)
                    .frame(width: 36, height: 36)
                    .background(VeritasPalette.surface)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(VeritasPalette.hairline, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home_search_btn")

            headerProfileMenu
        }
    }

    // MARK: - Today | Community Underline Switcher (Matches Reference Screenshots 1 & 3)

    private var todayCommunitySwitcher: some View {
        HStack(spacing: 24) {
            segmentTabButton(.today, title: loc.s("today"), id: "home_seg_today")
            segmentTabButton(.community, title: loc.s("community"), id: "home_seg_community")
            Spacer()
        }
        .padding(.top, 2)
    }

    private func segmentTabButton(_ seg: HomeSegment, title: String, id: String) -> some View {
        let active = router.homeSegment == seg
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.easeInOut(duration: 0.2)) {
                router.homeSegment = seg
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: active ? 22 : 18, weight: active ? .bold : .medium))
                    .foregroundStyle(active ? VeritasPalette.foreground : VeritasPalette.muted)
                Capsule()
                    .fill(active ? VeritasPalette.ember : Color.clear)
                    .frame(height: 3)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: - Top-Right Profile / Theme / Language Menu

    private var headerProfileMenu: some View {
        Menu {
            if auth.isAuthenticated {
                Button {
                    router.pushFromHome(.profile)
                } label: {
                    Label(auth.user?.displayName ?? loc.s("profileSettings"), systemImage: "person.circle")
                }
            } else {
                Button {
                    auth.showAuthSheet = true
                } label: {
                    Label(loc.s("signIn"), systemImage: "person.badge.key")
                }
            }

            Divider()

            Menu {
                ForEach(VeritasThemeMode.allCases) { m in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { theme.mode = m }
                    } label: {
                        HStack {
                            Label(m.label, systemImage: m.icon)
                            if theme.mode == m { Image(systemName: "checkmark") }
                        }
                    }
                }
            } label: {
                Label("\(loc.s("theme")): \(theme.mode.label)", systemImage: theme.mode.icon)
            }

            Menu {
                ForEach(AppLanguage.allCases) { lang in
                    Button {
                        loc.language = lang
                    } label: {
                        HStack {
                            Text(lang.label)
                            if loc.language == lang { Image(systemName: "checkmark") }
                        }
                    }
                }
            } label: {
                Label("\(loc.s("language")): \(loc.language.label)", systemImage: "globe")
            }
        } label: {
            Group {
                if let avatar = profileSync.profileAvatarImage {
                    Image(uiImage: avatar)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    ZStack {
                        VeritasPalette.surface
                        Text(profileSync.resolvedInitial())
                            .font(.system(size: 14, weight: .bold, design: .serif))
                            .foregroundStyle(VeritasPalette.gold)
                    }
                }
            }
            .frame(width: 36, height: 36)
            .clipShape(Circle())
            .overlay(VeritasGoldPulseOverlay(isCapsule: true, intensity: 0.9))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 1. Warm Editorial Greeting (Zero Gamification!)

    private var greetingHeader: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("\(loc.greeting) \(profileSync.resolvedFirstName(fallback: loc.s("beloved")))")
                .font(.system(size: 27, weight: .bold, design: .serif))
                .foregroundStyle(VeritasPalette.foreground)
                .fixedSize(horizontal: false, vertical: true)
            Text(loc.subtitleGreeting)
                .font(.subheadline)
                .foregroundStyle(VeritasPalette.muted)
        }
    }

    // MARK: - 2. Full-Bleed Atmospheric Verse of the Day Card (Matches Screenshot 3!)

    private var heroDailyVerseCard: some View {
        let base = homeStore.dailyVerse ?? DailyVerse(
            verse_ref: "Lamentations 3:24",
            book: "Lamentations",
            chapter: 3,
            verse: 24,
            translation: "KJV",
            text: "The LORD is my portion, saith my soul; therefore will I hope in him.",
            reflection: "When life feels uncertain, remember that the Lord is your lasting portion and your hope.",
            theme: "Hope"
        )
        let displayText = Base44Client.cleanBollsText(homeStore.localizedVotdText ?? base.text)
        let displayRef = loc.localizedBookRef(base.verse_ref)
        let photoId = VeritasPhotoCatalog.photoId(for: "\(base.text) \(base.reflection ?? "")")

        return VeritasPhotoCard(
            photo: photoId,
            watermarkIcon: nil,
            cornerRadius: 24,
            warmColor: true,
            veilTopOpacity: 0.36,
            veilBottomOpacity: 0.72
        ) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(loc.s("votd"))
                            .font(.caption.weight(.semibold))
                            .tracking(1.1)
                            .foregroundStyle(Color.white.opacity(0.78))
                        Text("\(displayRef) \(router.readerTranslation)")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Color.white)
                    }
                    Spacer()
                    if let themeTag = base.theme, !themeTag.isEmpty {
                        Text(themeTag)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.ultraThinMaterial)
                            .foregroundStyle(Color.white)
                            .clipShape(Capsule())
                    }
                }

                if homeStore.loadingDaily && homeStore.dailyVerse == nil {
                    ProgressView().tint(gold).frame(maxWidth: .infinity).padding(.vertical, 28)
                } else {
                    Button {
                        router.openVerseRef(base.verse_ref)
                    } label: {
                        Text(displayText)
                            .font(.system(size: 23.5, weight: .medium, design: .serif))
                            .lineSpacing(6)
                            .multilineTextAlignment(.leading)
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)

                    if showVotdReflection, let reflection = base.reflection, !reflection.isEmpty {
                        Text(reflection)
                            .font(.subheadline)
                            .foregroundStyle(Color.white.opacity(0.92))
                            .lineSpacing(4)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(13)
                            .background(Color.black.opacity(0.32))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    // Clean 4-Action Bar (Save, Reflect, Share, Verse Art)
                    HStack(spacing: 0) {
                        votdActionItem(
                            icon: votdSaved ? "bookmark.fill" : "bookmark",
                            label: loc.s("saveAction"),
                            highlight: votdSaved
                        ) {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            votdSaved.toggle()
                        }

                        votdActionItem(
                            icon: showVotdReflection ? "text.bubble.fill" : "text.bubble",
                            label: showVotdReflection ? loc.s("hide") : loc.s("reflect"),
                            highlight: showVotdReflection
                        ) {
                            withAnimation(.easeInOut(duration: 0.2)) { showVotdReflection.toggle() }
                        }

                        votdActionItem(
                            icon: "square.and.arrow.up",
                            label: loc.s("shareAction"),
                            highlight: false
                        ) {
                            presentSystemShareSheet(items: ["“\(displayText)” — \(displayRef) (\(router.readerTranslation)) | Lux Veritas"])
                        }

                        votdActionItem(
                            icon: "paintpalette",
                            label: loc.s("artAction"),
                            highlight: false
                        ) {
                            router.pushFromHome(.verseArt)
                        }
                    }
                    .padding(.top, 4)
                }
            }
            .padding(20)
        }
    }

    private func votdActionItem(icon: String, label: String, highlight: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(highlight ? gold : Color.white.opacity(0.92))
                Text(label)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Color.white.opacity(0.84))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 3. Featured Plan Spotlight Card (1:1 Subject Cover + Instant Resume)

    private var featuredPlanSpotlightCard: some View {
        let plan = spotlightPlan
        return Button {
            router.openPlans(planTitle: plan.title)
        } label: {
            HStack(spacing: 14) {
                PlanCoverArtwork(plan: plan, size: 72, cornerRadius: 14)

                VStack(alignment: .leading, spacing: 5) {
                    Text(loc.s("readingPlans").uppercased())
                        .font(.caption2.weight(.bold))
                        .tracking(1.1)
                        .foregroundStyle(VeritasPalette.gold)
                    Text(plan.title)
                        .font(.system(size: 17, weight: .semibold, design: .serif))
                        .foregroundStyle(VeritasPalette.foreground)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text("\(plan.durationDays) \(loc.s("days")) · \(loc.s("continuePlan")) ›")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(VeritasPalette.muted)
                }

                Spacer(minLength: 4)
            }
            .padding(14)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(VeritasGoldPulseOverlay(cornerRadius: 20, intensity: 0.55))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home_plan_spotlight")
    }

    // MARK: - 4. Home Tiles (3 Warm Color PhotoCards)

    private var homeTilesRow: some View {
        HStack(spacing: 10) {
            homePhotoTile(title: loc.s("todaysReading"), subtitle: loc.s("todaysReadingSub"), photo: "scripture", watermark: "book.open") {
                router.selectedTab = .read
            }
            homePhotoTile(title: loc.s("plans"), subtitle: loc.s("plansSub"), photo: "sea_boat", watermark: "map") {
                router.openPlans()
            }
            homePhotoTile(title: loc.s("prayer"), subtitle: loc.s("prayerSub"), photo: "pray_chapel", watermark: "heart") {
                router.pushFromHome(.prayerJournal)
            }
        }
    }

    private func homePhotoTile(title: String, subtitle: String, photo: String, watermark: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VeritasPhotoCard(
                photo: photo,
                watermarkIcon: watermark,
                watermarkSize: 52,
                cornerRadius: 18,
                warmColor: true,
                veilTopOpacity: 0.34,
                veilBottomOpacity: 0.78
            ) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.system(size: 15.5, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.white)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(Color.white.opacity(0.84))
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(gold)
                }
                .padding(13)
                .frame(maxWidth: .infinity, minHeight: 140, alignment: .topLeading)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - 5. Recent Reading Card

    private var continueReadingCard: some View {
        VeritasPhotoCard(photo: "chapel", watermarkIcon: "book.pages", watermarkSize: 78, cornerRadius: 20, warmColor: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(loc.s("recentReading"))
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.white)
                    Spacer()
                    Button {
                        router.openNotes()
                    } label: {
                        HStack(spacing: 4) {
                            Text(loc.s("notes"))
                            Image(systemName: "chevron.right").font(.caption2)
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(gold)
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    router.selectedTab = .read
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(BibleCatalog.book(named: router.readerBook).localizedName(loc.language)) \(router.readerChapter)")
                                .font(.system(size: 19, weight: .semibold, design: .serif))
                                .foregroundStyle(Color.white)
                            Text(router.readerTranslation)
                                .font(.caption)
                                .foregroundStyle(Color.white.opacity(0.78))
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.white.opacity(0.85))
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
    }

    // MARK: - 6. Morning Reminder

    private var morningReminderCard: some View {
        VeritasPhotoCard(photo: "sunrise", watermarkIcon: "bell", watermarkSize: 66, cornerRadius: 20, warmColor: true) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.black.opacity(0.32))
                        .frame(width: 38, height: 38)
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(gold.opacity(0.7), lineWidth: 1))
                    Image(systemName: "bell.fill")
                        .font(.subheadline)
                        .foregroundStyle(gold)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(loc.s("morningDevotion"))
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.white)
                    Text(loc.s("morningDevotionSub"))
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.88))
                        .lineSpacing(3)
                    Button {
                        showMorningReminder = false
                        router.openPlans()
                    } label: {
                        Label(loc.s("openMyPlan"), systemImage: "book.open")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.white)
                            .foregroundStyle(Color(hex: "#141210"))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }

                Spacer(minLength: 4)

                Button {
                    withAnimation { showMorningReminder = false }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.white.opacity(0.76))
                        .padding(6)
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
    }

    // MARK: - 7. Daily Reflection Card

    private var dailyReflectionCard: some View {
        VeritasPhotoCard(photo: "stillwaters", watermarkIcon: "sparkles", watermarkSize: 68, cornerRadius: 20, warmColor: true) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.caption)
                        .foregroundStyle(gold)
                        .frame(width: 28, height: 28)
                        .background(Color.black.opacity(0.32))
                        .clipShape(Circle())
                    Text(loc.s("dailyReflection"))
                        .font(.system(size: 14, weight: .semibold, design: .serif))
                        .foregroundStyle(gold)
                    Spacer()
                    Button {
                        Task { await homeStore.loadDailyReflection(language: loc.language, isAuthenticated: auth.isAuthenticated) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.8))
                            .padding(6)
                    }
                    .buttonStyle(.plain)
                    .disabled(homeStore.loadingDailyReflection)

                    Button {
                        withAnimation { dismissedDailyReflection = true }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.8))
                            .padding(6)
                    }
                    .buttonStyle(.plain)
                }

                if homeStore.loadingDailyReflection {
                    HStack(spacing: 8) {
                        ProgressView().tint(gold)
                        Text("...")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.78))
                    }
                } else {
                    Text(homeStore.dailyReflectionPrompt.isEmpty ? loc.s("dailyReflectionPrompt") : homeStore.dailyReflectionPrompt)
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.white)

                    Text(homeStore.dailyReflectionBody.isEmpty ? loc.s("dailyReflectionBody") : homeStore.dailyReflectionBody)
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.88))
                        .lineSpacing(3)

                    let ref = homeStore.dailyReflectionVerse.isEmpty ? loc.localizedBookRef("Psalm 23:1") : homeStore.dailyReflectionVerse
                    Button {
                        router.openVerseRef(ref)
                    } label: {
                        Text(ref)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial)
                            .foregroundStyle(Color.white)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
    }

    // MARK: - 8. FOR YOU — 6 Warm Color Audience PhotoCards (3x2 grid)

    private var forYouSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(loc.s("forYou"))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(forYouItems, id: \.key) { cat in
                    Button {
                        router.openDiscover(category: cat.key)
                    } label: {
                        VeritasPhotoCard(photo: cat.photo, watermarkIcon: nil, cornerRadius: 16, warmColor: true, veilTopOpacity: 0.30, veilBottomOpacity: 0.72) {
                            VStack(spacing: 8) {
                                Image(systemName: cat.icon)
                                    .font(.title2.weight(.light))
                                    .foregroundStyle(gold)
                                Text(cat.label)
                                    .font(.system(size: 12.5, weight: .semibold, design: .serif))
                                    .foregroundStyle(Color.white)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity, minHeight: 96)
                            .padding(.horizontal, 6)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 9. QUICK ACCESS — 4 Warm Color PhotoCards (2x2 grid)

    private var quickAccessSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(loc.s("quickAccess"))
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(quickAccessItems, id: \.id) { item in
                    Button {
                        if let route = item.route {
                            router.pushFromHome(route)
                        } else {
                            router.selectedTab = .discover
                        }
                    } label: {
                        VeritasPhotoCard(photo: item.photo, watermarkIcon: item.icon, watermarkSize: 50, cornerRadius: 16, warmColor: true) {
                            VStack {
                                Spacer()
                                HStack {
                                    Text(item.title)
                                        .font(.system(size: 16.5, weight: .semibold, design: .serif))
                                        .foregroundStyle(Color.white)
                                    Spacer()
                                }
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, minHeight: 94)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 10. BELOVED VERSES (Compact, Touch-Friendly Horizontal Card Deck)

    private var belovedVersesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionHeader(loc.s("belovedVerses"))
                Spacer()
                Button {
                    router.pushFromHome(.search)
                } label: {
                    Text("\(loc.s("search")) ›")
                        .font(.caption.weight(.semibold))
                        .underline(false)
                        .foregroundStyle(VeritasPalette.gold)
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 11) {
                    ForEach(loc.featuredVerses) { verse in
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            router.openPassage(book: verse.book, chapter: verse.chapter, verse: verse.verse)
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(verse.theme.uppercased())
                                        .font(.system(size: 10, weight: .bold))
                                        .tracking(1.0)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(VeritasPalette.gold.opacity(0.16))
                                        .foregroundStyle(VeritasPalette.gold)
                                        .clipShape(Capsule())
                                    Spacer()
                                    Image(systemName: "arrow.up.right")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(VeritasPalette.muted)
                                }

                                Text("“\(verse.text)”")
                                    .font(.system(size: 14.5, design: .serif).italic())
                                    .foregroundStyle(VeritasPalette.foreground)
                                    .lineLimit(3)
                                    .multilineTextAlignment(.leading)
                                    .underline(false)

                                Spacer(minLength: 0)

                                Text(verse.ref)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(VeritasPalette.gold)
                                    .underline(false)
                            }
                            .padding(14)
                            .frame(width: 244, height: 138, alignment: .topLeading)
                            .veritasFullBleedButton(cornerRadius: 18, fill: VeritasPalette.card, intensity: 0.55)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - 11. START READING BOOKS

    private var startReadingSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionHeader(loc.s("startReading"))
                Spacer()
                Button {
                    router.selectedTab = .read
                } label: {
                    Text("\(loc.s("allBooks")) ›")
                        .font(.caption.weight(.semibold))
                        .underline(false)
                        .foregroundStyle(VeritasPalette.gold)
                }
                .buttonStyle(.plain)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(startBooks, id: \.self) { name in
                        let book = BibleCatalog.book(named: name)
                        Button {
                            router.openPassage(book: book.name, chapter: 1)
                        } label: {
                            Text(book.localizedName(loc.language))
                                .font(.system(size: 15, weight: .medium, design: .serif))
                                .foregroundStyle(VeritasPalette.foreground)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 11)
                                .veritasFullBleedButton(cornerRadius: 14, isCapsule: true, fill: VeritasPalette.card, intensity: 0.65)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 12. Daily Inspiration PhotoCard

    private var morningInspirationCard: some View {
        let insp = homeStore.morningInspiration ?? HomeDataStore.curatedInspirations(for: loc.language).first!
        return VeritasPhotoCard(photo: "goldenhour", watermarkIcon: "mountain.2", watermarkSize: 72, cornerRadius: 20, warmColor: true) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(loc.s("morningInspiration"), systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                        .tracking(1.2)
                        .foregroundStyle(gold)
                    Spacer()
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        Task { await homeStore.refreshMorningInspiration(language: loc.language) }
                    } label: {
                        Group {
                            if homeStore.loadingInspiration {
                                ProgressView().scaleEffect(0.75).tint(Color.white)
                            } else {
                                Image(systemName: "arrow.clockwise")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Color.white)
                            }
                        }
                        .frame(width: 34, height: 34)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .disabled(homeStore.loadingInspiration)
                    .accessibilityIdentifier("home_refresh_inspiration_btn")
                }
                if let msg = insp.message {
                    Text("“\(msg)”")
                        .font(.system(size: 16, design: .serif).italic())
                        .foregroundStyle(Color.white.opacity(0.94))
                        .lineSpacing(3)
                        .id(msg)
                        .transition(.opacity)
                }
                if let ref = insp.verse_ref {
                    HStack {
                        Text("— \(loc.localizedBookRef(ref))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(gold)
                        Spacer()
                        Button {
                            router.openVerseRef(ref)
                        } label: {
                            HStack(spacing: 4) {
                                Text(loc.s("readChapter"))
                                    .underline(false)
                                Image(systemName: "chevron.right").font(.caption2)
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.white)
                            .foregroundStyle(Color(hex: "#141210"))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - 13. Daily Reading Goal Bar (Fully Tappable, Peaceful & Interactive)

    private var dailyGoalBarCard: some View {
        let progress = goalType == "chapters" ? homeStore.todayChaptersRead : homeStore.todayChaptersRead * 26
        let pct = min(1.0, goalTarget > 0 ? Double(progress) / Double(goalTarget) : 0)
        let done = pct >= 1.0
        let unit = goalType == "chapters" ? loc.s("chapters") : loc.s("verses")
        let es = (loc.language == .es)

        return VStack(alignment: .leading, spacing: 12) {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                    showGoalSettings.toggle()
                }
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label(loc.s("dailyGoal"), systemImage: "target")
                            .font(.caption2.weight(.semibold))
                            .tracking(1.3)
                            .foregroundStyle(done ? VeritasPalette.sage : VeritasPalette.gold)
                        Spacer()
                        Text("\(progress) / \(goalTarget) \(unit)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(VeritasPalette.foreground)
                        Image(systemName: showGoalSettings ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(VeritasPalette.gold)
                            .padding(4)
                    }

                    ProgressView(value: pct)
                        .tint(done ? VeritasPalette.sage : VeritasPalette.ember)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home_daily_goal_btn")

            if showGoalSettings {
                VStack(spacing: 12) {
                    Picker("Unit", selection: $goalType) {
                        Text(loc.s("chapters").capitalized).tag("chapters")
                        Text(loc.s("verses").capitalized).tag("verses")
                    }
                    .pickerStyle(.segmented)

                    Stepper("\(es ? "Meta diaria" : "Daily target"): \(goalTarget) \(unit)", value: $goalTarget, in: 1...100)
                        .font(.subheadline)

                    HStack(spacing: 10) {
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            homeStore.incrementGoalProgress(by: 1)
                        } label: {
                            Label(es ? "Registrar +1" : "Log +1 Read", systemImage: "checkmark.circle.fill")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .veritasCleanPill(prominent: false, horizontalPadding: 12, verticalPadding: 9)
                        }
                        .buttonStyle(.plain)

                        Button {
                            router.selectedTab = .read
                        } label: {
                            Label(es ? "Abrir Biblia" : "Open Bible", systemImage: "book.open.fill")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .veritasCleanPill(prominent: true, horizontalPadding: 12, verticalPadding: 9)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(16)
        .veritasFullBleedButton(cornerRadius: 18, fill: VeritasPalette.card, intensity: 0.55)
    }

    // MARK: - Bible Characters Study Highlight Card (with GPU Metal CTA)

    private var bibleCharactersHomeHighlightCard: some View {
        let es = loc.language == .es
        let quickIds = ["david", "moses", "abraham", "jesus", "paul", "elijah", "judas"]
        let quickChars = quickIds.compactMap { BibleCharactersCatalog.character(byId: $0) }

        return VeritasPhotoCard(
            photo: "stillwaters",
            watermarkIcon: "crown.fill",
            watermarkSize: 82,
            cornerRadius: 22,
            warmColor: true,
            veilTopOpacity: 0.34,
            veilBottomOpacity: 0.88
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "person.text.rectangle.fill")
                            .font(.caption.weight(.bold))
                        Text(es ? "NUEVO MÉTODO DE ESTUDIO" : "NEW STUDY METHOD")
                            .font(.caption2.weight(.bold))
                            .tracking(1.4)
                    }
                    .foregroundStyle(gold)

                    Spacer()

                    Text(es ? "66 Autores · Mapas" : "66 Authors · Maps")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color.white.opacity(0.9))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.42))
                        .clipShape(Capsule())
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(loc.s("bibleCharacters"))
                        .font(.system(size: 24, weight: .bold, design: .serif))
                        .foregroundStyle(Color.white)
                    Text(loc.s("bibleCharactersSub"))
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.88))
                        .lineSpacing(3)
                }

                // Quick Character Portraits Strip (1-tap jump to King David, Moses, Abraham, Jesus, Paul, Elijah, Judas!)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(quickChars) { c in
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                router.openCharacter(c.id)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: c.icon)
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(gold)
                                    Text(c.name(loc.language))
                                        .font(.caption.weight(.semibold))
                                        .underline(false)
                                        .foregroundStyle(Color.white)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(Color.black.opacity(0.44))
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(gold.opacity(0.45), lineWidth: 0.9))
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("home_quick_char_\(c.id)")
                        }
                    }
                }

                VeritasMetalCTAButton(
                    title: loc.s("exploreCharacters"),
                    subtitle: es ? "David · Moisés · Profetas · Evangelios · Advertencias" : "David · Moses · Prophets · Gospels · Warnings",
                    icon: "crown.fill",
                    prominent: true,
                    cornerRadius: 15,
                    accessibilityId: "home_bible_characters_cta"
                ) {
                    router.pushFromHome(.bibleCharacters)
                }
            }
            .padding(18)
        }
    }

    // MARK: - 14. Sow a Seed into the Kingdom Card (Nonprofit Church Ministry Giving)

    private var sowASeedHomeCard: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            router.pushFromHome(.give)
        } label: {
            VeritasPhotoCard(
                photo: "wheat",
                watermarkIcon: "heart.fill",
                watermarkSize: 66,
                cornerRadius: 22,
                warmColor: true,
                veilTopOpacity: 0.36,
                veilBottomOpacity: 0.80
            ) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 7) {
                        Image(systemName: "leaf.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(gold)
                        Text(loc.s("sowSeed").uppercased())
                            .font(.caption2.weight(.bold))
                            .tracking(1.4)
                            .foregroundStyle(gold)
                        Spacer()
                        Image(systemName: "heart.fill")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.85))
                    }

                    Text(loc.s("sowSeedTitle"))
                        .font(.system(size: 21, weight: .bold, design: .serif))
                        .foregroundStyle(Color.white)
                        .multilineTextAlignment(.leading)

                    Text(loc.s("sowSeedSub"))
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.88))
                        .lineSpacing(3)
                        .multilineTextAlignment(.leading)

                    HStack {
                        Label(loc.s("giveNow"), systemImage: "heart.fill")
                            .font(.caption.weight(.bold))
                            .underline(false)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(Color.white)
                            .foregroundStyle(Color(hex: "#141210"))
                            .clipShape(Capsule())
                        Spacer()
                    }
                    .padding(.top, 4)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home_sow_seed_btn")
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .tracking(1.4)
            .foregroundStyle(VeritasPalette.muted)
    }
}
