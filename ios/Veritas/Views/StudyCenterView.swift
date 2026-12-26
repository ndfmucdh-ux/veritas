import SwiftUI

private enum StudyTab: String, CaseIterable, Identifiable {
    case analysis
    case hebrewGreek
    case commentary
    case sideBySide
    case templates
    case memorize
    case flashcards
    case notes

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .analysis: return "book.pages"
        case .hebrewGreek: return "character.book.closed"
        case .commentary: return "text.magnifyingglass"
        case .sideBySide: return "rectangle.split.2x1"
        case .templates: return "doc.text"
        case .memorize: return "brain.head.profile"
        case .flashcards: return "rectangle.stack"
        case .notes: return "note.text"
        }
    }

    var titleKey: String {
        switch self {
        case .analysis: return "tabAnalysis"
        case .hebrewGreek: return "hebrewGreek"
        case .commentary: return "tabCommentary"
        case .sideBySide: return "tabSideBySide"
        case .templates: return "tabTemplates"
        case .memorize: return "tabMemorize"
        case .flashcards: return "tabFlashcards"
        case .notes: return "tabMyNotes"
        }
    }
}

private struct TheologicalBookGroup: Identifiable {
    let id: String
    let nameEN: String
    let nameES: String
    let bookNums: ClosedRange<Int>

    func title(_ lang: AppLanguage) -> String {
        lang == .es ? nameES : nameEN
    }
}

/// Complete native rebuild of Veritas's original Study Center (StudyCenter.jsx + Study.jsx):
/// 1) Theological Book Analysis & Explain Passage
/// 2) Scholarly Commentary, Cross-References, Topical Index & Bible Dictionary
/// 3) Side-by-Side Translation Split View (158+ Bible versions)
/// 4) Study Note Templates (SOAP, Inductive, Sermon, Character)
/// 5) Progressive Word-Hiding Memorize Mode
/// 6) Interactive Flip Flashcards
/// 7) Full Openable/Editable Study Notes Archive
struct StudyCenterView: View {
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var translationStore = TranslationStore.shared

    @State private var activeTab: StudyTab = .analysis

    // 1. Book Analysis State
    @State private var selectedBook: String = "John"
    @State private var selectedChapter: Int = 1
    @State private var expandedGroupId: String? = "Gospels"
    @State private var depth: String = "overview" // overview | in_depth | scholarly
    @State private var outline: BibleOutlineData? = nil
    @State private var loadingOutline: Bool = false
    @State private var explainQuery: String = ""
    @State private var explainResult: String? = nil
    @State private var loadingExplain: Bool = false

    // 2. Commentary / Cross-Refs / Topical / Dictionary State
    @State private var researchMode: String = "commentary" // commentary | crossRefs | topical | dictionary
    @State private var researchQuery: String = ""
    @State private var researchOutput: String? = nil
    @State private var loadingResearch: Bool = false
    @State private var selectedTopic: String? = nil

    // 3. Side-by-Side Split Translation State
    @State private var leftTranslation: String = "KJV"
    @State private var rightTranslation: String = "NVI"
    @State private var leftVerses: [BibleVerse] = []
    @State private var rightVerses: [BibleVerse] = []
    @State private var loadingSplit: Bool = false

    // 4. Memorize Mode State
    @State private var memorizeRef: String = "John 3:16"
    @State private var memorizeText: String = "For God so loved the world, that he gave his only begotten Son, that whosoever believeth in him should not perish, but have everlasting life."
    @State private var hideLevel: Int = 1 // 0=0%, 1=25%, 2=50%, 3=75%, 4=100%
    @State private var revealedIndices: Set<Int> = []

    // 5. Study Notes & Flashcards State
    @State private var studyNotes: [StudyNote] = []
    @State private var flashcards: [FlashcardItem] = []
    @State private var flippedCardIDs: Set<String> = []
    @State private var showNewNote: Bool = false
    @State private var noteTitle: String = ""
    @State private var noteContent: String = ""
    @State private var noteTopic: String = "theology"
    @State private var noteVerses: String = ""

    private let bookGroups: [TheologicalBookGroup] = [
        TheologicalBookGroup(id: "Pentateuch", nameEN: "Law (Pentateuch)", nameES: "Ley (Pentateuco)", bookNums: 1...5),
        TheologicalBookGroup(id: "Historical", nameEN: "Historical Books", nameES: "Libros Históricos", bookNums: 6...17),
        TheologicalBookGroup(id: "Wisdom", nameEN: "Poetry & Wisdom", nameES: "Poesía y Sabiduría", bookNums: 18...22),
        TheologicalBookGroup(id: "MajorProphets", nameEN: "Major Prophets", nameES: "Profetas Mayores", bookNums: 23...27),
        TheologicalBookGroup(id: "MinorProphets", nameEN: "Minor Prophets", nameES: "Profetas Menores", bookNums: 28...39),
        TheologicalBookGroup(id: "Gospels", nameEN: "The Gospels", nameES: "Los Evangelios", bookNums: 40...43),
        TheologicalBookGroup(id: "ActsEpistles", nameEN: "Acts & Epistles", nameES: "Hechos y Epístolas", bookNums: 44...65),
        TheologicalBookGroup(id: "Revelation", nameEN: "Revelation", nameES: "Apocalipsis", bookNums: 66...66)
    ]

    private var topicalTags: [String] {
        if loc.language == .es {
            return ["fe", "amor", "oración", "esperanza", "salvación", "gracia", "perdón", "sabiduría", "fortaleza", "no temas", "familia", "matrimonio", "sanidad", "Espíritu Santo", "Jesús", "vida eterna", "adoración", "servicio"]
        }
        return ["faith", "love", "prayer", "hope", "salvation", "grace", "forgiveness", "wisdom", "strength", "fear not", "family", "marriage", "healing", "Holy Spirit", "Jesus", "eternal life", "worship", "service"]
    }

    private var currentBookObj: BibleBook {
        BibleCatalog.book(named: selectedBook)
    }

