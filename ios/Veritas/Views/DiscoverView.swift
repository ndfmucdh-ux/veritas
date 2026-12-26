import SwiftUI

struct DiscoverView: View {
    var initialCategory: String? = nil

    @ObservedObject var router = AppRouter.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var auth = AuthManager.shared

    @State private var selectedCategory: String = "general"
    @State private var activeVerseRef: String? = nil
    @State private var devotional: GeneratedDevotional? = nil
    @State private var isLoadingDevotional: Bool = false
    @State private var showDevotionalSheet: Bool = false

    private var categories: [(id: String, label: String, icon: String)] {
        [
            ("general", loc.s("all"), "square.grid.2x2"),
            ("men", loc.s("men"), "shield"),
            ("women", loc.s("women"), "heart"),
            ("youth", loc.s("youth"), "bolt"),
            ("kids", loc.s("kids"), "star"),
            ("marriage", loc.s("marriage"), "sparkles"),
            ("new_believer", loc.s("newBeliever"), "leaf")
        ]
    }

    private var verses: [CuratedVerse] {
        if selectedCategory == "general" {
            return loc.featuredVerses
        }
        return BibleCatalog.discoverVerses[selectedCategory] ?? loc.featuredVerses
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VeritasMetalCTAButton(
                    title: loc.s("bibleCharacters"),
                    subtitle: loc.s("bibleCharactersSub"),
                    icon: "crown.fill",
                    prominent: true,
                    cornerRadius: 18,
                    accessibilityId: "discover_characters_cta"
                ) {
                    router.pushFromHome(.bibleCharacters)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categories, id: \.id) { cat in
                            let selected = selectedCategory == cat.id
                            Button {
                                withAnimation(.easeInOut(duration: 0.18)) { selectedCategory = cat.id }
                            } label: {
                                Label(cat.label, systemImage: cat.icon)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(selected ? VeritasPalette.gold : VeritasPalette.card)
                                    .foregroundStyle(selected ? Color.black : VeritasPalette.foreground)
                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                    .overlay(VeritasGoldPulseOverlay(cornerRadius: 11, intensity: selected ? 0 : 0.85))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                LazyVStack(spacing: 12) {
                    ForEach(verses) { verse in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(loc.localizedBookRef(verse.ref))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(VeritasPalette.gold)
                                Spacer()
                                Text(verse.theme.uppercased())
                                    .font(.caption2.weight(.bold))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(VeritasPalette.surface)
                                    .foregroundStyle(VeritasPalette.gold)
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            }

                            Text("“\(verse.text)”")
                                .font(.system(size: 17, design: .serif))
                                .lineSpacing(4)
                                .foregroundStyle(VeritasPalette.foreground)

                            HStack(spacing: 10) {
                                Button {
                                    Task { await generateDevotional(for: verse.ref) }
                                } label: {
                                    Label(loc.s("aiDevotional"), systemImage: "sparkles")
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 13)
                                        .padding(.vertical, 8)
                                        .background(VeritasPalette.gold)
                                        .foregroundStyle(Color.black)
                                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    router.openPassage(book: verse.book, chapter: verse.chapter, verse: verse.verse)
                                } label: {
                                    Label(loc.tabTitle("read"), systemImage: "book.open")
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 13)
                                        .padding(.vertical, 8)
                                        .foregroundStyle(VeritasPalette.foreground)
                                        .veritasFullBleedButton(cornerRadius: 11, fill: VeritasPalette.surface)
                                }
                                .buttonStyle(.plain)

                                Spacer()

                                Button {
                                    presentSystemShareSheet(items: ["“\(verse.text)” — \(loc.localizedBookRef(verse.ref))"])
                                } label: {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(VeritasPalette.gold)
                                        .frame(width: 36, height: 34)
                                        .veritasFullBleedButton(cornerRadius: 10, fill: VeritasPalette.surface)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                        .veritasFullBleedButton(cornerRadius: 18, fill: VeritasPalette.card, intensity: 0.72)
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 130)
        }
        .veritasHideScrollEdgeEffects()
        .background(VeritasPalette.background.ignoresSafeArea())
        .navigationTitle(loc.s("discover"))
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showDevotionalSheet) { devotionalSheet }
        .onAppear {
            if let initialCategory {
                selectedCategory = initialCategory
            } else {
                selectedCategory = router.discoverCategory
            }
        }
        .onChange(of: router.discoverCategory) { _, newCat in
            if initialCategory == nil {
                selectedCategory = newCat
            }
        }
    }

