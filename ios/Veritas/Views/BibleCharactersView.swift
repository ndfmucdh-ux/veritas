import SwiftUI
import MapKit

// MARK: - Bible Characters Study Hub

struct BibleCharactersView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var hSizeClass
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var store = CharacterStudyStore.shared

    @State private var selectedCategory: CharacterCategory = .all
    @State private var testamentFilter: String = "ALL" // ALL | OT | NT
    @State private var searchText: String = ""
    @State private var selectedCharacter: BibleCharacterProfile? = nil

    private var es: Bool { loc.language == .es }

    private var spotlightCharacter: BibleCharacterProfile {
        BibleCharactersCatalog.character(byId: store.lastStudiedCharacterId)
            ?? BibleCharactersCatalog.all.first!
    }

    private var filteredCharacters: [BibleCharacterProfile] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return BibleCharactersCatalog.all.filter { c in
            let catOK = selectedCategory == .all || selectedCategory == .bookAuthors || c.category == selectedCategory
            let testOK = testamentFilter == "ALL" || c.testament == testamentFilter
            if !catOK || !testOK { return false }
            if q.isEmpty { return true }
            return c.nameEN.lowercased().contains(q)
                || c.nameES.lowercased().contains(q)
                || c.titleEN.lowercased().contains(q)
                || c.titleES.lowercased().contains(q)
                || c.transliteration.lowercased().contains(q)
                || (c.authoredBooksEN?.lowercased().contains(q) ?? false)
                || (c.authoredBooksES?.lowercased().contains(q) ?? false)
        }
    }

    private var filtered66Books: [BibleBookAuthorship] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return BibleCharactersCatalog.all66BookAuthors.filter { b in
            let testOK = testamentFilter == "ALL" || b.testament == testamentFilter
            if !testOK { return false }
            if q.isEmpty { return true }
            return b.bookNameEN.lowercased().contains(q)
                || b.bookNameES.lowercased().contains(q)
                || b.authorEN.lowercased().contains(q)
                || b.authorES.lowercased().contains(q)
                || b.themeEN.lowercased().contains(q)
                || b.themeES.lowercased().contains(q)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                headerBar
                searchAndTestamentBar
                categoryPillStrip

                if selectedCategory == .bookAuthors {
                    bookAuthorshipAtlasSection
                } else {
                    if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && selectedCategory == .all && testamentFilter == "ALL" {
                        featuredCharacterSpotlight
                    }
                    charactersGridSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 134)
            .frame(maxWidth: hSizeClass == .regular ? 880 : .infinity)
            .frame(maxWidth: .infinity)
        }
        .veritasHideScrollEdgeEffects()
        .background(VeritasPalette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(item: $selectedCharacter) { profile in
            BibleCharacterDetailView(character: profile)
        }
    }

    // MARK: - Editorial Header

    private var headerBar: some View {
        HStack(spacing: 12) {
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
            .accessibilityIdentifier("characters_back_btn")

            VStack(alignment: .leading, spacing: 2) {
                Text(loc.s("bibleCharacters"))
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .foregroundStyle(VeritasPalette.foreground)
                Text(es ? "Estudia la Biblia a través de sus vidas, luchas y pactos" : "Study Scripture through lives, struggles, victories & covenants")
                    .font(.caption)
                    .foregroundStyle(VeritasPalette.muted)
                    .lineLimit(1)
            }
            Spacer()
        }
    }

    // MARK: - Search & Testament Filter

    private var searchAndTestamentBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.subheadline)
                    .foregroundStyle(VeritasPalette.gold)
                TextField(
                    es ? "Buscar personaje, libro o autor (ej. David, Moisés, Salmos)..." : "Search character, Bible book, or author (e.g. David, Moses, Psalms)...",
                    text: $searchText
                )
                .font(.subheadline)
                .foregroundStyle(VeritasPalette.foreground)
                .autocorrectionDisabled()
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(VeritasPalette.muted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

            HStack(spacing: 8) {
                testamentPill(id: "ALL", title: es ? "Toda la Biblia" : "All Scripture")
                testamentPill(id: "OT", title: es ? "Antiguo Testamento" : "Old Testament")
                testamentPill(id: "NT", title: es ? "Nuevo Testamento" : "New Testament")
            }
        }
    }

    private func testamentPill(id: String, title: String) -> some View {
        let active = testamentFilter == id
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.easeInOut(duration: 0.16)) { testamentFilter = id }
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .veritasCleanPill(prominent: active, horizontalPadding: 10, verticalPadding: 8)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Semantic Category Pill Strip

    private var categoryPillStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(CharacterCategory.allCases) { cat in
                    let active = selectedCategory == cat
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.easeInOut(duration: 0.18)) { selectedCategory = cat }
                    } label: {
                        Label(cat.title(loc.language), systemImage: cat.icon)
                            .font(.caption.weight(.semibold))
                            .veritasCleanPill(prominent: active, horizontalPadding: 13, verticalPadding: 9)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("char_cat_\(cat.rawValue)")
                }
            }
            .padding(.vertical, 2)
        }
    }

    // MARK: - Flagship Spotlight Card (with GPU Metal CTA!)

    private var featuredCharacterSpotlight: some View {
        let c = spotlightCharacter
        let done = store.completedCount(for: c.id)
        let total = c.studyDays.count

        return VeritasPhotoCard(
            photo: c.photo,
            watermarkIcon: c.icon,
            watermarkSize: 96,
            cornerRadius: 24,
            warmColor: true,
            veilTopOpacity: 0.34,
            veilBottomOpacity: 0.86
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .font(.caption2.weight(.bold))
                        Text(es ? "ESTUDIO DESTACADO" : "FEATURED CHARACTER STUDY")
                            .font(.caption2.weight(.bold))
                            .tracking(1.4)
                    }
                    .foregroundStyle(Color(hex: "#F2D59B"))

                    Spacer()

                    Text("\(c.originalName) · \(c.strongs)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.white.opacity(0.92))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.42))
                        .clipShape(Capsule())
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(c.name(loc.language))
                        .font(.system(size: 30, weight: .bold, design: .serif))
                        .foregroundStyle(Color.white)
                    Text(c.title(loc.language))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .lineLimit(2)
                }

                HStack(spacing: 8) {
                    metaChip(icon: "calendar", text: es ? "Plan \(total) días" : "\(total)-Day Plan")
                    metaChip(icon: "map.fill", text: es ? "\(c.mapStops.count) lugares" : "\(c.mapStops.count) Map Stops")
                    metaChip(icon: "character.book.closed.fill", text: c.testament == "OT" ? (es ? "Hebreo" : "Hebrew") : (es ? "Griego" : "Greek"))
                }

                VeritasMetalCTAButton(
                    title: done > 0
                        ? (es ? "Continuar Estudio (\(done)/\(total))" : "Continue Study (\(done)/\(total))")
                        : (es ? "Comenzar Estudio de \(c.name(loc.language))" : "Start \(c.name(loc.language)) Study"),
                    subtitle: es ? "Vida · Luchas · Hebreo/Griego · Mapa" : "Life Arc · Struggles · Hebrew/Greek · Map",
                    icon: c.icon,
                    prominent: true,
                    cornerRadius: 16,
                    accessibilityId: "characters_featured_cta"
                ) {
                    store.markVisited(c.id)
                    selectedCharacter = c
                }
                .padding(.top, 4)
            }
            .padding(20)
        }
    }

    private func metaChip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2.weight(.semibold))
            Text(text)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
        }
        .foregroundStyle(Color.white.opacity(0.92))
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.black.opacity(0.38))
        .clipShape(Capsule())
    }

    // MARK: - 2-Column Character Portrait Grid

    private var charactersGridSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(selectedCategory == .all
                     ? (es ? "RETRATOS DE LA ESCRITURA" : "PORTRAITS OF SCRIPTURE")
                     : selectedCategory.title(loc.language).uppercased())
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(VeritasPalette.muted)
                Spacer()
                Text("\(filteredCharacters.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(VeritasPalette.gold)
            }

            if filteredCharacters.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.badge.questionmark")
                        .font(.largeTitle)
                        .foregroundStyle(VeritasPalette.muted)
                    Text(es ? "No encontramos personajes con esa búsqueda." : "No Bible characters match that search.")
                        .font(.subheadline)
                        .foregroundStyle(VeritasPalette.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 36)
            } else {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: hSizeClass == .regular ? 3 : 2),
                    spacing: 12
                ) {
                    ForEach(filteredCharacters) { character in
                        characterGridCard(character)
                    }
                }
            }
        }
    }

    private func characterGridCard(_ c: BibleCharacterProfile) -> some View {
        let completed = store.completedCount(for: c.id)
        let total = max(c.studyDays.count, 1)
        let isCautionary = c.category == .cautionary

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            store.markVisited(c.id)
            selectedCharacter = c
        } label: {
            VeritasPhotoCard(
                photo: c.photo,
                watermarkIcon: c.icon,
                watermarkSize: 58,
                cornerRadius: 20,
                warmColor: !isCautionary,
                veilTopOpacity: 0.28,
                veilBottomOpacity: 0.88
            ) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(c.testament == "OT" ? (es ? "AT" : "OT") : (es ? "NT" : "NT"))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(isCautionary ? VeritasPalette.terracotta.opacity(0.85) : Color.black.opacity(0.45))
                            .clipShape(Capsule())
                        Spacer()
                        Text(c.originalName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(hex: "#F2D59B"))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 26)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(c.name(loc.language))
                            .font(.system(size: 18, weight: .bold, design: .serif))
                            .foregroundStyle(Color.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        Text(c.title(loc.language))
                            .font(.caption2)
                            .foregroundStyle(Color.white.opacity(0.82))
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }

                    HStack(spacing: 6) {
                        Text(es ? "\(total) días" : "\(total) days")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Color(hex: "#E8CA8C"))
                        if completed > 0 {
                            Text("· \(completed)/\(total)")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(Color.white)
                        }
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color(hex: "#E8CA8C"))
                    }
                    .padding(.top, 2)
                }
                .padding(14)
                .frame(minHeight: 184, alignment: .topLeading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("character_card_\(c.id)")
    }

    // MARK: - Complete 66-Book Authorship Atlas

    private var bookAuthorshipAtlasSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(es ? "AUTORES DE LOS 66 LIBROS DE LA BIBLIA" : "AUTHORS OF ALL 66 BIBLE BOOKS")
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(VeritasPalette.gold)
                Text(es
                     ? "Explora quién escribió cada libro del Antiguo y Nuevo Testamento, su idioma original y abre el estudio del autor o el libro con un toque."
                     : "Explore who wrote every book of the Old and New Testaments, its original language, and jump straight into the author's character study or Chapter 1.")
                    .font(.caption)
                    .foregroundStyle(VeritasPalette.muted)
            }

            LazyVStack(spacing: 10) {
                ForEach(filtered66Books) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(item.bookName(loc.language))
                                        .font(.system(size: 17, weight: .bold, design: .serif))
                                        .foregroundStyle(VeritasPalette.foreground)
                                    Text(item.testament == "OT" ? (es ? "AT" : "OT") : "NT")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(VeritasPalette.gold)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(VeritasPalette.gold.opacity(0.14))
                                        .clipShape(Capsule())
                                }
                                Text("\(es ? "Autor" : "Author"): \(item.author(loc.language))")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.foreground.opacity(0.88))
                                Text("\(item.originalLanguage) · \(item.era)")
                                    .font(.caption2)
                                    .foregroundStyle(VeritasPalette.muted)
                            }
                            Spacer()
                        }

                        Text(item.theme(loc.language))
                            .font(.caption)
                            .foregroundStyle(VeritasPalette.muted)

                        HStack(spacing: 8) {
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                router.openPassage(book: item.bookNameEN, chapter: 1, verse: 1)
                            } label: {
                                Label(es ? "Leer Libro" : "Read Book", systemImage: "book.fill")
                                    .font(.caption2.weight(.semibold))
                                    .veritasCleanPill(prominent: false, horizontalPadding: 11, verticalPadding: 6)
                            }
                            .buttonStyle(.plain)

                            if let charId = item.characterId, let authorProfile = BibleCharactersCatalog.character(byId: charId) {
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    store.markVisited(authorProfile.id)
                                    selectedCharacter = authorProfile
                                } label: {
                                    Label(es ? "Estudiar a \(authorProfile.name(loc.language))" : "Study \(authorProfile.name(loc.language))", systemImage: "person.fill")
                                        .font(.caption2.weight(.semibold))
                                        .veritasCleanPill(prominent: true, horizontalPadding: 11, verticalPadding: 6)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(14)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                }
            }
        }
    }
}