    var body: some View {
        VeritasPullToRefreshScrollView(showsIndicators: false) {
            await loadStudyData()
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                // Contemporary Warm Pill Tab Strip (Always visible right below header!)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(StudyTab.allCases) { tab in
                            let active = activeTab == tab
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                withAnimation(.easeInOut(duration: 0.16)) { activeTab = tab }
                                if tab == .sideBySide && leftVerses.isEmpty {
                                    Task { await loadSplitTranslations() }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: tab.icon).font(.caption)
                                    Text(tab == .hebrewGreek ? (loc.language == .es ? "Hebreo y Griego" : "Hebrew & Greek") : loc.s(tab.titleKey))
                                        .font(.caption.weight(.semibold))
                                        .underline(false)
                                    if tab == .notes && !studyNotes.isEmpty {
                                        Text("\(studyNotes.count)")
                                            .font(.caption2.weight(.bold))
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 1)
                                            .background(active ? VeritasPalette.activePillFg.opacity(0.18) : VeritasPalette.gold.opacity(0.2))
                                            .clipShape(Capsule())
                                    }
                                }
                                .veritasCleanPill(prominent: active, horizontalPadding: 14, verticalPadding: 9)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }

                switch activeTab {
                case .analysis: analysisSection
                case .hebrewGreek: HebrewGreekLexiconInlineView(initialVerseRef: "\(currentBookObj.localizedName(loc.language)) \(selectedChapter):1")
                case .commentary: commentarySection
                case .sideBySide: sideBySideSection
                case .templates: templatesSection
                case .memorize: memorizeSection
                case .flashcards: flashcardsSection
                case .notes: studyNotesSection
                }
            }
            .padding(16)
            .padding(.bottom, 134)
        }
        .veritasHideScrollEdgeEffects()
        .background(VeritasPalette.background.ignoresSafeArea())
        .navigationTitle(loc.s("studyCenter"))
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showNewNote) { newStudyNoteSheet }
        .task(id: auth.user?.id ?? "guest") {
            if memorizeText.isEmpty, let first = loc.featuredVerses.first {
                memorizeRef = first.ref
                memorizeText = first.text
            }
            leftTranslation = router.readerTranslation
            rightTranslation = loc.language == .es ? "KJV" : "RVR1960"
            studyNotes = []
            flashcards = []
            await loadStudyData()
        }
    }

    // MARK: - 1. Book Analysis Tab (Exact Theological Groups + Depth + Explain This Passage)

    private var analysisSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(loc.s("studySub"))
                .font(.caption)
                .foregroundStyle(VeritasPalette.muted)

            // Theological Book Groups Accordion
            VStack(alignment: .leading, spacing: 10) {
                Text(loc.s("booksOfBible"))
                    .font(.caption2.weight(.bold))
                    .tracking(1.3)
                    .foregroundStyle(VeritasPalette.muted)

                ForEach(bookGroups) { group in
                    let isExpanded = expandedGroupId == group.id
                    let groupBooks = BibleCatalog.books.filter { group.bookNums.contains($0.num) }

                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                expandedGroupId = isExpanded ? nil : group.id
                            }
                        } label: {
                            HStack {
                                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(isExpanded ? VeritasPalette.gold : VeritasPalette.muted)
                                    .frame(width: 16)
                                Text(group.title(loc.language))
                                    .font(.system(size: 16, weight: .semibold, design: .serif))
                                    .foregroundStyle(VeritasPalette.foreground)
                                Spacer()
                                Text("\(groupBooks.count)")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.muted)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(isExpanded ? VeritasPalette.gold.opacity(0.12) : VeritasPalette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(isExpanded ? VeritasPalette.gold.opacity(0.4) : Color.clear, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        if isExpanded {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                                ForEach(groupBooks) { b in
                                    let isSelected = selectedBook == b.name
                                    Button {
                                        selectedBook = b.name
                                        selectedChapter = 1
                                        outline = nil
                                    } label: {
                                        Text(b.localizedName(loc.language))
                                            .font(.system(size: 12, weight: .semibold, design: .serif))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                            .padding(.vertical, 10)
                                            .padding(.horizontal, 6)
                                            .frame(maxWidth: .infinity)
                                            .background(isSelected ? VeritasPalette.gold : VeritasPalette.surface)
                                            .foregroundStyle(isSelected ? Color.black : VeritasPalette.foreground)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(isSelected ? Color.clear : VeritasPalette.hairline, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.leading, 4)
                        }
                    }
                }
            }
            .padding(14)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

            // Chapter + Study Depth + Generate Outline
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(currentBookObj.localizedName(loc.language))
                            .font(.system(size: 20, weight: .semibold, design: .serif))
                            .foregroundStyle(VeritasPalette.foreground)
                        Text("\(loc.s("chapters").capitalized): 1–\(currentBookObj.chapters)")
                            .font(.caption)
                            .foregroundStyle(VeritasPalette.muted)
                    }
                    Spacer()
                    Stepper("Ch. \(selectedChapter)", value: $selectedChapter, in: 1...currentBookObj.chapters)
                        .fixedSize()
                }

                Picker("Depth", selection: $depth) {
                    Text(loc.s("overview")).tag("overview")
                    Text(loc.s("inDepth")).tag("in_depth")
                    Text(loc.s("scholarly")).tag("scholarly")
                }
                .pickerStyle(.segmented)

                HStack(spacing: 10) {
                    Button {
                        Task { await generateOutline() }
                    } label: {
                        HStack {
                            if loadingOutline { ProgressView().tint(.black) }
                            else { Image(systemName: "sparkles") }
                            Text(loc.s("generateOutline"))
                                .font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(VeritasPalette.gold)
                        .foregroundStyle(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .disabled(loadingOutline)

                    Button {
                        router.openPassage(book: selectedBook, chapter: selectedChapter)
                    } label: {
                        Image(systemName: "book.open")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 46, height: 44)
                            .background(VeritasPalette.surface)
                            .foregroundStyle(VeritasPalette.gold)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
            .padding(14)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

            // Explain This Passage Panel (from StudyCenter.jsx)
            VStack(alignment: .leading, spacing: 10) {
                Label(loc.s("explainPassage"), systemImage: "lightbulb.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(VeritasPalette.gold)

                HStack(spacing: 8) {
                    TextField(
                        loc.language == .es ? "ej. Juan 3:16, \(currentBookObj.localizedName(.es)) \(selectedChapter):1-5" : "e.g. John 3:16, \(selectedBook) \(selectedChapter):1-5",
                        text: $explainQuery
                    )
                    .padding(11)
                    .background(VeritasPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    Button {
                        Task { await explainPassage() }
                    } label: {
                        if loadingExplain {
                            ProgressView().tint(.black).frame(width: 72, height: 40)
                        } else {
                            Text(loc.s("explainBtn"))
                                .font(.caption.weight(.bold))
                                .frame(width: 76, height: 40)
                        }
                    }
                    .background(VeritasPalette.gold)
                    .foregroundStyle(Color.black)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .disabled(loadingExplain || explainQuery.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                if let explainResult {
                    Text(.init(explainResult))
                        .font(.subheadline)
                        .lineSpacing(5)
                        .foregroundStyle(VeritasPalette.foreground)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(VeritasPalette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .padding(14)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

            // Rendered AI Book Outline
            if let outline {
                VStack(alignment: .leading, spacing: 14) {
                    Text(outline.title ?? "\(currentBookObj.localizedName(loc.language)) \(selectedChapter)")
                        .font(.system(size: 22, weight: .semibold, design: .serif))
                        .foregroundStyle(VeritasPalette.foreground)

                    if let themes = outline.key_themes, !themes.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(themes, id: \.self) { t in
                                    Text(t)
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(VeritasPalette.gold.opacity(0.16))
                                        .foregroundStyle(VeritasPalette.gold)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }

                    if let summary = outline.summary {
                        Text(.init(summary))
                            .font(.subheadline)
                            .lineSpacing(5)
                            .foregroundStyle(VeritasPalette.muted)
                    }

                    if let sections = outline.sections {
                        ForEach(sections) { sec in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(sec.heading ?? sec.title ?? "")
                                        .font(.headline)
                                        .foregroundStyle(VeritasPalette.gold)
                                    Spacer()
                                    if let v = sec.verses {
                                        Text(v).font(.caption).foregroundStyle(VeritasPalette.muted)
                                    }
                                }
                                if let s = sec.summary {
                                    Text(s).font(.subheadline).lineSpacing(4).foregroundStyle(VeritasPalette.foreground)
                                }
                                if let pts = sec.points {
                                    ForEach(pts, id: \.self) { pt in
                                        Text("• \(pt)").font(.footnote).foregroundStyle(VeritasPalette.foreground)
                                    }
                                }
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(VeritasPalette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                        }
                    }

                    if let app = outline.application {
                        Text(app)
                            .font(.subheadline)
                            .foregroundStyle(VeritasPalette.sage)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(VeritasPalette.sage.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
        }
    }

    // MARK: - 2. Commentary, Cross-Refs, Topical & Bible Dictionary (Original Study.jsx)

    private var commentarySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Mode", selection: $researchMode) {
                Text(loc.language == .es ? "Comentario" : "Commentary").tag("commentary")
                Text(loc.language == .es ? "Referencias" : "Cross-Refs").tag("crossRefs")
                Text(loc.language == .es ? "Temático" : "Topical").tag("topical")
                Text(loc.language == .es ? "Diccionario" : "Dictionary").tag("dictionary")
            }
            .pickerStyle(.segmented)

            if researchMode == "topical" {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 8)], spacing: 8) {
                    ForEach(topicalTags, id: \.self) { tag in
                        let active = selectedTopic == tag
                        Button(tag.capitalized) {
                            selectedTopic = tag
                            researchQuery = tag
                            Task { await runScholarlyResearch() }
                        }
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .frame(maxWidth: .infinity)
                        .background(active ? VeritasPalette.gold : VeritasPalette.card)
                        .foregroundStyle(active ? Color.black : VeritasPalette.foreground)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(active ? Color.clear : VeritasPalette.hairline, lineWidth: 1))
                    }
                }
            } else {
                HStack(spacing: 8) {
                    TextField(
                        researchMode == "dictionary"
                            ? (loc.language == .es ? "ej. gracia, pacto, expiación" : "e.g. grace, covenant, atonement")
                            : (loc.language == .es ? "ej. Romanos 8:28 o Salmo 23:1" : "e.g. Romans 8:28 or Psalm 23:1"),
                        text: $researchQuery
                    )
                    .padding(12)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

                    Button {
                        Task { await runScholarlyResearch() }
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.subheadline.weight(.bold))
                            .frame(width: 46, height: 44)
                            .background(VeritasPalette.gold)
                            .foregroundStyle(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .disabled(loadingResearch || researchQuery.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }

            if loadingResearch {
                HStack(spacing: 10) {
                    ProgressView().tint(VeritasPalette.gold)
                    Text(loc.language == .es ? "Consultando las Escrituras..." : "Searching Scripture...")
                        .font(.subheadline)
                        .foregroundStyle(VeritasPalette.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
            } else if let researchOutput {
                Text(.init(researchOutput))
                    .font(.subheadline)
                    .lineSpacing(5)
                    .foregroundStyle(VeritasPalette.foreground)
                    .textSelection(.enabled)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
            }
        }
    }

    // MARK: - 3. Side-by-Side Translation Split View

    private var sideBySideSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Picker("Book", selection: $selectedBook) {
                    ForEach(BibleCatalog.books) { b in
                        Text(b.localizedName(loc.language)).tag(b.name)
                    }
                }
                .pickerStyle(.menu)
                .tint(VeritasPalette.gold)
                .onChange(of: selectedBook) { _, _ in
                    selectedChapter = max(1, min(selectedChapter, currentBookObj.chapters))
                }

                Stepper("Ch. \(selectedChapter)", value: $selectedChapter, in: 1...currentBookObj.chapters)
                    .fixedSize()
            }

            HStack(spacing: 10) {
                Picker("Left", selection: $leftTranslation) {
                    ForEach(translationStore.translations) { tr in
                        Text("\(tr.code) (\(tr.language))").tag(tr.code)
                    }
                }
                .pickerStyle(.menu)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
                .background(VeritasPalette.card)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                Picker("Right", selection: $rightTranslation) {
                    ForEach(translationStore.translations) { tr in
                        Text("\(tr.code) (\(tr.language))").tag(tr.code)
                    }
                }
                .pickerStyle(.menu)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
                .background(VeritasPalette.card)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                Button {
                    Task { await loadSplitTranslations() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 40, height: 38)
                        .background(VeritasPalette.gold)
                        .foregroundStyle(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }

            if loadingSplit {
                ProgressView().tint(VeritasPalette.gold).frame(maxWidth: .infinity).padding(.vertical, 40)
            } else {
                let count = max(leftVerses.count, rightVerses.count)
                ForEach(0..<count, id: \.self) { i in
                    let l = i < leftVerses.count ? leftVerses[i] : nil
                    let r = i < rightVerses.count ? rightVerses[i] : nil
                    let vNum = l?.verse ?? r?.verse ?? (i + 1)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(currentBookObj.localizedName(loc.language)) \(selectedChapter):\(vNum)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(VeritasPalette.gold)
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(leftTranslation).font(.caption2.weight(.bold)).foregroundStyle(VeritasPalette.muted)
                                Text(l?.text ?? "—")
                                    .font(.system(size: 14, design: .serif))
                                    .lineSpacing(3)
                                    .foregroundStyle(VeritasPalette.foreground)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Divider()

                            VStack(alignment: .leading, spacing: 3) {
                                Text(rightTranslation).font(.caption2.weight(.bold)).foregroundStyle(VeritasPalette.muted)
                                Text(r?.text ?? "—")
                                    .font(.system(size: 14, design: .serif))
                                    .lineSpacing(3)
                                    .foregroundStyle(VeritasPalette.foreground)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(12)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                }
            }
        }
    }

    // MARK: - 4. Study Note Templates (SOAP, Inductive, Sermon, Character)

    private var templatesSection: some View {
        let templates: [(title: String, subtitle: String, topic: String, body: String)] = loc.language == .es ? [
            ("Método SOAP", "Escritura · Observación · Aplicación · Oración", "personal_reflection",
             "S — Escritura:\n\nO — Observación (¿Qué dice el texto en su contexto?):\n\nA — Aplicación (¿Cómo vivo esta verdad hoy?):\n\nP — Oración:\n"),
            ("Estudio Inductivo", "Contexto histórico, palabras clave y teología", "exegesis",
             "1. Contexto histórico y literario:\n\n2. Palabras repetidas o clave:\n\n3. Verdad central sobre Dios:\n\n4. Respuesta práctica:\n"),
            ("Notas de Sermón", "Pasaje, puntos principales y llamado a la acción", "theology",
             "Predicador / Fecha:\nTexto base:\n\nPuntos principales:\n• \n• \n• \n\nReflexión personal:\n"),
            ("Estudio de Personaje", "Vida, fe, pruebas y legado bíblico", "theology",
             "Personaje bíblico:\nPasajes clave:\n\nFortalezas espirituales:\nPruebas y luchas:\nLección principal para mi vida:\n")
        ] : [
            ("SOAP Method", "Scripture · Observation · Application · Prayer", "personal_reflection",
             "S — Scripture:\n\nO — Observation (What stands out in context?):\n\nA — Application (How does this shape today?):\n\nP — Prayer:\n"),
            ("Inductive Study", "Historical context, key words & theology", "exegesis",
             "1. Historical & literary context:\n\n2. Repeated or key Greek/Hebrew themes:\n\n3. Core theological truth:\n\n4. Practical obedience:\n"),
            ("Sermon Notes", "Passage, main points & takeaway", "theology",
             "Speaker / Date:\nPassage:\n\nKey Points:\n• \n• \n• \n\nTakeaway for this week:\n"),
            ("Character Study", "Life, faith, struggles & legacy", "theology",
             "Biblical Figure:\nKey Passages:\n\nStrengths of Faith:\nChallenges Faced:\nCore Lesson for Today:\n")
        ]

        return VStack(alignment: .leading, spacing: 12) {
            ForEach(templates, id: \.title) { tpl in
                Button {
                    if !auth.isAuthenticated { auth.showAuthSheet = true; return }
                    noteTitle = "\(tpl.title) — \(currentBookObj.localizedName(loc.language)) \(selectedChapter)"
                    noteTopic = tpl.topic
                    noteVerses = "\(currentBookObj.localizedName(loc.language)) \(selectedChapter)"
                    noteContent = tpl.body
                    showNewNote = true
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "doc.text.fill")
                            .font(.title3)
                            .foregroundStyle(VeritasPalette.gold)
                            .frame(width: 44, height: 44)
                            .background(VeritasPalette.gold.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tpl.title)
                                .font(.system(size: 17, weight: .semibold, design: .serif))
                                .foregroundStyle(VeritasPalette.foreground)
                            Text(tpl.subtitle)
                                .font(.caption)
                                .foregroundStyle(VeritasPalette.muted)
                        }
                        Spacer()
                        Image(systemName: "plus.circle")
                            .foregroundStyle(VeritasPalette.gold)
                    }
                    .padding(14)
                    .veritasFullBleedButton(cornerRadius: 16, fill: VeritasPalette.card, intensity: 0.78)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 5. Progressive Word-Hiding Memorize Mode (MemorizeMode.jsx)

    private var memorizeSection: some View {
        let words = memorizeText.split(separator: " ").map(String.init)
        let pctLabels = ["0%", "25%", "50%", "75%", "100%"]

        return VStack(alignment: .leading, spacing: 16) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(loc.featuredVerses) { v in
                        Button(v.ref) {
                            memorizeRef = v.ref
                            memorizeText = v.text
                            revealedIndices = []
                        }
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(memorizeRef == v.ref ? VeritasPalette.gold : VeritasPalette.card)
                        .foregroundStyle(memorizeRef == v.ref ? Color.black : VeritasPalette.foreground)
                        .clipShape(Capsule())
                    }
                }
            }

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(memorizeRef)
                        .font(.system(size: 18, weight: .semibold, design: .serif))
                        .foregroundStyle(VeritasPalette.gold)
                    Spacer()
                    Text(loc.language == .es ? "Oculto: \(pctLabels[hideLevel])" : "Hidden: \(pctLabels[hideLevel])")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(VeritasPalette.muted)
                }

                // Wrapped tappable word tokens
                let displayWords = words.enumerated().map { idx, word -> String in
                    let shouldHide: Bool
                    switch hideLevel {
                    case 0: shouldHide = false
                    case 1: shouldHide = (idx % 4 == 2)
                    case 2: shouldHide = (idx % 2 == 1)
                    case 3: shouldHide = (idx % 4 != 0)
                    default: shouldHide = true
                    }
                    if shouldHide && !revealedIndices.contains(idx) {
                        return String(repeating: "_", count: max(3, min(word.count, 8)))
                    }
                    return word
                }

                Text(displayWords.joined(separator: " "))
                    .font(.system(size: 20, design: .serif))
                    .lineSpacing(8)
                    .foregroundStyle(VeritasPalette.foreground)
                    .padding(.vertical, 8)

                Picker("Difficulty", selection: $hideLevel) {
                    ForEach(0..<5, id: \.self) { lvl in
                        Text(pctLabels[lvl]).tag(lvl)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: hideLevel) { _, _ in revealedIndices = [] }

                HStack {
                    Button(loc.language == .es ? "Revelar todo" : "Reveal All") {
                        revealedIndices = Set(words.indices)
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(VeritasPalette.gold)

                    Spacer()

                    Button(loc.language == .es ? "Reiniciar" : "Reset") {
                        revealedIndices = []
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(VeritasPalette.muted)
                }
            }
            .padding(18)
            .background(VeritasPalette.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
        }
    }

    // MARK: - 6. Flashcards

    private var flashcardsSection: some View {
        let cards = flashcards.isEmpty ? loc.featuredVerses.map {
            FlashcardItem(id: $0.ref, verse_ref: $0.ref, front: $0.ref, back: $0.text, source: "curated", deck: $0.theme)
        } : flashcards

        return VStack(spacing: 12) {
            Text(loc.language == .es ? "Toca cualquier tarjeta para voltear y memorizar." : "Tap any card to flip and memorize Scripture.")
                .font(.caption)
                .foregroundStyle(VeritasPalette.muted)
            ForEach(cards) { card in
                let isFlipped = flippedCardIDs.contains(card.id)
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        if isFlipped { flippedCardIDs.remove(card.id) } else { flippedCardIDs.insert(card.id) }
                    }
                } label: {
                    VStack(spacing: 10) {
                        Text(isFlipped ? (loc.language == .es ? "ESCRITURA" : "SCRIPTURE") : (loc.language == .es ? "REFERENCIA" : "REFERENCE"))
                            .font(.caption2.weight(.bold))
                            .tracking(1.3)
                            .foregroundStyle(VeritasPalette.gold)
                        Text(isFlipped ? card.back : card.front)
                            .font(.system(size: isFlipped ? 16 : 22, weight: isFlipped ? .regular : .semibold, design: .serif))
                            .foregroundStyle(VeritasPalette.foreground)
                            .multilineTextAlignment(.center)
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, minHeight: 130)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(isFlipped ? VeritasPalette.gold.opacity(0.5) : VeritasPalette.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 7. Study Notes Archive (Openable & Editable!)

    private var studyNotesSection: some View {
        VStack(spacing: 12) {
            if !auth.isAuthenticated {
                Button(loc.s("signIn")) { auth.showAuthSheet = true }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 20).padding(.vertical, 12)
                    .background(VeritasPalette.gold).foregroundStyle(Color.black).clipShape(Capsule())
                    .frame(maxWidth: .infinity).padding(.vertical, 30)
            } else if studyNotes.isEmpty {
                VStack(spacing: 10) {
                    Text(loc.language == .es ? "Aún no tienes notas de estudio. Toca el ícono superior para crear tu primera nota." : "No study notes yet. Tap the compose icon above to create your first note.")
                        .font(.subheadline)
                        .foregroundStyle(VeritasPalette.muted)
                        .multilineTextAlignment(.center)
                    Button(loc.language == .es ? "Nueva Nota de Estudio" : "New Study Note") { showNewNote = true }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(VeritasPalette.gold).foregroundStyle(Color.black).clipShape(Capsule())
                }
                .frame(maxWidth: .infinity).padding(.vertical, 30)
            } else {
                ForEach(studyNotes) { note in
                    NavigationLink {
                        StudyNoteDetailView(
                            note: note,
                            onUpdated: { updated in
                                if let idx = studyNotes.firstIndex(where: { $0.id == updated.id }) {
                                    studyNotes[idx] = updated
                                }
                            },
                            onDeleted: { deletedId in
                                studyNotes.removeAll { $0.id == deletedId }
                            }
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(note.title)
                                    .font(.system(size: 18, weight: .semibold, design: .serif))
                                    .foregroundStyle(VeritasPalette.foreground)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Text((note.topic ?? "study").replacingOccurrences(of: "_", with: " ").capitalized)
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(VeritasPalette.surface)
                                    .foregroundStyle(VeritasPalette.gold)
                                    .clipShape(Capsule())
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(VeritasPalette.muted)
                            }
                            Text(note.content)
                                .font(.subheadline)
                                .foregroundStyle(VeritasPalette.muted)
                                .lineLimit(3)
                                .multilineTextAlignment(.leading)
                            if let verses = note.related_verses, !verses.isEmpty {
                                HStack(spacing: 6) {
                                    ForEach(verses.prefix(3), id: \.self) { v in
                                        Text(v)
                                            .font(.caption2.weight(.semibold))
                                            .padding(.horizontal, 8).padding(.vertical, 3)
                                            .background(VeritasPalette.gold.opacity(0.14))
                                            .foregroundStyle(VeritasPalette.gold)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - New Study Note Sheet

    private var newStudyNoteSheet: some View {
        NavigationStack {
            Form {
                TextField(loc.language == .es ? "Título" : "Title", text: $noteTitle)
                Picker(loc.language == .es ? "Tema" : "Topic", selection: $noteTopic) {
                    Text(loc.language == .es ? "Teología" : "Theology").tag("theology")
                    Text(loc.language == .es ? "Reflexión Personal" : "Personal Reflection").tag("personal_reflection")
                    Text(loc.language == .es ? "Exégesis" : "Exegesis").tag("exegesis")
                }
                TextField(loc.language == .es ? "Versículos relacionados (ej. Juan 3:16, Romanos 8:1)" : "Related Verses (e.g. John 3:16, Romans 8:1)", text: $noteVerses)
                TextEditor(text: $noteContent).frame(minHeight: 200)
            }
            .navigationTitle(loc.language == .es ? "Nueva Nota de Estudio" : "New Study Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showNewNote = false
                    } label: {
                        Text(loc.s("cancel"))
                            .font(.subheadline.weight(.medium))
                            .veritasCleanPill(prominent: false, horizontalPadding: 13, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            let refs = noteVerses.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                            do {
                                let created: StudyNote = try await Base44Client.shared.createEntity("StudyNote", data: [
                                    "title": noteTitle, "content": noteContent, "topic": noteTopic, "related_verses": refs
                                ])
                                studyNotes.insert(created, at: 0)
                                if let uid = auth.user?.id {
                                    await UserPersistenceActor.shared.saveEntityCache(studyNotes, name: "study_notes", userId: uid)
                                }
                                UINotificationFeedbackGenerator().notificationOccurred(.success)
                                noteTitle = ""; noteContent = ""; noteVerses = ""; showNewNote = false
                            } catch {
                                UINotificationFeedbackGenerator().notificationOccurred(.error)
                            }
                        }
                    } label: {
                        Text(loc.s("save"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                    .disabled(noteTitle.trimmingCharacters(in: .whitespaces).isEmpty || noteContent.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    // MARK: - Data & Live AI Methods

    private func loadStudyData() async {
        guard auth.isAuthenticated, let userId = auth.user?.id else {
            studyNotes = []
            flashcards = []
            return
        }
        if let cached: [StudyNote] = await UserPersistenceActor.shared.loadEntityCache(name: "study_notes", userId: userId) {
            studyNotes = cached
        }
        if let cached: [FlashcardItem] = await UserPersistenceActor.shared.loadEntityCache(name: "flashcards", userId: userId) {
            flashcards = cached
        }
        async let nTask: [StudyNote]? = try? Base44Client.shared.listEntities("StudyNote", sort: "-created_date", limit: 100)
        async let fTask: [FlashcardItem]? = try? Base44Client.shared.listEntities("Flashcard", sort: "-created_date", limit: 100)
        let (ns, fs) = await (nTask, fTask)
        guard auth.user?.id == userId else { return }
        if let ns {
            studyNotes = ns
            await UserPersistenceActor.shared.saveEntityCache(ns, name: "study_notes", userId: userId)
        }
        if let fs {
            flashcards = fs
            await UserPersistenceActor.shared.saveEntityCache(fs, name: "flashcards", userId: userId)
        }
    }

    private func generateOutline() async {
        guard auth.isAuthenticated else { auth.showAuthSheet = true; return }
        loadingOutline = true
        defer { loadingOutline = false }
        do {
            let res: BibleOutlineResponse = try await Base44Client.shared.invokeFunction("generateBibleOutline", payload: [
                "book": selectedBook, "chapter": selectedChapter, "depth": depth, "language": loc.language.rawValue
            ])
            if let o = res.outline {
                outline = o
            } else {
                outline = BibleOutlineData(title: res.title ?? "\(currentBookObj.localizedName(loc.language)) \(selectedChapter)", summary: res.summary, sections: res.sections, key_themes: res.key_themes, application: res.application)
            }
        } catch {
            let text = (try? await Base44Client.shared.invokeLLM(
                prompt: "Respond completely in \(loc.language.label). Provide a \(depth) Bible study outline for \(selectedBook) chapter \(selectedChapter). Include key themes, 3 structured sections, and practical application."
            )) ?? ""
            outline = BibleOutlineData(title: "\(currentBookObj.localizedName(loc.language)) \(selectedChapter)", summary: text, sections: nil, key_themes: nil, application: nil)
        }
    }

    private func explainPassage() async {
        let q = explainQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        loadingExplain = true
        defer { loadingExplain = false }
        if auth.isAuthenticated,
           let res = try? await Base44Client.shared.invokeLLM(
            prompt: "Respond completely in \(loc.language.label). Provide a clear, scholarly theological explanation (4-5 sentences) of \"\(q)\" from the Sacred Scriptures. Include: 1) Historical/cultural context, 2) Key theological meaning, 3) Practical application."
           ), !res.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            explainResult = res
            return
        }
        explainResult = loc.language == .es
            ? "**Contexto y Significado de \(q):** Este pasaje revela el carácter fiel del Padre y Su propósito redentor en Cristo. Léelo en su contexto inmediato (capítulo anterior y posterior) y observa qué enseña sobre quién es Dios y cómo responder con fe práctica hoy."
            : "**Context & Meaning of \(q):** This passage illuminates the Father's faithful character and redemptive purpose in Christ. Read the surrounding verses to trace the author's flow of thought, and ask how this truth invites trust and obedience today."
    }

    private func runScholarlyResearch() async {
        let q = researchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        loadingResearch = true
        researchOutput = nil
        defer { loadingResearch = false }

        let prompt: String
        switch researchMode {
        case "crossRefs":
            prompt = "Respond completely in \(loc.language.label). List 8 important Biblical cross-references for \"\(q)\". For each, provide the reference in bold and a clear one-sentence theological connection."
        case "topical":
            prompt = "Respond completely in \(loc.language.label). Present 6 foundational Scripture passages about \"\(q)\". For each, include the reference in bold, the verse text, and a brief pastoral insight."
        case "dictionary":
            prompt = "Respond completely in \(loc.language.label). Provide a Biblical dictionary entry for \"\(q)\": clear definition, Greek/Hebrew root words and meaning, Biblical usage, and 4 key verse references."
        default:
            prompt = "Respond completely in \(loc.language.label). Provide a rich scholarly commentary for \"\(q)\" with Markdown headings: **Historical Context**, **Greek/Hebrew Key Words**, **Theological Significance**, **Practical Application**, and **Cross-References**."
        }
        if auth.isAuthenticated,
           let res = try? await Base44Client.shared.invokeLLM(prompt: prompt),
           !res.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            researchOutput = res
            return
        }
        researchOutput = loc.language == .es
            ? "### Estudio Bíblico — \(q)\n\n**Significado Teológico:** La Escritura se interpreta con la propia Escritura. Compara este pasaje en paralelo usando la pestaña *Paralelo* y explora las raíces originales en *Hebreo y Griego* para profundizar en su riqueza histórica y espiritual."
            : "### Biblical Research — \(q)\n\n**Theological Significance:** Scripture illuminates Scripture. Compare translations in the *Split View* tab and trace key original terms in *Hebrew & Greek* to uncover deeper historical and covenant meaning."
    }

    private func loadSplitTranslations() async {
        loadingSplit = true
        defer { loadingSplit = false }
        let bookNum = currentBookObj.num
        let chapter = max(1, min(selectedChapter, currentBookObj.chapters))
        let leftTr = leftTranslation
        let rightTr = rightTranslation

        @Sendable func fetchClean(tr: String) async -> [BibleVerse] {
            if let local = await MainActor.run(body: { OfflineBibleManager.shared.loadLocalChapter(translation: tr, bookNum: bookNum, chapter: chapter) }), !local.isEmpty {
                return local.map { BibleVerse(book: $0.book, chapter: $0.chapter, verse: $0.verse, text: Base44Client.cleanBollsText($0.text), translation: tr, red_letter: $0.red_letter) }
                    .sorted { $0.verse < $1.verse }
            }
            if let remote = try? await Base44Client.shared.fetchBollsChapter(bookNum: bookNum, chapter: chapter, translation: tr) {
                await MainActor.run {
                    OfflineBibleManager.shared.saveLocalChapter(translation: tr, bookNum: bookNum, chapter: chapter, verses: remote)
                }
                return remote.sorted { $0.verse < $1.verse }
            }
            return []
        }

        async let lTask = fetchClean(tr: leftTr)
        async let rTask = fetchClean(tr: rightTr)
        let (l, r) = await (lTask, rTask)
        guard !Task.isCancelled else { return }
        leftVerses = l
        rightVerses = r
    }
}

/// Full-screen native Study Note reader & editor (with native iOS swipe-back!).
struct StudyNoteDetailView: View {
    let note: StudyNote
    let onUpdated: (StudyNote) -> Void
    let onDeleted: (String) -> Void

    @ObservedObject var router = AppRouter.shared
    @ObservedObject var loc = LocalizationManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var isEditing: Bool = false
    @State private var titleDraft: String = ""
    @State private var contentDraft: String = ""
    @State private var topicDraft: String = "personal_reflection"
    @State private var versesDraft: String = ""
    @State private var isSaving: Bool = false
    @State private var currentNote: StudyNote

    init(note: StudyNote, onUpdated: @escaping (StudyNote) -> Void, onDeleted: @escaping (String) -> Void) {
        self.note = note
        self.onUpdated = onUpdated
        self.onDeleted = onDeleted
        self._currentNote = State(initialValue: note)
    }

    var body: some View {
        Group {
            if isEditing {
                Form {
                    Section(loc.language == .es ? "Título y Categoría" : "Title & Category") {
                        TextField(loc.language == .es ? "Título" : "Title", text: $titleDraft)
                        Picker(loc.language == .es ? "Tema" : "Topic", selection: $topicDraft) {
                            Text(loc.language == .es ? "Teología" : "Theology").tag("theology")
                            Text(loc.language == .es ? "Reflexión Personal" : "Personal Reflection").tag("personal_reflection")
                            Text(loc.language == .es ? "Exégesis" : "Exegesis").tag("exegesis")
                        }
                    }
                    Section(loc.language == .es ? "Versículos relacionados" : "Related Verses") {
                        TextField("Juan 3:16, Romanos 8:28", text: $versesDraft)
                    }
                    Section(loc.language == .es ? "Contenido" : "Content") {
                        TextEditor(text: $contentDraft)
                            .frame(minHeight: 260)
                    }
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text((currentNote.topic ?? "study").replacingOccurrences(of: "_", with: " ").capitalized)
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(VeritasPalette.gold.opacity(0.18))
                                .foregroundStyle(VeritasPalette.gold)
                                .clipShape(Capsule())
                            Spacer()
                        }

                        Text(currentNote.title)
                            .font(.system(size: 28, weight: .semibold, design: .serif))
                            .foregroundStyle(VeritasPalette.foreground)

                        if let verses = currentNote.related_verses, !verses.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(verses, id: \.self) { ref in
                                        Button {
                                            router.openVerseRef(ref)
                                        } label: {
                                            Label(ref, systemImage: "book.open")
                                                .font(.caption.weight(.semibold))
                                                .padding(.horizontal, 12).padding(.vertical, 7)
                                                .background(VeritasPalette.card)
                                                .foregroundStyle(VeritasPalette.gold)
                                                .clipShape(Capsule())
                                                .overlay(Capsule().stroke(VeritasPalette.gold.opacity(0.4), lineWidth: 1))
                                        }
                                    }
                                }
                            }
                        }

                        Divider()

                        Text(.init(currentNote.content))
                            .font(.body)
                            .lineSpacing(6)
                            .foregroundStyle(VeritasPalette.foreground)
                            .textSelection(.enabled)
                    }
                    .padding(18)
                    .padding(.bottom, 80)
                }
                .background(VeritasPalette.background.ignoresSafeArea())
            }
        }
        .navigationTitle(isEditing ? (loc.language == .es ? "Editar Nota" : "Edit Note") : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                if isEditing {
                    Button(loc.s("cancel")) {
                        isEditing = false
                    }
                    .foregroundStyle(VeritasPalette.muted)
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if isEditing {
                    Button(isSaving ? "..." : loc.s("save")) {
                        Task { await saveChanges() }
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(VeritasPalette.gold)
                    .disabled(isSaving)
                } else {
                    Button {
                        presentSystemShareSheet(items: ["\(currentNote.title)\n\n\(currentNote.content)"])
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    Button(loc.language == .es ? "Editar" : "Edit") {
                        titleDraft = currentNote.title
                        contentDraft = currentNote.content
                        topicDraft = currentNote.topic ?? "personal_reflection"
                        versesDraft = (currentNote.related_verses ?? []).joined(separator: ", ")
                        isEditing = true
                    }
                    Button(role: .destructive) {
                        Task {
                            try? await Base44Client.shared.deleteEntity("StudyNote", id: currentNote.id)
                            onDeleted(currentNote.id)
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
        }
    }

    private func saveChanges() async {
        isSaving = true
        defer { isSaving = false }
        let refs = versesDraft.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if let updated: StudyNote = try? await Base44Client.shared.updateEntity("StudyNote", id: currentNote.id, data: [
            "title": titleDraft,
            "content": contentDraft,
            "topic": topicDraft,
            "related_verses": refs
        ]) {
            currentNote = updated
            onUpdated(updated)
            isEditing = false
        }
    }
}

// MARK: - Biblical Hebrew & Koine Greek Deep Word Study Studio (Lexicon + Live Exegesis)

struct BiblicalLexiconEntry: Identifiable, Hashable {
    let id: String
    let language: String // "hebrew" | "greek"
    let original: String
    let transliteration: String
    let strongs: String
    let shortEN: String
    let shortES: String
    let definitionEN: String
    let definitionES: String
    let keyVerses: [String]
}

enum BiblicalLexiconCatalog {
    static let entries: [BiblicalLexiconEntry] = [
        // Biblical Hebrew (Old Testament)
        BiblicalLexiconEntry(id: "chesed", language: "hebrew", original: "חֶסֶד", transliteration: "Chesed", strongs: "H2617",
                             shortEN: "Steadfast Covenant Love & Mercy", shortES: "Amor Leal y Misericordia de Pacto",
                             definitionEN: "Loyal, unfailing covenant love that acts in faithfulness and mercy even when undeserved. Central to God's self-revelation in Exodus 34:6 and throughout the Psalms.",
                             definitionES: "Amor fiel e inagotable de pacto que actúa en bondad y misericordia aun cuando no se merece. Palabra central en Éxodo 34:6 y los Salmos.",
                             keyVerses: ["Psalms 136:1", "Lamentations 3:22", "Micah 6:8"]),
        BiblicalLexiconEntry(id: "shalom", language: "hebrew", original: "שָׁלוֹם", transliteration: "Shalom", strongs: "H7965",
                             shortEN: "Wholeness, Harmony & Peace", shortES: "Plenitud, Integridad y Paz",
                             definitionEN: "Far richer than the absence of conflict: Shalom means completeness, soundness, flourishing, and harmonious restoration with God and neighbor.",
                             definitionES: "Mucho más que ausencia de conflicto: Shalom significa plenitud, bienestar integral, armonía y restauración profunda con Dios y el prójimo.",
                             keyVerses: ["Numbers 6:24-26", "Isaiah 26:3", "Psalms 29:11"]),
        BiblicalLexiconEntry(id: "elohim", language: "hebrew", original: "אֱלֹהִים", transliteration: "’Elohim", strongs: "H430",
                             shortEN: "God — Creator of Majesty & Might", shortES: "Dios — Creador Supremo de Majestad",
                             definitionEN: "Grammatically plural of majesty used with singular verbs for the One True God — revealing His infinite fullness, sovereign power, and creative authority.",
                             definitionES: "Plural de majestad usado con verbos en singular para el Único Dios Verdadero — revela Su plenitud infinita, poder soberano y autoridad creadora.",
                             keyVerses: ["Genesis 1:1", "Deuteronomy 6:4", "Psalms 46:1"]),
        BiblicalLexiconEntry(id: "ruach", language: "hebrew", original: "רוּחַ", transliteration: "Ruach", strongs: "H7307",
                             shortEN: "Spirit, Breath & Mighty Wind", shortES: "Espíritu, Aliento y Viento",
                             definitionEN: "The life-giving breath and empowering Spirit of God that hovered over the waters at creation and breathes new life into weary bones.",
                             definitionES: "El aliento dador de vida y el Espíritu poderoso de Dios que se cernía sobre las aguas en la creación y da vida nueva a lo seco.",
                             keyVerses: ["Genesis 1:2", "Ezekiel 37:5", "Psalms 51:11"]),
        BiblicalLexiconEntry(id: "chayil", language: "hebrew", original: "חַיִל", transliteration: "Chayil", strongs: "H2428",
                             shortEN: "Valor, Noble Strength & Virtue", shortES: "Valentía, Fuerza Noble y Virtud",
                             definitionEN: "Used both for mighty warriors of valor and for the noble woman of Proverbs 31:10 — strength of character forged in reverence for the Lord.",
                             definitionES: "Usada tanto para guerreros valientes como para la mujer virtuosa de Proverbios 31:10 — fortaleza de carácter nacida del temor del Señor.",
                             keyVerses: ["Proverbs 31:10", "Ruth 3:11", "Psalms 18:32"]),
        BiblicalLexiconEntry(id: "emet", language: "hebrew", original: "אֱמֶת", transliteration: "Emet", strongs: "H571",
                             shortEN: "Truth, Firmness & Faithfulness", shortES: "Verdad, Firmeza y Fidelidad",
                             definitionEN: "From the root 'aman' (to stand firm, Amen): truth not merely as abstract fact, but as rock-solid reliability and faithfulness.",
                             definitionES: "De la raíz 'amán' (permanecer firme, Amén): verdad no solo como dato abstracto, sino como fidelidad inquebrantable en la que puedes apoyarte.",
                             keyVerses: ["Psalms 119:160", "Exodus 34:6", "Psalms 25:5"]),
        BiblicalLexiconEntry(id: "kadosh", language: "hebrew", original: "קָדוֹשׁ", transliteration: "Kadosh", strongs: "H6918",
                             shortEN: "Holy, Set Apart & Radiant", shortES: "Santo, Apartado y Sublime",
                             definitionEN: "Utterly set apart in moral purity, majesty, and transcendent beauty — calling God's people to live distinctly for His glory.",
                             definitionES: "Totalmente apartado en pureza moral, majestad y belleza trascendente — llamando a Su pueblo a vivir consagrado para Su gloria.",
                             keyVerses: ["Isaiah 6:3", "Leviticus 19:2", "Psalms 99:9"]),
        BiblicalLexiconEntry(id: "tzedakah", language: "hebrew", original: "צְדָקָה", transliteration: "Tzedakah", strongs: "H6666",
                             shortEN: "Righteousness & Restorative Justice", shortES: "Justicia Recta y Restauradora",
                             definitionEN: "Right relational standing with God expressed through integrity, compassion, and active justice toward the vulnerable.",
                             definitionES: "Rectitud relacional delante de Dios expresada en integridad, compasión y justicia activa hacia el necesitado.",
                             keyVerses: ["Genesis 15:6", "Amos 5:24", "Proverbs 21:3"]),

        // Koine Greek (New Testament)
        BiblicalLexiconEntry(id: "logos", language: "greek", original: "λόγος", transliteration: "Logos", strongs: "G3056",
                             shortEN: "The Living Word & Divine Reason", shortES: "El Verbo Vivo y Palabra Eterna",
                             definitionEN: "In John 1:1, Logos reveals Jesus Christ as the eternal Word, Wisdom, and full self-expression of the Father made flesh.",
                             definitionES: "En Juan 1:1, Logos revela a Jesús como el Verbo eterno, la Sabiduría y la plena expresión del Padre hecha carne.",
                             keyVerses: ["John 1:1", "John 1:14", "Hebrews 4:12"]),
        BiblicalLexiconEntry(id: "agape", language: "greek", original: "ἀγάπη", transliteration: "Agapē", strongs: "G26",
                             shortEN: "Self-Giving Unconditional Love", shortES: "Amor Incondicional y Sacrificial",
                             definitionEN: "The highest love of the New Testament: resolute, sacrificial devotion that wills the ultimate good of another regardless of cost.",
                             definitionES: "El amor supremo del Nuevo Testamento: entrega voluntaria y sacrificial que busca el bien eterno del otro sin condiciones.",
                             keyVerses: ["John 3:16", "1 Corinthians 13:4-7", "1 John 4:8"]),
        BiblicalLexiconEntry(id: "charis", language: "greek", original: "χάρις", transliteration: "Charis", strongs: "G5485",
                             shortEN: "Grace & Empowering Unmerited Favor", shortES: "Gracia y Favor Inmerecido",
                             definitionEN: "God's joyful, unearned favor and empowering presence given freely in Christ — both forgiving our past and strengthening our obedience.",
                             definitionES: "El favor gratuito de Dios y Su poder capacitador derramado en Cristo — que perdona nuestro pasado y fortalece nuestro caminar diario.",
                             keyVerses: ["Ephesians 2:8-9", "2 Corinthians 12:9", "Romans 5:20"]),
        BiblicalLexiconEntry(id: "pistis", language: "greek", original: "πίστις", transliteration: "Pistis", strongs: "G4102",
                             shortEN: "Faith, Trust & Allegiance", shortES: "Fe, Confianza y Fidelidad",
                             definitionEN: "More than mental agreement: Pistis is active, relational trust, loyal allegiance, and confident reliance on the faithfulness of Christ.",
                             definitionES: "Más que asentimiento intelectual: Pistis es confianza relacional viva, lealtad y descanso firme en la fidelidad de Cristo.",
                             keyVerses: ["Hebrews 11:1", "Romans 10:17", "Galatians 2:20"]),
        BiblicalLexiconEntry(id: "eirene", language: "greek", original: "εἰρήνη", transliteration: "Eirēnē", strongs: "G1515",
                             shortEN: "Peace & Reconciliation with God", shortES: "Paz y Reconciliación con Dios",
                             definitionEN: "The New Testament counterpart to Hebrew Shalom — quiet wholeness of soul grounded in reconciliation with God through Christ.",
                             definitionES: "El equivalente neotestamentario de Shalom — serenidad profunda del alma basada en nuestra reconciliación con el Padre en Cristo.",
                             keyVerses: ["John 14:27", "Philippians 4:7", "Romans 5:1"]),
        BiblicalLexiconEntry(id: "metanoia", language: "greek", original: "μετάνοια", transliteration: "Metanoia", strongs: "G3341",
                             shortEN: "Repentance & Renewal of Mind", shortES: "Arrepentimiento y Renovación Mental",
                             definitionEN: "Literally 'a change of mind and direction': turning away from lesser loves toward a transformed vision of God's Kingdom.",
                             definitionES: "Literalmente 'cambio profundo de mente y dirección': volverse hacia Dios con una nueva visión transformada por Su Reino.",
                             keyVerses: ["Matthew 4:17", "Acts 3:19", "Romans 12:2"]),
        BiblicalLexiconEntry(id: "pneuma", language: "greek", original: "πνεῦμα", transliteration: "Pneuma", strongs: "G4151",
                             shortEN: "Spirit, Breath & Presence", shortES: "Espíritu y Presencia Viva",
                             definitionEN: "The Greek counterpart to Hebrew Ruach — the indwelling Holy Spirit who counsels, illuminates Scripture, and bears lasting fruit.",
                             definitionES: "El equivalente griego de Ruach — el Espíritu Santo que mora en nosotros, ilumina las Escrituras y produce fruto duradero.",
                             keyVerses: ["John 3:8", "Romans 8:11", "Galatians 5:22"]),
        BiblicalLexiconEntry(id: "aletheia", language: "greek", original: "ἀλήθεια", transliteration: "Alētheia", strongs: "G225",
                             shortEN: "Truth Unconcealed (Veritas)", shortES: "Verdad Revelada (Veritas)",
                             definitionEN: "Literally 'un-hiddenness' or reality laid bare in the light of God — the exact Greek root behind Veritas ('Truth') and Jesus' words in John 8:32.",
                             definitionES: "Literalmente 'lo descubierto a la luz': la realidad divina revelada plenamente en Cristo — la raíz griega detrás de Veritas y Juan 8:32.",
                             keyVerses: ["John 8:32", "John 14:6", "John 17:17"]),
        BiblicalLexiconEntry(id: "dunamis", language: "greek", original: "δύναμις", transliteration: "Dunamis", strongs: "G1411",
                             shortEN: "Resurrection Power & Might", shortES: "Poder Sobrenatural y Fortaleza",
                             definitionEN: "Inherent, living spiritual power — the Spirit's enabling might that equips believers for witness, endurance, and love.",
                             definitionES: "Poder espiritual vivo e inherente — la fuerza del Espíritu que capacita a los creyentes para testificar, perseverar y amar.",
                             keyVerses: ["Acts 1:8", "Romans 1:16", "2 Timothy 1:7"]),
        BiblicalLexiconEntry(id: "koinonia", language: "greek", original: "κοινωνία", transliteration: "Koinōnia", strongs: "G2842",
                             shortEN: "Deep Fellowship & Shared Life", shortES: "Comunión Profunda y Vida Compartida",
                             definitionEN: "Intimate partnership, shared participation in Christ, and generous mutual care within the body of believers.",
                             definitionES: "Participación íntima en Cristo, compañerismo espiritual y cuidado generoso compartido dentro del cuerpo de creyentes.",
                             keyVerses: ["Acts 2:42", "1 John 1:3", "2 Corinthians 13:14"])
    ]
}

struct HebrewGreekLexiconInlineView: View {
    var initialVerseRef: String = ""
    var initialVerseText: String = ""

    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var router = AppRouter.shared

    @State private var query: String = ""
    @State private var langFilter: String = "all" // all | hebrew | greek
    @State private var aiBreakdown: String? = nil
    @State private var loadingAI: Bool = false
    @State private var savedToast: String? = nil

    private var es: Bool { loc.language == .es }

    private var filteredEntries: [BiblicalLexiconEntry] {
        BiblicalLexiconCatalog.entries.filter { entry in
            let langOK = (langFilter == "all") || (entry.language == langFilter)
            let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
            if q.isEmpty { return langOK }
            return langOK && (
                entry.transliteration.localizedCaseInsensitiveContains(q) ||
                entry.original.localizedCaseInsensitiveContains(q) ||
                entry.strongs.localizedCaseInsensitiveContains(q) ||
                entry.shortEN.localizedCaseInsensitiveContains(q) ||
                entry.shortES.localizedCaseInsensitiveContains(q)
            )
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Deep Verse / Word Exegesis Search Box
            VStack(alignment: .leading, spacing: 10) {
                Label(es ? "Estudio Profundo en Hebreo y Griego" : "Deep Hebrew & Greek Word Study", systemImage: "character.book.closed.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(VeritasPalette.gold)

                HStack(spacing: 8) {
                    TextField(es ? "Versículo o palabra (ej. Juan 1:1, Chesed, Agape)" : "Verse or word (e.g. John 1:1, Chesed, Agape)", text: $query)
                        .padding(12)
                        .background(VeritasPalette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                    Button {
                        Task { await runDeepOriginalLanguageStudy() }
                    } label: {
                        HStack(spacing: 4) {
                            if loadingAI { ProgressView().tint(.black) }
                            else { Image(systemName: "sparkles") }
                            Text(es ? "Estudiar" : "Analyze")
                                .font(.caption.weight(.bold))
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 44)
                        .background(VeritasPalette.gold)
                        .foregroundStyle(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(loadingAI || query.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                if let savedToast {
                    Label(savedToast, systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(VeritasPalette.sage)
                }

                if let aiBreakdown {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(.init(aiBreakdown))
                            .font(.subheadline)
                            .lineSpacing(5)
                            .foregroundStyle(VeritasPalette.foreground)
                            .textSelection(.enabled)

                        HStack(spacing: 10) {
                            Button {
                                Task { await saveBreakdownToStudyNotes(aiBreakdown) }
                            } label: {
                                Label(es ? "Guardar en Mis Notas" : "Save to My Notes", systemImage: "note.text.badge.plus")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(VeritasPalette.gold)
                                    .foregroundStyle(Color.black)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)

                            Button {
                                presentSystemShareSheet(items: ["\(query)\n\n\(aiBreakdown)"])
                            } label: {
                                Label(es ? "Compartir" : "Share", systemImage: "square.and.arrow.up")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .foregroundStyle(VeritasPalette.gold)
                                    .veritasFullBleedButton(cornerRadius: 10, fill: VeritasPalette.surface)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.surface, intensity: 0.75)
                }
            }
            .padding(14)
            .veritasFullBleedButton(cornerRadius: 16, fill: VeritasPalette.card, intensity: 0.85)

            // Filter Pills: All / Hebrew (OT) / Greek (NT)
            HStack(spacing: 8) {
                lexiconFilterChip(id: "all", label: loc.s("all"))
                lexiconFilterChip(id: "hebrew", label: es ? "Hebreo (AT)" : "Hebrew (OT)")
                lexiconFilterChip(id: "greek", label: es ? "Griego (NT)" : "Greek (NT)")
            }

            // Built-in Curated Strong's Hebrew & Greek Lexicon Cards
            ForEach(filteredEntries) { entry in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(entry.original)
                            .font(.system(size: 28, weight: .semibold, design: .serif))
                            .foregroundStyle(VeritasPalette.gold)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.transliteration)
                                .font(.system(size: 17, weight: .semibold, design: .serif))
                                .foregroundStyle(VeritasPalette.foreground)
                            Text("\(entry.strongs) · \(entry.language == "hebrew" ? (es ? "Hebreo Bíblico" : "Biblical Hebrew") : (es ? "Griego Koiné" : "Koine Greek"))")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(VeritasPalette.muted)
                        }
                        Spacer()
                        Button {
                            query = "\(entry.transliteration) (\(entry.strongs))"
                            Task { await runDeepOriginalLanguageStudy() }
                        } label: {
                            Image(systemName: "sparkles")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(VeritasPalette.gold)
                                .frame(width: 34, height: 34)
                                .veritasFullBleedButton(cornerRadius: 10, fill: VeritasPalette.surface)
                        }
                        .buttonStyle(.plain)
                    }

                    Text(es ? entry.shortES : entry.shortEN)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(VeritasPalette.gold)

                    Text(es ? entry.definitionES : entry.definitionEN)
                        .font(.subheadline)
                        .lineSpacing(4)
                        .foregroundStyle(VeritasPalette.foreground)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(entry.keyVerses, id: \.self) { ref in
                                Button {
                                    router.openVerseRef(ref)
                                } label: {
                                    Label(loc.localizedBookRef(ref), systemImage: "book.open")
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .foregroundStyle(VeritasPalette.gold)
                                        .veritasFullBleedButton(cornerRadius: 9, fill: VeritasPalette.surface, intensity: 0.6)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .veritasFullBleedButton(cornerRadius: 16, fill: VeritasPalette.card, intensity: 0.72)
            }
        }
        .onAppear {
            if query.isEmpty && !initialVerseRef.isEmpty {
                query = initialVerseRef
            }
        }
    }

    private func lexiconFilterChip(id: String, label: String) -> some View {
        let active = langFilter == id
        return Button {
            withAnimation(.easeInOut(duration: 0.16)) { langFilter = id }
        } label: {
            Text(label)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(active ? VeritasPalette.gold : VeritasPalette.card)
                .foregroundStyle(active ? Color.black : VeritasPalette.foreground)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(VeritasGoldPulseOverlay(cornerRadius: 10, intensity: active ? 0 : 0.8))
        }
        .buttonStyle(.plain)
    }

    private func runDeepOriginalLanguageStudy() async {
        let target = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !target.isEmpty else { return }
        loadingAI = true
        savedToast = nil
        defer { loadingAI = false }

        let verseContext = initialVerseText.isEmpty ? "" : "\nVerse text: \"\(initialVerseText)\""
        let prompt = """
        Respond completely in \(loc.language.label). You are an expert Biblical Hebrew and Koine Greek scholar.
        Perform a deep original-language lexical study of: "\(target)".\(verseContext)
        Provide a clear Markdown breakdown with:
        1. **Key Original Words** (3-4 most important Hebrew or Greek words): include original script, transliteration, Strong's number (e.g. H2617 or G3056), literal root meaning, and grammatical nuance.
        2. **Theological Depth**: How the original Hebrew/Greek enriches understanding beyond modern translation.
        3. **Cross-References**: 3 related Scripture passages where the same root word appears.
        """

        if auth.isAuthenticated,
           let res = try? await Base44Client.shared.invokeLLM(prompt: prompt),
           !res.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            aiBreakdown = res
            return
        }

        // Guaranteed rich local Hebrew/Greek Strong's Lexicon synthesis so tapping Study NEVER returns empty!
        let combinedSearch = "\(target) \(initialVerseText)".lowercased()
        let matched = BiblicalLexiconCatalog.entries.filter { entry in
            combinedSearch.contains(entry.transliteration.lowercased())
                || combinedSearch.contains(entry.strongs.lowercased())
                || combinedSearch.contains(entry.shortEN.lowercased())
                || combinedSearch.contains(entry.shortES.lowercased())
                || entry.keyVerses.contains(where: { combinedSearch.contains($0.lowercased()) })
        }
        let picks = matched.isEmpty ? Array(BiblicalLexiconCatalog.entries.prefix(3)) : Array(matched.prefix(3))
        var lines: [String] = []
        if es {
            lines.append("### Estudio Léxico — \(target)")
            lines.append("**Palabras Clave en Hebreo y Griego:**")
            for e in picks {
                lines.append("• **\(e.original) (\(e.transliteration) · \(e.strongs))** — *\(e.shortES)*: \(e.definitionES)")
            }
            lines.append("\n**Profundidad Teológica:** Leer el texto desde sus raíces hebreas y griegas revela el carácter de pacto, fidelidad y gracia del Padre mucho más allá de una lectura rápida.")
            let refs = picks.flatMap(\.keyVerses).prefix(4).map { loc.localizedBookRef($0) }.joined(separator: " · ")
            lines.append("\n**Referencias Cruzadas:** \(refs)")
        } else {
            lines.append("### Original-Language Lexical Study — \(target)")
            lines.append("**Key Hebrew & Greek Roots:**")
            for e in picks {
                lines.append("• **\(e.original) (\(e.transliteration) · \(e.strongs))** — *\(e.shortEN)*: \(e.definitionEN)")
            }
            lines.append("\n**Theological Depth:** Tracing these original roots reveals the covenantal faithfulness, mercy, and living power of the Father's Word beyond surface translation.")
            let refs = picks.flatMap(\.keyVerses).prefix(4).joined(separator: " · ")
            lines.append("\n**Cross-References:** \(refs)")
        }
        aiBreakdown = lines.joined(separator: "\n\n")
    }

    private func saveBreakdownToStudyNotes(_ text: String) async {
        guard auth.isAuthenticated else { auth.showAuthSheet = true; return }
        let title = es ? "Estudio Hebreo/Griego — \(query)" : "Hebrew/Greek Study — \(query)"
        if let _: StudyNote = try? await Base44Client.shared.createEntity("StudyNote", data: [
            "title": title,
            "content": text,
            "topic": "exegesis",
            "related_verses": initialVerseRef.isEmpty ? [query] : [initialVerseRef]
        ]) {
            savedToast = es ? "Guardado en tus Notas de Estudio" : "Saved to your Study Notes"
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}

struct HebrewGreekWordStudySheet: View {
    let verseRef: String
    let verseText: String
    @ObservedObject var loc = LocalizationManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    if !verseText.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(verseRef)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(VeritasPalette.gold)
                            Text("“\(verseText)”")
                                .font(.system(size: 16, design: .serif).italic())
                                .foregroundStyle(VeritasPalette.foreground)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card, intensity: 0.7)
                    }

                    HebrewGreekLexiconInlineView(initialVerseRef: verseRef, initialVerseText: verseText)
                }
                .padding(16)
            }
            .background(VeritasPalette.background.ignoresSafeArea())
            .navigationTitle(loc.language == .es ? "Hebreo y Griego" : "Hebrew & Greek Study")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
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
}