    private var devotionalSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if isLoadingDevotional {
                        VStack(spacing: 14) {
                            ProgressView().tint(VeritasPalette.gold)
                            Text("...")
                                .font(.subheadline)
                                .foregroundStyle(VeritasPalette.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                    } else if let devo = devotional {
                        Text(devo.title ?? loc.s("aiDevotional"))
                            .font(.system(size: 26, weight: .semibold, design: .serif))
                            .foregroundStyle(VeritasPalette.foreground)

                        if let ref = devo.key_verse ?? activeVerseRef {
                            Text(loc.localizedBookRef(ref))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(VeritasPalette.gold)
                        }

                        if let reflection = devo.reflection {
                            Text(reflection).font(.body).lineSpacing(5).foregroundStyle(VeritasPalette.foreground)
                        }

                        if let insights = devo.insights, !insights.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(insights, id: \.self) { insight in
                                    HStack(alignment: .top, spacing: 8) {
                                        Image(systemName: "sparkle").font(.caption).foregroundStyle(VeritasPalette.gold).padding(.top, 3)
                                        Text(insight).font(.subheadline).foregroundStyle(VeritasPalette.foreground)
                                    }
                                }
                            }
                            .padding(14)
                            .background(VeritasPalette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        if let app = devo.application {
                            Text(app)
                                .font(.subheadline)
                                .foregroundStyle(VeritasPalette.foreground)
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(VeritasPalette.sage.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        if let prayer = devo.prayer {
                            Text(prayer)
                                .font(.system(size: 16, design: .serif).italic())
                                .foregroundStyle(VeritasPalette.foreground)
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(VeritasPalette.card)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }
                .padding(20)
            }
            .background(VeritasPalette.background.ignoresSafeArea())
            .navigationTitle(loc.s("aiDevotional"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showDevotionalSheet = false
                    } label: {
                        Text(loc.s("done"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func generateDevotional(for verseRef: String) async {
        activeVerseRef = verseRef
        devotional = nil
        isLoadingDevotional = true
        showDevotionalSheet = true
        defer { isLoadingDevotional = false }

        if let res: DevotionalResponse = try? await Base44Client.shared.invokeFunction("generateDevotional", payload: [
            "verse_ref": verseRef,
            "category": selectedCategory,
            "language": loc.language.rawValue
        ]), let d = res.devotional {
            self.devotional = d
            return
        }

        self.devotional = GeneratedDevotional(
            title: loc.localizedBookRef(verseRef),
            key_verse: verseRef,
            reflection: loc.s("dailyReflectionBody"),
            insights: nil,
            application: nil,
            prayer: nil
        )
    }
}

// MARK: - Tailored Demographic Hub Pages (Kids, Women, Men, Youth, Marriage, New Believer)

struct DemographicStory: Identifiable, Hashable {
    let id: String
    let titleEN: String
    let titleES: String
    let subtitleEN: String
    let subtitleES: String
    let verseRef: String
    let photo: String
    let bodyEN: String
    let bodyES: String
    let takeawayEN: String
    let takeawayES: String
    let prayerEN: String
    let prayerES: String
}

struct DemographicThemeConfig {
    let key: String
    let titleEN: String
    let titleES: String
    let taglineEN: String
    let taglineES: String
    let heroPhoto: String
    let accentHex: String
    let icon: String
    let prayerEN: String
    let prayerES: String
    let versesEN: [CuratedVerse]
    let versesES: [CuratedVerse]
    let stories: [DemographicStory]
}

struct DemographicHubView: View {
    let category: String

    @Environment(\.dismiss) private var dismiss
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var loc = LocalizationManager.shared

    @State private var activeStory: DemographicStory? = nil

    private var es: Bool { loc.language == .es }
    private var config: DemographicThemeConfig { Self.config(for: category) }

    private var demographicPlans: [PresetPlan] {
        let code = es ? "es" : "en"
        let exact = BibleCatalog.presetPlans.filter { $0.category == category && $0.lang == code }
        if !exact.isEmpty { return exact }
        return Array(BibleCatalog.presetPlans.filter { $0.lang == code }.prefix(3))
    }

    var body: some View {
        let accent = Color(hex: config.accentHex)
        let verses = es ? config.versesES : config.versesEN

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                // 1. Full-Bleed Age/Audience-Themed Hero Header
                ZStack(alignment: .bottomLeading) {
                    if let url = VeritasPhotoCatalog.urls[config.heroPhoto] {
                        CachedPhotoBackground(urlString: url, grayscale: false, contrast: 1.05)
                            .frame(height: 310)
                    } else {
                        LinearGradient(colors: [accent, Color(hex: "#141210")], startPoint: .top, endPoint: .bottom)
                            .frame(height: 310)
                    }

                    LinearGradient(
                        colors: [
                            accent.opacity(0.28),
                            Color.black.opacity(0.22),
                            Color.black.opacity(0.70),
                            VeritasPalette.background
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Button {
                                dismiss()
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(Color.white)
                                    .frame(width: 40, height: 40)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("demo_hub_back")

                            Spacer()

                            Label(es ? config.titleES : config.titleEN, systemImage: config.icon)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(accent.opacity(0.82))
                                .clipShape(Capsule())
                        }
                        .padding(.top, VeritasSafeArea.top + 8)

                        Spacer()

                        Text(es ? config.titleES : config.titleEN)
                            .font(.system(size: 32, weight: .bold, design: .serif))
                            .foregroundStyle(Color.white)

                        Text(es ? config.taglineES : config.taglineEN)
                            .font(.subheadline)
                            .foregroundStyle(Color.white.opacity(0.9))
                            .lineSpacing(3)
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
                }
                .frame(minHeight: 310)

                VStack(alignment: .leading, spacing: 24) {
                    // 2. Bible Stories & Foundational Teachings
                    VStack(alignment: .leading, spacing: 12) {
                        Text(loc.s("storiesTeachings"))
                            .font(.caption.weight(.bold))
                            .tracking(1.3)
                            .foregroundStyle(accent)

                        ForEach(config.stories) { story in
                            Button {
                                activeStory = story
                            } label: {
                                HStack(spacing: 14) {
                                    ZStack {
                                        if let url = VeritasPhotoCatalog.urls[story.photo] {
                                            CachedPhotoBackground(urlString: url, grayscale: false, contrast: 1.04)
                                        } else {
                                            accent.opacity(0.4)
                                        }
                                        LinearGradient(colors: [Color.clear, Color.black.opacity(0.45)], startPoint: .top, endPoint: .bottom)
                                    }
                                    .frame(width: 78, height: 78)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(loc.localizedBookRef(story.verseRef).uppercased())
                                            .font(.system(size: 10.5, weight: .bold))
                                            .tracking(0.8)
                                            .foregroundStyle(accent)
                                        Text(es ? story.titleES : story.titleEN)
                                            .font(.system(size: 17, weight: .semibold, design: .serif))
                                            .foregroundStyle(VeritasPalette.foreground)
                                            .multilineTextAlignment(.leading)
                                            .lineLimit(2)
                                        Text(es ? story.subtitleES : story.subtitleEN)
                                            .font(.caption)
                                            .foregroundStyle(VeritasPalette.muted)
                                            .multilineTextAlignment(.leading)
                                            .lineLimit(2)
                                    }
                                    Spacer(minLength: 4)
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(VeritasPalette.muted)
                                }
                                .padding(12)
                                .background(VeritasPalette.card)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(accent.opacity(0.28), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // 3. Encouraging Verses Tailored to This Audience (1-Tap to Glowing Verse Spotlight!)
                    VStack(alignment: .leading, spacing: 12) {
                        Text(loc.s("encouragingVerses"))
                            .font(.caption.weight(.bold))
                            .tracking(1.3)
                            .foregroundStyle(accent)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(verses) { v in
                                    Button {
                                        router.openPassage(book: v.book, chapter: v.chapter, verse: v.verse)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 10) {
                                            Text(v.theme.uppercased())
                                                .font(.system(size: 10, weight: .bold))
                                                .tracking(1.0)
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 4)
                                                .background(accent.opacity(0.18))
                                                .foregroundStyle(accent)
                                                .clipShape(Capsule())
                                            Text("“\(v.text)”")
                                                .font(.system(size: 15, design: .serif).italic())
                                                .foregroundStyle(VeritasPalette.foreground)
                                                .lineLimit(4)
                                                .multilineTextAlignment(.leading)
                                            Spacer(minLength: 0)
                                            HStack {
                                                Text(v.ref)
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(accent)
                                                Spacer()
                                                Image(systemName: "book.open.fill")
                                                    .font(.caption2)
                                                    .foregroundStyle(VeritasPalette.muted)
                                            }
                                        }
                                        .padding(15)
                                        .frame(width: 260, height: 162, alignment: .topLeading)
                                        .veritasFullBleedButton(cornerRadius: 18, fill: VeritasPalette.card, intensity: 0.55)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // 4. Tailored Reading Plans
                    if !demographicPlans.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(loc.s("tailoredPlans"))
                                .font(.caption.weight(.bold))
                                .tracking(1.3)
                                .foregroundStyle(accent)

                            ForEach(demographicPlans) { plan in
                                Button {
                                    router.openPlans(planTitle: plan.title)
                                } label: {
                                    HStack(spacing: 14) {
                                        PlanCoverArtwork(plan: plan, size: 70, cornerRadius: 14)
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(plan.title)
                                                .font(.system(size: 16.5, weight: .semibold, design: .serif))
                                                .foregroundStyle(VeritasPalette.foreground)
                                                .multilineTextAlignment(.leading)
                                            Text("\(plan.durationDays) \(loc.s("days")) · \(plan.description)")
                                                .font(.caption)
                                                .foregroundStyle(VeritasPalette.muted)
                                                .lineLimit(2)
                                                .multilineTextAlignment(.leading)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(accent)
                                    }
                                    .padding(12)
                                    .background(VeritasPalette.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // 5. Guided Prayer Card
                    VStack(alignment: .leading, spacing: 12) {
                        Label(loc.s("dailyPrayer"), systemImage: "hands.sparkles.fill")
                            .font(.caption.weight(.bold))
                            .tracking(1.2)
                            .foregroundStyle(accent)
                        Text(es ? config.prayerES : config.prayerEN)
                            .font(.system(size: 16, design: .serif).italic())
                            .lineSpacing(5)
                            .foregroundStyle(VeritasPalette.foreground)

                        Button {
                            router.assistantInitialAgent = "prayer_companion"
                            router.showAssistant = true
                        } label: {
                            Label(es ? "Orar y explorar con Guía IA" : "Pray & Explore with Veritas Guide", systemImage: "sparkles")
                                .font(.caption.weight(.semibold))
                                .veritasCleanPill(prominent: true, horizontalPadding: 16, verticalPadding: 10)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(accent.opacity(0.35), lineWidth: 1))
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 134)
        }
        .ignoresSafeArea(.container, edges: .top)
        .veritasHideScrollEdgeEffects()
        .background(VeritasPalette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $activeStory) { story in
            storyDetailSheet(story, accent: accent)
        }
    }

    private func storyDetailSheet(_ story: DemographicStory, accent: Color) -> some View {
        VStack(spacing: 0) {
            VeritasSheetHeader(
                title: es ? story.titleES : story.titleEN,
                trailingTitle: loc.s("done"),
                trailingProminent: true
            ) {
                activeStory = nil
            }

            Divider().overlay(VeritasPalette.hairline)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    ZStack(alignment: .bottomLeading) {
                        if let url = VeritasPhotoCatalog.urls[story.photo] {
                            CachedPhotoBackground(urlString: url, grayscale: false, contrast: 1.05)
                        } else {
                            accent
                        }
                        LinearGradient(colors: [.clear, Color.black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                        Button {
                            activeStory = nil
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                router.openVerseRef(story.verseRef)
                            }
                        } label: {
                            Label(loc.localizedBookRef(story.verseRef), systemImage: "book.open.fill")
                                .font(.caption.weight(.bold))
                                .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 8)
                        }
                        .buttonStyle(.plain)
                        .padding(14)
                    }
                    .frame(height: 190)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    Text(es ? story.bodyES : story.bodyEN)
                        .font(.system(size: 16.5))
                        .lineSpacing(6)
                        .foregroundStyle(VeritasPalette.foreground)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(es ? "VERDAD PARA RECORDAR" : "TRUTH TO REMEMBER")
                            .font(.caption2.weight(.bold))
                            .tracking(1.2)
                            .foregroundStyle(accent)
                        Text(es ? story.takeawayES : story.takeawayEN)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(VeritasPalette.foreground)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(accent.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(alignment: .leading, spacing: 6) {
                        Text(loc.s("prayerLabel").uppercased())
                            .font(.caption2.weight(.bold))
                            .tracking(1.2)
                            .foregroundStyle(VeritasPalette.gold)
                        Text(es ? story.prayerES : story.prayerEN)
                            .font(.system(size: 15.5, design: .serif).italic())
                            .lineSpacing(4)
                            .foregroundStyle(VeritasPalette.foreground.opacity(0.9))
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(VeritasPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(18)
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .presentationDetents([.large])
    }

    // MARK: - Complete Bilingual Curated Content for All 6 Demographics

    private static func config(for cat: String) -> DemographicThemeConfig {
        switch cat {
        case "kids":
            return DemographicThemeConfig(
                key: "kids",
                titleEN: "Kids & Family", titleES: "Niños y Familia",
                taglineEN: "Joyful Bible stories, big promises, and simple truths to grow brave, kind hearts.",
                taglineES: "Historias bíblicas llenas de alegría, promesas grandes y verdades sencillas para corazones valientes.",
                heroPhoto: "wheat", accentHex: "#E0A13B", icon: "star.fill",
                prayerEN: "Dear Jesus, thank You for always walking beside me. Make me brave, kind, and joyful today. Amen!",
                prayerES: "Querido Jesús, gracias porque siempre caminas conmigo. Hazme valiente, amable y alegre hoy. ¡Amén!",
                versesEN: [
                    CuratedVerse(ref: "Psalms 56:3", book: "Psalms", chapter: 56, verse: 3, text: "What time I am afraid, I will trust in thee.", theme: "Courage"),
                    CuratedVerse(ref: "Ephesians 4:32", book: "Ephesians", chapter: 4, verse: 32, text: "Be ye kind one to another, tenderhearted, forgiving one another.", theme: "Kindness"),
                    CuratedVerse(ref: "Psalms 139:14", book: "Psalms", chapter: 139, verse: 14, text: "I will praise thee; for I am fearfully and wonderfully made.", theme: "Identity"),
                    CuratedVerse(ref: "Matthew 19:14", book: "Matthew", chapter: 19, verse: 14, text: "Suffer little children, and forbid them not, to come unto me: for of such is the kingdom of heaven.", theme: "Belonging")
                ],
                versesES: [
                    CuratedVerse(ref: "Salmos 56:3", book: "Psalms", chapter: 56, verse: 3, text: "En el día que temo, yo en ti confío.", theme: "Valentía"),
                    CuratedVerse(ref: "Efesios 4:32", book: "Ephesians", chapter: 4, verse: 32, text: "Sed benignos unos con otros, misericordiosos, perdonándoos unos a otros.", theme: "Bondad"),
                    CuratedVerse(ref: "Salmos 139:14", book: "Psalms", chapter: 139, verse: 14, text: "Te alabaré; porque formidables, maravillosas son tus obras.", theme: "Identidad"),
                    CuratedVerse(ref: "Mateo 19:14", book: "Matthew", chapter: 19, verse: 14, text: "Dejad a los niños venir a mí, y no se lo impidáis; porque de los tales es el reino de los cielos.", theme: "Amor")
                ],
                stories: [
                    DemographicStory(
                        id: "kids_david",
                        titleEN: "David & the Giant", titleES: "David y el Gigante",
                        subtitleEN: "How a young shepherd trusted a very big God", subtitleES: "Cómo un joven pastor confió en un Dios muy grande",
                        verseRef: "1 Samuel 17:45", photo: "mountains",
                        bodyEN: "Everyone in the army was trembling before Goliath, a giant soldier taller than anyone had ever seen. Only young David remembered who God is! With five smooth stones and giant faith, David stepped forward knowing God Himself was fighting for His people.",
                        bodyES: "Todos en el ejército temblaban frente a Goliat, un gigante enorme. ¡Solo el joven David recordó lo grande que es Dios! Con cinco piedras lisas y una fe gigante, David dio un paso adelante sabiendo que Dios peleaba a su favor.",
                        takeawayEN: "You are never too small for God to do big things through you.",
                        takeawayES: "Nunca eres demasiado pequeño para que Dios haga cosas grandes contigo.",
                        prayerEN: "God, thank You for being bigger than anything that scares me. Help me trust You today! Amen.",
                        prayerES: "Dios, gracias porque eres más grande que cualquier miedo. ¡Ayúdame a confiar en Ti hoy! Amén."
                    ),
                    DemographicStory(
                        id: "kids_loaves",
                        titleEN: "A Boy's Lunch Feeds 5,000", titleES: "Cinco Panes y Dos Peces",
                        subtitleEN: "When we share what we have, Jesus multiplies it", subtitleES: "Cuando compartimos lo que tenemos, Jesús lo multiplica",
                        verseRef: "John 6:9", photo: "wheat",
                        bodyEN: "Thousands of hungry people sat on the hillside listening to Jesus. One boy offered his small lunch — five barley loaves and two small fish. Jesus smiled, thanked the Father, and multiplied that little gift until everyone ate and twelve baskets were left over!",
                        bodyES: "Miles de personas escuchaban a Jesús y tenían hambre. Un niño compartió su pequeña comida: cinco panes y dos peces. Jesús sonrió, dio gracias al Padre y multiplicó ese regalo hasta que todos comieron y sobraron doce canastas.",
                        takeawayEN: "Little becomes much when you place it in Jesus' hands.",
                        takeawayES: "Lo poquito se vuelve muchísimo cuando lo pones en las manos de Jesús.",
                        prayerEN: "Jesus, help me share happily with others today. Use my life to bless my friends! Amen.",
                        prayerES: "Jesús, ayúdame a compartir con alegría hoy y bendecir a los demás. ¡Amén!"
                    ),
                    DemographicStory(
                        id: "kids_storm",
                        titleEN: "Jesus Calms the Storm", titleES: "Jesús Calma la Tormenta",
                        subtitleEN: "Even the wind and waves obey His gentle voice", subtitleES: "Hasta el viento y las olas obedecen Su voz",
                        verseRef: "Mark 4:39", photo: "sea_boat",
                        bodyEN: "Waves crashed into the disciples' boat at night while Jesus rested peacefully. When they woke Him up, Jesus stood and spoke just three words: 'Peace, be still.' Immediately the wind stopped and the sea became calm like glass!",
                        bodyES: "Las olas golpeaban la barca de noche mientras Jesús descansaba en paz. Cuando lo despertaron, Jesús se levantó y dijo: 'Calla, enmudece'. ¡Al instante el viento cesó y el mar quedó en calma total!",
                        takeawayEN: "When life feels stormy, Jesus is right in the boat with you.",
                        takeawayES: "Cuando algo se sienta como una tormenta, Jesús está en la barca contigo.",
                        prayerEN: "Thank You, Jesus, for bringing peace to my heart tonight and every day. Amen.",
                        prayerES: "Gracias, Jesús, por traer paz a mi corazón cada día y cada noche. Amén."
                    )
                ]
            )

        case "women":
            return DemographicThemeConfig(
                key: "women",
                titleEN: "Women of Grace", titleES: "Mujeres de Gracia",
                taglineEN: "Dignity, quiet strength, wisdom, and unshakable worth anchored in the Father's love.",
                taglineES: "Dignidad, fortaleza serena, sabiduría y valor inquebrantable anclados en el amor del Padre.",
                heroPhoto: "lily", accentHex: "#D4828B", icon: "heart.fill",
                prayerEN: "Father, clothe my heart with strength, dignity, and gentle wisdom today. Let my peace overflow from knowing I am fully loved by You. Amen.",
                prayerES: "Padre, vísteme hoy de fuerza, dignidad y sabiduría apacible. Que mi paz brote de saberme plenamente amada por Ti. Amén.",
                versesEN: [
                    CuratedVerse(ref: "Proverbs 31:25", book: "Proverbs", chapter: 31, verse: 25, text: "Strength and honour are her clothing; and she shall rejoice in time to come.", theme: "Dignity"),
                    CuratedVerse(ref: "Psalms 46:5", book: "Psalms", chapter: 46, verse: 5, text: "God is in the midst of her; she shall not be moved: God shall help her, and that right early.", theme: "Steadfast"),
                    CuratedVerse(ref: "Luke 1:45", book: "Luke", chapter: 1, verse: 45, text: "Blessed is she that believed: for there shall be a performance of those things which were told her from the Lord.", theme: "Faith"),
                    CuratedVerse(ref: "1 Peter 3:4", book: "1 Peter", chapter: 3, verse: 4, text: "The ornament of a meek and quiet spirit, which is in the sight of God of great price.", theme: "Beauty")
                ],
                versesES: [
                    CuratedVerse(ref: "Proverbios 31:25", book: "Proverbs", chapter: 31, verse: 25, text: "Fuerza y honor son su vestidura; y se ríe de lo por venir.", theme: "Dignidad"),
                    CuratedVerse(ref: "Salmos 46:5", book: "Psalms", chapter: 46, verse: 5, text: "Dios está en medio de ella; no será conmovida. Dios la ayudará al clarear la mañana.", theme: "Firmeza"),
                    CuratedVerse(ref: "Lucas 1:45", book: "Luke", chapter: 1, verse: 45, text: "Bienaventurada la que creyó, porque se cumplirá lo que le fue dicho de parte del Señor.", theme: "Fe"),
                    CuratedVerse(ref: "1 Pedro 3:4", book: "1 Peter", chapter: 3, verse: 4, text: "El incorruptible ornato de un espíritu afable y apacible, que es de grande estima delante de Dios.", theme: "Belleza")
                ],
                stories: [
                    DemographicStory(
                        id: "women_esther",
                        titleEN: "Esther: For Such a Time", titleES: "Ester: Para Esta Hora",
                        subtitleEN: "Courage, fasting, and grace in pivotal moments", subtitleES: "Valentía, oración y gracia en momentos decisivos",
                        verseRef: "Esther 4:14", photo: "lily",
                        bodyEN: "Placed in a palace during a season of danger, Esther chose prayer and courageous obedience over silent comfort. God used her wisdom and timing to rescue an entire generation.",
                        bodyES: "Puesta en un palacio en tiempos difíciles, Ester eligió la oración y la obediencia valiente por encima de la comodidad. Dios usó su sabiduría y gracia para rescatar a todo un pueblo.",
                        takeawayEN: "God intentionally positioned your voice and grace for this exact season.",
                        takeawayES: "Dios te posicionó con propósito y gracia para este tiempo exacto.",
                        prayerEN: "Lord, give me Esther's clarity, discernment, and courage right where You have placed me. Amen.",
                        prayerES: "Señor, dame la claridad, el discernimiento y la valentía de Ester donde me has puesto. Amén."
                    ),
                    DemographicStory(
                        id: "women_ruth",
                        titleEN: "Ruth: Covenant Kindness", titleES: "Rut: Fidelidad que Redime",
                        subtitleEN: "How everyday loyalty opens doors to redemption", subtitleES: "Cómo la lealtad cotidiana abre puertas de redención",
                        verseRef: "Ruth 1:16", photo: "wildflower",
                        bodyEN: "In a season of grief, Ruth chose steadfast love ('chesed') toward Naomi and gathered grain with humble diligence. God wove her quiet faithfulness directly into the lineage of King David and Jesus.",
                        bodyES: "En medio del duelo, Rut eligió amar con lealtad constante a Noemí y trabajar con humildad. Dios tejió su fidelidad silenciosa directamente en la genealogía del Rey David y de Jesús.",
                        takeawayEN: "No act of unseen faithfulness is ever wasted in the Kingdom of God.",
                        takeawayES: "Ningún acto de fidelidad en lo secreto se pierde en el Reino de Dios.",
                        prayerEN: "Father, bless my everyday faithfulness and turn every empty field into harvest. Amen.",
                        prayerES: "Padre, bendice mi fidelidad cotidiana y transforma cada desierto en cosecha. Amén."
                    )
                ]
            )

        case "men":
            return DemographicThemeConfig(
                key: "men",
                titleEN: "Men of Integrity", titleES: "Hombres de Integridad",
                taglineEN: "Courage, servant leadership, steadfast brotherhood, and character forged in Scripture.",
                taglineES: "Valentía, liderazgo de servicio, hermandad firme y carácter forjado en las Escrituras.",
                heroPhoto: "mountains", accentHex: "#C69546", icon: "shield.fill",
                prayerEN: "Father, make me a man of steady courage, clean hands, and a tender, faithful heart toward my family and brothers. Amen.",
                prayerES: "Padre, fórmame como un hombre de valentía firme, manos limpias y un corazón fiel para mi familia y hermanos. Amén.",
                versesEN: [
                    CuratedVerse(ref: "Joshua 1:9", book: "Joshua", chapter: 1, verse: 9, text: "Be strong and of a good courage; be not afraid, neither be thou dismayed: for the LORD thy God is with thee.", theme: "Courage"),
                    CuratedVerse(ref: "1 Corinthians 16:13", book: "1 Corinthians", chapter: 16, verse: 13, text: "Watch ye, stand fast in the faith, quit you like men, be strong.", theme: "Strength"),
                    CuratedVerse(ref: "Proverbs 27:17", book: "Proverbs", chapter: 27, verse: 17, text: "Iron sharpeneth iron; so a man sharpeneth the countenance of his friend.", theme: "Brotherhood"),
                    CuratedVerse(ref: "Micah 6:8", book: "Micah", chapter: 6, verse: 8, text: "To do justly, and to love mercy, and to walk humbly with thy God.", theme: "Integrity")
                ],
                versesES: [
                    CuratedVerse(ref: "Josué 1:9", book: "Joshua", chapter: 1, verse: 9, text: "Esfuérzate y sé valiente; no temas ni desmayes, porque Jehová tu Dios estará contigo.", theme: "Valentía"),
                    CuratedVerse(ref: "1 Corintios 16:13", book: "1 Corinthians", chapter: 16, verse: 13, text: "Velad, estad firmes en la fe; portaos varonilmente, y esforzaos.", theme: "Firmeza"),
                    CuratedVerse(ref: "Proverbios 27:17", book: "Proverbs", chapter: 27, verse: 17, text: "Hierro con hierro se aguza; y así el hombre aguza el rostro de su amigo.", theme: "Hermandad"),
                    CuratedVerse(ref: "Miqueas 6:8", book: "Micah", chapter: 6, verse: 8, text: "Hacer justicia, y amar misericordia, y humillarte ante tu Dios.", theme: "Integridad")
                ],
                stories: [
                    DemographicStory(
                        id: "men_joseph",
                        titleEN: "Joseph: Integrity in the Dark", titleES: "José: Integridad en lo Secreto",
                        subtitleEN: "Staying honorable when no one is watching", subtitleES: "Mantener el honor cuando nadie está mirando",
                        verseRef: "Genesis 39:9", photo: "mountains",
                        bodyEN: "Far from home and tempted in secret, Joseph refused to compromise his covenant with God. Even through unfair seasons, God elevated Joseph's proven integrity to save nations.",
                        bodyES: "Lejos de casa y tentado en lo secreto, José se negó a negociar su pacto con Dios. A través de cada prueba, Dios elevó su carácter íntegro para sustentar naciones.",
                        takeawayEN: "Private integrity prepares you for public stewardship.",
                        takeawayES: "La integridad en lo privado te prepara para el liderazgo en lo público.",
                        prayerEN: "Lord, guard my mind, my words, and my integrity in every room I enter today. Amen.",
                        prayerES: "Señor, guarda mi mente, mis palabras y mi integridad en cada lugar que pise hoy. Amén."
                    ),
                    DemographicStory(
                        id: "men_nehemiah",
                        titleEN: "Nehemiah: Rebuilding the Walls", titleES: "Nehemías: Reconstruyendo Muros",
                        subtitleEN: "Prayerful vision paired with relentless action", subtitleES: "Visión en oración unida a acción constante",
                        verseRef: "Nehemiah 6:3", photo: "canyon",
                        bodyEN: "When Nehemiah heard Jerusalem's walls were broken, he wept and prayed first — then rallied families to rebuild side by side, refusing distractions until the work was finished.",
                        bodyES: "Al escuchar que los muros estaban caídos, Nehemías oró primero y luego inspiró a las familias a reconstruir hombro a hombro, sin distraerse hasta terminar la obra.",
                        takeawayEN: "Real leadership kneels in prayer first and builds faithfully with others.",
                        takeawayES: "El liderazgo verdadero primero se arrodilla a orar y luego edifica junto a otros.",
                        prayerEN: "Father, give me vision, focus, and endurance to build what honors You. Amen.",
                        prayerES: "Padre, dame visión, enfoque y constancia para edificar lo que Te honra. Amén."
                    )
                ]
            )

        case "youth":
            return DemographicThemeConfig(
                key: "youth",
                titleEN: "Youth & Next Gen", titleES: "Jóvenes en Cristo",
                taglineEN: "Unshakable identity, fearless calling, and real faith for your generation.",
                taglineES: "Identidad firme, llamado valiente y una fe real que ilumina a tu generación.",
                heroPhoto: "sunrise", accentHex: "#E58042", icon: "bolt.fill",
                prayerEN: "Jesus, silence comparison and pressure today. Anchor my identity in Your voice and use my life boldly where I study and work. Amen.",
                prayerES: "Jesús, silencia hoy la comparación y la presión. Ancla mi identidad en Tu voz y usa mi vida con poder donde estudio y trabajo. Amén.",
                versesEN: [
                    CuratedVerse(ref: "1 Timothy 4:12", book: "1 Timothy", chapter: 4, verse: 12, text: "Let no man despise thy youth; but be thou an example of the believers, in word, in conversation, in charity.", theme: "Leadership"),
                    CuratedVerse(ref: "Jeremiah 29:11", book: "Jeremiah", chapter: 29, verse: 11, text: "For I know the thoughts that I think toward you, saith the LORD, thoughts of peace, and not of evil, to give you an expected end.", theme: "Purpose"),
                    CuratedVerse(ref: "Psalms 119:9", book: "Psalms", chapter: 119, verse: 9, text: "Wherewithal shall a young man cleanse his way? by taking heed thereto according to thy word.", theme: "Clarity")
                ],
                versesES: [
                    CuratedVerse(ref: "1 Timoteo 4:12", book: "1 Timothy", chapter: 4, verse: 12, text: "Ninguno tenga en poco tu juventud, sino sé ejemplo de los creyentes en palabra, conducta, amor, espíritu, fe y pureza.", theme: "Liderazgo"),
                    CuratedVerse(ref: "Jeremías 29:11", book: "Jeremiah", chapter: 29, verse: 11, text: "Porque yo sé los pensamientos que tengo acerca de vosotros, pensamientos de paz, para daros el fin que esperáis.", theme: "Propósito"),
                    CuratedVerse(ref: "Salmos 119:9", book: "Psalms", chapter: 119, verse: 9, text: "¿Con qué limpiará el joven su camino? Con guardar tu palabra.", theme: "Claridad")
                ],
                stories: [
                    DemographicStory(
                        id: "youth_daniel",
                        titleEN: "Daniel: Standing Tall in Babylon", titleES: "Daniel: Firme en Babilonia",
                        subtitleEN: "Keeping your convictions without losing your kindness", subtitleES: "Mantener tus convicciones con excelencia y respeto",
                        verseRef: "Daniel 1:8", photo: "sunrise",
                        bodyEN: "Taken as a teenager into a new culture, Daniel resolved in his heart to honor God while serving with excellence and respect. God gave him extraordinary wisdom that outlasted empires.",
                        bodyES: "Llevado siendo joven a una cultura diferente, Daniel propuso en su corazón honrar a Dios sirviendo con excelencia y respeto. Dios le dio sabiduría sobresaliente que marcó generaciones.",
                        takeawayEN: "Conviction + humility makes your life shine brighter than blending in.",
                        takeawayES: "La convicción unida a la humildad hace brillar tu vida mucho más que encajar.",
                        prayerEN: "Lord, give me wisdom, excellence, and joyful courage to represent You today. Amen.",
                        prayerES: "Señor, dame sabiduría, excelencia y valentía alegre para representarte hoy. Amén."
                    )
                ]
            )

        case "marriage":
            return DemographicThemeConfig(
                key: "marriage",
                titleEN: "Sacred Marriage", titleES: "Matrimonio Sagrado",
                taglineEN: "Covenant love, patient grace, unity, and spiritual partnership centered on Christ.",
                taglineES: "Amor de pacto, gracia paciente, unidad y propósito espiritual centrados en Cristo.",
                heroPhoto: "marriage_warm", accentHex: "#C7735B", icon: "heart.circle.fill",
                prayerEN: "Father, guard our marriage with Your peace. Make us quick to listen, swift to forgive, and joyful to honor one another today. Amen.",
                prayerES: "Padre, guarda nuestro matrimonio con Tu paz. Haznos prontos para escuchar, rápidos para perdonar y alegres para honrarnos hoy. Amén.",
                versesEN: [
                    CuratedVerse(ref: "1 Corinthians 13:4", book: "1 Corinthians", chapter: 13, verse: 4, text: "Charity suffereth long, and is kind; charity envieth not; charity vaunteth not itself, is not puffed up.", theme: "Love"),
                    CuratedVerse(ref: "Ecclesiastes 4:12", book: "Ecclesiastes", chapter: 4, verse: 12, text: "A threefold cord is not quickly broken.", theme: "Unity"),
                    CuratedVerse(ref: "Colossians 3:14", book: "Colossians", chapter: 3, verse: 14, text: "Above all these things put on charity, which is the bond of perfectness.", theme: "Covenant")
                ],
                versesES: [
                    CuratedVerse(ref: "1 Corintios 13:4", book: "1 Corinthians", chapter: 13, verse: 4, text: "El amor es sufrido, es benigno; el amor no tiene envidia, el amor no es jactancioso.", theme: "Amor"),
                    CuratedVerse(ref: "Eclesiastés 4:12", book: "Ecclesiastes", chapter: 4, verse: 12, text: "Cordón de tres dobleces no se rompe pronto.", theme: "Unidad"),
                    CuratedVerse(ref: "Colosenses 3:14", book: "Colossians", chapter: 3, verse: 14, text: "Y sobre todas estas cosas vestíos de amor, que es el vínculo perfecto.", theme: "Pacto")
                ],
                stories: [
                    DemographicStory(
                        id: "marriage_aquila",
                        titleEN: "Aquila & Priscilla: Partners in Purpose", titleES: "Aquila y Priscila: Unidos en Propósito",
                        subtitleEN: "Building a home of hospitality, faith, and shared mission", subtitleES: "Construyendo un hogar de hospitalidad, fe y misión compartida",
                        verseRef: "Acts 18:26", photo: "marriage_warm",
                        bodyEN: "Every time Scripture mentions Aquila and Priscilla, they are named together — opening their home, strengthening believers, and mentoring leaders like Apollos side by side.",
                        bodyES: "Cada vez que la Escritura menciona a Aquila y Priscila aparecen juntos: abriendo su hogar, fortaleciendo creyentes y formando discípulos hombro a hombro.",
                        takeawayEN: "Marriage flourishes when two hearts align around Christ's shared purpose.",
                        takeawayES: "El matrimonio florece cuando dos corazones caminan juntos en el propósito de Cristo.",
                        prayerEN: "Jesus, be the center of our home, our conversations, and our shared calling. Amen.",
                        prayerES: "Jesús, sé el centro de nuestro hogar, nuestras conversaciones y nuestro llamado. Amén."
                    )
                ]
            )

        default: // new_believer
            return DemographicThemeConfig(
                key: "new_believer",
                titleEN: "New Believer", titleES: "Nuevo Creyente",
                taglineEN: "Welcome home. Clear, welcoming foundations for walking with Jesus day by day.",
                taglineES: "Bienvenido a casa. Fundamentos claros y cercanos para caminar con Jesús cada día.",
                heroPhoto: "forest", accentHex: "#5E9A68", icon: "leaf.fill",
                prayerEN: "Jesus, thank You for welcoming me by grace. Teach me Your Word, fill me with Your Spirit, and walk closely with me each day. Amen.",
                prayerES: "Jesús, gracias por recibirme por Tu gracia. Enséñame Tu Palabra, lléname de Tu Espíritu y camina cerca de mí cada día. Amén.",
                versesEN: [
                    CuratedVerse(ref: "2 Corinthians 5:17", book: "2 Corinthians", chapter: 5, verse: 17, text: "Therefore if any man be in Christ, he is a new creature: old things are passed away; behold, all things are become new.", theme: "New Life"),
                    CuratedVerse(ref: "Ephesians 2:8", book: "Ephesians", chapter: 2, verse: 8, text: "For by grace are ye saved through faith; and that not of yourselves: it is the gift of God.", theme: "Grace"),
                    CuratedVerse(ref: "John 3:16", book: "John", chapter: 3, verse: 16, text: "For God so loved the world, that he gave his only begotten Son, that whosoever believeth in him should not perish, but have everlasting life.", theme: "Salvation")
                ],
                versesES: [
                    CuratedVerse(ref: "2 Corintios 5:17", book: "2 Corinthians", chapter: 5, verse: 17, text: "De modo que si alguno está en Cristo, nueva criatura es; las cosas viejas pasaron; he aquí todas son hechas nuevas.", theme: "Nueva Vida"),
                    CuratedVerse(ref: "Efesios 2:8", book: "Ephesians", chapter: 2, verse: 8, text: "Porque por gracia sois salvos por medio de la fe; y esto no de vosotros, pues es don de Dios.", theme: "Gracia"),
                    CuratedVerse(ref: "Juan 3:16", book: "John", chapter: 3, verse: 16, text: "Porque de tal manera amó Dios al mundo, que ha dado a su Hijo unigénito, para que todo aquel que en él cree no se pierda.", theme: "Salvación")
                ],
                stories: [
                    DemographicStory(
                        id: "nb_grace",
                        titleEN: "How to Begin Reading the Bible", titleES: "Cómo Comenzar a Leer la Biblia",
                        subtitleEN: "Simple daily steps to hear God's voice in Scripture", subtitleES: "Pasos sencillos cada día para escuchar la voz de Dios",
                        verseRef: "John 1:1", photo: "forest",
                        bodyEN: "Start with the Gospel of John — one short chapter a day. Before reading, whisper a simple prayer: 'Lord, show me who You are today.' Highlight one verse that speaks to your heart and talk to God about it.",
                        bodyES: "Comienza con el Evangelio de Juan, un capítulo corto cada día. Antes de leer haz una oración sencilla: 'Señor, muéstrame hoy quién eres Tú'. Subraya un versículo que toque tu corazón y conversa con Dios sobre él.",
                        takeawayEN: "You don't need to know everything to walk closely with Jesus today.",
                        takeawayES: "No necesitas saberlo todo para caminar de cerca con Jesús hoy.",
                        prayerEN: "Father, make Your Word come alive to me as I begin this new journey with You. Amen.",
                        prayerES: "Padre, haz que Tu Palabra cobre vida en mí al comenzar este nuevo caminar Contigo. Amén."
                    )
                ]
            )
        }
    }
}