// MARK: - Character Study Detail Page (5 Semantic Study Tabs + MapKit + Metal CTAs)

struct BibleCharacterDetailView: View {
    let character: BibleCharacterProfile

    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var hSizeClass
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var store = CharacterStudyStore.shared

    enum DetailTab: String, CaseIterable, Identifiable {
        case walk
        case plan
        case victoriesStruggles
        case languagesRefs
        case map

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .walk: return "heart.text.square.fill"
            case .plan: return "checklist"
            case .victoriesStruggles: return "scale.3d"
            case .languagesRefs: return "character.book.closed.fill"
            case .map: return "map.fill"
            }
        }
        func title(_ lang: AppLanguage) -> String {
            let es = lang == .es
            switch self {
            case .walk: return es ? "Caminar y Vida" : "Walk & Story"
            case .plan: return es ? "Plan de Estudio" : "Study Plan"
            case .victoriesStruggles: return es ? "Victorias y Luchas" : "Victories & Struggles"
            case .languagesRefs: return es ? "Hebreo / Griego" : "Hebrew & Greek"
            case .map: return es ? "Mapa Bíblico" : "Biblical Map"
            }
        }
    }

    @State private var activeTab: DetailTab = .walk
    @State private var selectedStopId: String? = nil
    @State private var mapCamera: MapCameraPosition = .automatic

    private var es: Bool { loc.language == .es }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                heroHeaderCard
                detailTabStrip

                switch activeTab {
                case .walk:
                    walkAndStorySection
                case .plan:
                    characterStudyPlanSection
                case .victoriesStruggles:
                    victoriesAndStrugglesSection
                case .languagesRefs:
                    hebrewGreekAndCrossRefsSection
                case .map:
                    biblicalGeographyMapSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 134)
            .frame(maxWidth: hSizeClass == .regular ? 860 : .infinity)
            .frame(maxWidth: .infinity)
        }
        .veritasHideScrollEdgeEffects()
        .background(VeritasPalette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            store.markVisited(character.id)
            if let firstStop = character.mapStops.first {
                selectedStopId = firstStop.id
                mapCamera = cameraPosition(for: character.mapStops)
            }
        }
    }

    // MARK: - Full-Bleed Editorial Hero with GPU Metal CTA

    private var heroHeaderCard: some View {
        let done = store.completedCount(for: character.id)
        let total = character.studyDays.count
        let saved = store.isSaved(character.id)

        return VeritasPhotoCard(
            photo: character.photo,
            watermarkIcon: character.icon,
            watermarkSize: 96,
            cornerRadius: 24,
            warmColor: character.category != .cautionary,
            veilTopOpacity: 0.30,
            veilBottomOpacity: 0.88
        ) {
            VStack(alignment: .leading, spacing: 14) {
                // Top Nav Controls inside Hero
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color.white)
                            .frame(width: 38, height: 38)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("character_detail_back")

                    Spacer()

                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        store.toggleSaved(character.id)
                    } label: {
                        Image(systemName: saved ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(saved ? Color(hex: "#F2D59B") : Color.white)
                            .frame(width: 38, height: 38)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }

                // Original Script Etymology Pill
                HStack(spacing: 8) {
                    Text(character.originalName)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color(hex: "#F2D59B"))
                    Text("(\(character.transliteration) · \(character.strongs))")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.white.opacity(0.86))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.44))
                .clipShape(Capsule())

                VStack(alignment: .leading, spacing: 4) {
                    Text(character.name(loc.language))
                        .font(.system(size: 32, weight: .bold, design: .serif))
                        .foregroundStyle(Color.white)
                    Text(character.title(loc.language))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Text("\(character.era(loc.language)) · \"\(character.nameMeaning(loc.language))\"")
                        .font(.caption)
                        .foregroundStyle(Color(hex: "#E8CA8C"))
                }

                // Metal Animated Primary Study CTA
                VeritasMetalCTAButton(
                    title: done == 0
                        ? (es ? "Iniciar Plan de \(total) Días" : "Begin \(total)-Day Character Plan")
                        : (done >= total
                           ? (es ? "Repasar Plan Completo (\(total)/\(total))" : "Review Full Plan (\(total)/\(total))")
                           : (es ? "Continuar Día \(min(done + 1, total)) de \(total)" : "Continue Day \(min(done + 1, total)) of \(total)")),
                    icon: "book.pages.fill",
                    prominent: true,
                    cornerRadius: 16,
                    accessibilityId: "character_detail_start_plan_cta"
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) { activeTab = .plan }
                }
            }
            .padding(18)
        }
    }

    // MARK: - Semantic Study Tab Strip

    private var detailTabStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(DetailTab.allCases) { tab in
                    let active = activeTab == tab
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.easeInOut(duration: 0.18)) { activeTab = tab }
                    } label: {
                        Label(tab.title(loc.language), systemImage: tab.icon)
                            .font(.caption.weight(.semibold))
                            .veritasCleanPill(prominent: active, horizontalPadding: 13, verticalPadding: 9)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("char_detail_tab_\(tab.rawValue)")
                }
            }
            .padding(.vertical, 2)
        }
    }

    // MARK: - Tab 1: Walk with the Heavenly Father & Story

    private var walkAndStorySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Defining Key Verse Card (Tappable -> Bible Reader with Verse Spotlight!)
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                router.openVerseRef(character.keyVerseRef)
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label(es ? "VERSÍCULO CLAVE" : "DEFINING SCRIPTURE", systemImage: "text.quote")
                            .font(.caption2.weight(.bold))
                            .tracking(1.4)
                            .foregroundStyle(VeritasPalette.gold)
                        Spacer()
                        Label(es ? "Abrir en Biblia" : "Read in Bible", systemImage: "arrow.up.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(VeritasPalette.gold)
                    }

                    Text("“\(character.keyVerseText(loc.language))”")
                        .font(.system(size: 17, design: .serif).italic())
                        .foregroundStyle(VeritasPalette.foreground)
                        .lineSpacing(4)
                        .multilineTextAlignment(.leading)

                    Text("— \(character.keyVerseRef)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(VeritasPalette.gold)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(VeritasPalette.card)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(VeritasGoldPulseOverlay(cornerRadius: 20, intensity: 0.65))
            }
            .buttonStyle(.plain)

            // Walk with the Heavenly Father Essay
            VStack(alignment: .leading, spacing: 10) {
                Label(
                    character.category == .cautionary
                        ? (es ? "ADVERTENCIA PARA NUESTRO CAMINAR CON EL PADRE" : "WARNING FOR OUR WALK WITH THE FATHER")
                        : (es ? "SU CAMINAR CON EL PADRE CELESTIAL" : "WALK WITH THE HEAVENLY FATHER"),
                    systemImage: character.category == .cautionary ? "exclamationmark.triangle.fill" : "flame.fill"
                )
                .font(.caption.weight(.bold))
                .tracking(1.1)
                .foregroundStyle(character.category == .cautionary ? VeritasPalette.terracotta : VeritasPalette.gold)

                Text(character.walkWithFather(loc.language))
                    .font(.system(size: 15.5, design: .serif))
                    .foregroundStyle(VeritasPalette.foreground)
                    .lineSpacing(5)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

            // Books Written by This Character (if applicable)
            if let books = character.authoredBooks(loc.language), !books.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label(es ? "LIBROS ESCRITOS EN LA BIBLIA" : "BIBLE BOOKS AUTHORED", systemImage: "books.vertical.fill")
                        .font(.caption.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(VeritasPalette.gold)
                    Text(books)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(VeritasPalette.foreground)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(VeritasPalette.card)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
            }

            // Ask Veritas Guide Metal CTA
            VeritasMetalCTAButton(
                title: es ? "Preguntar a Guía Veritas sobre \(character.name(loc.language))" : "Explore \(character.name(loc.language)) with Veritas Guide",
                subtitle: es ? "Estudio profundo, contexto histórico y aplicación" : "Deep theological Q&A, historical context & life application",
                icon: "sparkles",
                prominent: false,
                cornerRadius: 16
            ) {
                router.assistantInitialAgent = "theology_helper"
                router.showAssistant = true
            }
        }
    }

    // MARK: - Tab 2: Multi-Day Character Study Plan

    private var characterStudyPlanSection: some View {
        let completed = store.completedCount(for: character.id)
        let total = max(character.studyDays.count, 1)
        let progress = Double(completed) / Double(total)

        return VStack(alignment: .leading, spacing: 14) {
            // Calm Editorial Progress Header (Zero Gamification)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(es ? "PLAN DE ESTUDIO POR PERSONAJE" : "CHARACTER STUDY PLAN")
                        .font(.caption.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(VeritasPalette.gold)
                    Spacer()
                    Text("\(completed) / \(total) \(es ? "días" : "days")")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(VeritasPalette.foreground)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(VeritasPalette.surface)
                        Capsule()
                            .fill(VeritasPalette.gold)
                            .frame(width: max(8, geo.size.width * progress))
                    }
                }
                .frame(height: 6)
            }
            .padding(16)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

            ForEach(character.studyDays) { day in
                let isDone = store.isDayCompleted(day.day, for: character.id)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 12) {
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            store.toggleDay(day.day, for: character.id)
                        } label: {
                            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(isDone ? VeritasPalette.gold : VeritasPalette.muted)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("char_day_toggle_\(day.day)")

                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(es ? "DÍA" : "DAY") \(day.day)")
                                .font(.caption2.weight(.bold))
                                .tracking(1.2)
                                .foregroundStyle(VeritasPalette.gold)
                            Text(day.title(loc.language))
                                .font(.system(size: 17, weight: .bold, design: .serif))
                                .foregroundStyle(VeritasPalette.foreground)
                        }
                        Spacer()
                    }

                    Text(day.focus(loc.language))
                        .font(.subheadline)
                        .foregroundStyle(VeritasPalette.foreground.opacity(0.9))
                        .lineSpacing(3)

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "bubble.left.and.text.bubble.right.fill")
                            .font(.caption)
                            .foregroundStyle(VeritasPalette.sage)
                            .padding(.top, 2)
                        Text(day.reflection(loc.language))
                            .font(.caption.italic())
                            .foregroundStyle(VeritasPalette.muted)
                            .lineSpacing(3)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(VeritasPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    HStack(spacing: 10) {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            router.openVerseRef(day.scriptureRef)
                        } label: {
                            Label(day.scriptureRef, systemImage: "book.fill")
                                .font(.caption.weight(.semibold))
                                .veritasCleanPill(prominent: true, horizontalPadding: 13, verticalPadding: 8)
                        }
                        .buttonStyle(.plain)

                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            store.toggleDay(day.day, for: character.id)
                        } label: {
                            Text(isDone ? (es ? "Completado ✓" : "Completed ✓") : (es ? "Marcar Día" : "Mark Studied"))
                                .font(.caption.weight(.semibold))
                                .veritasCleanPill(prominent: false, horizontalPadding: 13, verticalPadding: 8)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .background(VeritasPalette.card)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(isDone ? VeritasPalette.gold.opacity(0.55) : VeritasPalette.hairline, lineWidth: 1)
                )
            }
        }
    }

    // MARK: - Tab 3: Achievements, Victories & Struggles

    private var victoriesAndStrugglesSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                Label(es ? "LOGROS Y VICTORIAS DE FE" : "ACHIEVEMENTS & VICTORIES", systemImage: "crown.fill")
                    .font(.caption.weight(.bold))
                    .tracking(1.3)
                    .foregroundStyle(VeritasPalette.gold)

                ForEach(character.achievements) { item in
                    milestoneCard(item, accent: VeritasPalette.gold, icon: "checkmark.seal.fill")
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Label(es ? "LUCHAS, BATALLAS Y LECCIONES" : "STRUGGLES, BATTLES & LESSONS", systemImage: "flame.fill")
                    .font(.caption.weight(.bold))
                    .tracking(1.3)
                    .foregroundStyle(VeritasPalette.terracotta)

                ForEach(character.struggles) { item in
                    milestoneCard(item, accent: VeritasPalette.terracotta, icon: "bolt.heart.fill")
                }
            }
        }
    }

    private func milestoneCard(_ item: CharacterMilestone, accent: Color, icon: String) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            router.openVerseRef(item.scriptureRef)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: icon)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(accent)
                        .frame(width: 34, height: 34)
                        .background(accent.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title(loc.language))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(VeritasPalette.foreground)
                            .multilineTextAlignment(.leading)
                        Text(item.detail(loc.language))
                            .font(.caption)
                            .foregroundStyle(VeritasPalette.muted)
                            .lineSpacing(3)
                            .multilineTextAlignment(.leading)
                    }
                }
                HStack {
                    Spacer()
                    Label(item.scriptureRef, systemImage: "book.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(accent)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Tab 4: Hebrew & Greek Deep Study + Cross-References

    private var hebrewGreekAndCrossRefsSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Original Name Etymology Card
            VStack(alignment: .leading, spacing: 8) {
                Text(es ? "ETIMOLOGÍA DEL NOMBRE ORIGINAL" : "ORIGINAL NAME ETYMOLOGY")
                    .font(.caption2.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(VeritasPalette.gold)

                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(character.originalName)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(VeritasPalette.foreground)
                    Text(character.transliteration)
                        .font(.headline.italic())
                        .foregroundStyle(VeritasPalette.gold)
                    Spacer()
                    Text(character.strongs)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(VeritasPalette.gold)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(VeritasPalette.gold.opacity(0.15))
                        .clipShape(Capsule())
                }

                Text("\(es ? "Significado" : "Meaning"): \(character.nameMeaning(loc.language))")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(VeritasPalette.foreground.opacity(0.9))
            }
            .padding(16)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(VeritasGoldPulseOverlay(cornerRadius: 20, intensity: 0.65))

            // Thematic Word Studies
            VStack(alignment: .leading, spacing: 10) {
                Label(es ? "ESTUDIO EN HEBREO, ARAMEO Y GRIEGO" : "HEBREW, ARAMAIC & GREEK WORD STUDIES", systemImage: "character.book.closed.fill")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(VeritasPalette.gold)

                ForEach(character.wordStudies) { w in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(w.original)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(VeritasPalette.foreground)
                            Text(w.transliteration)
                                .font(.subheadline.weight(.semibold).italic())
                                .foregroundStyle(VeritasPalette.gold)
                            Spacer()
                            Text("\(w.languageTag) · \(w.strongs)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(VeritasPalette.muted)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(VeritasPalette.surface)
                                .clipShape(Capsule())
                        }
                        Text(w.meaning(loc.language))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(VeritasPalette.foreground)
                        Text(w.insight(loc.language))
                            .font(.caption)
                            .foregroundStyle(VeritasPalette.muted)
                            .lineSpacing(3)
                    }
                    .padding(15)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                }
            }

            // Cross-References Web (OT <-> NT)
            VStack(alignment: .leading, spacing: 10) {
                Label(es ? "RED DE REFERENCIAS CRUZADAS" : "SCRIPTURE CROSS-REFERENCE WEB", systemImage: "point.3.connected.trianglepath.dotted")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(VeritasPalette.sage)

                ForEach(character.crossReferences) { cr in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                router.openVerseRef(cr.sourceRef)
                            } label: {
                                Text(cr.sourceRef)
                                    .font(.caption.weight(.bold))
                                    .veritasCleanPill(prominent: false, horizontalPadding: 11, verticalPadding: 6)
                            }
                            .buttonStyle(.plain)

                            Image(systemName: "arrow.left.arrow.right")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(VeritasPalette.gold)

                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                router.openVerseRef(cr.targetRef)
                            } label: {
                                Text(cr.targetRef)
                                    .font(.caption.weight(.bold))
                                    .veritasCleanPill(prominent: true, horizontalPadding: 11, verticalPadding: 6)
                            }
                            .buttonStyle(.plain)
                        }

                        Text(cr.theme(loc.language))
                            .font(.caption)
                            .foregroundStyle(VeritasPalette.muted)
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                }
            }
        }
    }

    // MARK: - Tab 5: Interactive Biblical Geography Map (Apple MapKit)

    private var biblicalGeographyMapSection: some View {
        let stops = character.mapStops

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Label(es ? "GEOGRAFÍA BÍBLICA DEL RECORRIDO" : "BIBLICAL GEOGRAPHY JOURNEY", systemImage: "map.fill")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(VeritasPalette.gold)
                Text(es
                     ? "Toca cualquier punto dorado en el mapa o en la ruta inferior para explorar dónde ocurrió cada momento y abrir su pasaje."
                     : "Tap any golden pin on the map or journey stop below to explore where each event happened and open its Scripture.")
                    .font(.caption)
                    .foregroundStyle(VeritasPalette.muted)
            }

            Map(position: $mapCamera) {
                if stops.count > 1 {
                    MapPolyline(coordinates: stops.map(\.coordinate))
                        .stroke(Color(hex: "#D5A85C"), style: StrokeStyle(lineWidth: 2.8, dash: [6, 5]))
                }
                ForEach(stops) { stop in
                    let selected = selectedStopId == stop.id
                    Annotation("", coordinate: stop.coordinate, anchor: .center) {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            focusStop(stop)
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(selected ? VeritasPalette.gold : Color(hex: "#1C150C"))
                                    .frame(width: selected ? 32 : 26, height: selected ? 32 : 26)
                                    .overlay(
                                        Circle().stroke(Color(hex: "#F2D59B"), lineWidth: selected ? 2.5 : 1.5)
                                    )
                                    .shadow(color: VeritasPalette.gold.opacity(0.65), radius: selected ? 8 : 3)
                                Text("\(stop.order)")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(selected ? Color.black : Color(hex: "#F2D59B"))
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .annotationTitles(.hidden)
                }
            }
            .mapStyle(.hybrid(elevation: .realistic))
            .frame(height: hSizeClass == .regular ? 360 : 270)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(VeritasGoldPulseOverlay(cornerRadius: 22, intensity: 0.7))

            // Interactive Journey Stops List
            VStack(spacing: 10) {
                ForEach(stops) { stop in
                    let active = selectedStopId == stop.id
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .center, spacing: 10) {
                            Text("\(stop.order)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(active ? Color.black : VeritasPalette.gold)
                                .frame(width: 26, height: 26)
                                .background(active ? VeritasPalette.gold : VeritasPalette.gold.opacity(0.16))
                                .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(stop.name(loc.language))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(VeritasPalette.foreground)
                                Text(stop.region)
                                    .font(.caption2)
                                    .foregroundStyle(VeritasPalette.muted)
                            }
                            Spacer()

                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                router.openVerseRef(stop.scriptureRef)
                            } label: {
                                Label(stop.scriptureRef, systemImage: "book.fill")
                                    .font(.caption2.weight(.semibold))
                                    .veritasCleanPill(prominent: active, horizontalPadding: 10, verticalPadding: 6)
                            }
                            .buttonStyle(.plain)
                        }

                        Text(stop.event(loc.language))
                            .font(.caption)
                            .foregroundStyle(VeritasPalette.muted)
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(active ? VeritasPalette.gold.opacity(0.7) : VeritasPalette.hairline, lineWidth: 1)
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        focusStop(stop)
                    }
                }
            }
        }
    }

    private func focusStop(_ stop: CharacterMapStop) {
        selectedStopId = stop.id
        withAnimation(.easeInOut(duration: 0.45)) {
            mapCamera = .region(
                MKCoordinateRegion(
                    center: stop.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 1.4, longitudeDelta: 1.4)
                )
            )
        }
    }

    private func cameraPosition(for stops: [CharacterMapStop]) -> MapCameraPosition {
        guard !stops.isEmpty else { return .automatic }
        if stops.count == 1, let only = stops.first {
            return .region(MKCoordinateRegion(center: only.coordinate, span: MKCoordinateSpan(latitudeDelta: 2.2, longitudeDelta: 2.2)))
        }
        let lats = stops.map(\.latitude)
        let lons = stops.map(\.longitude)
        let minLat = lats.min() ?? 31.7, maxLat = lats.max() ?? 31.8
        let minLon = lons.min() ?? 35.2, maxLon = lons.max() ?? 35.3
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2)
        let span = MKCoordinateSpan(
            latitudeDelta: max(0.62, (maxLat - minLat) * 1.65),
            longitudeDelta: max(0.62, (maxLon - minLon) * 1.65)
        )
        return .region(MKCoordinateRegion(center: center, span: span))
    }
}
