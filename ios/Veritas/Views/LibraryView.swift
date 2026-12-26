import SwiftUI

/// World-Class Interconnected Notes & Scripture Library Hub:
/// - Unifies BOTH Study Notes AND Verse Notes (every saved note opens into a full reader/editor — never jumps straight to Bible!)
/// - Full-text search, topic filters, templates (SOAP, Inductive, Sermon, Hebrew/Greek Word Study)
/// - Interconnected directly with Bible Reader, Hebrew & Greek Word Study, Prayer Journal, and Share Sheet!
struct LibraryView: View {
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var loc = LocalizationManager.shared

    @State private var tab: String = "notes" // notes | highlights | bookmarks
    @State private var noteFilter: String = "all" // all | study | verse
    @State private var searchText: String = ""

    @State private var studyNotes: [StudyNote] = []
    @State private var verseNotes: [UserNote] = []
    @State private var highlights: [UserHighlight] = []
    @State private var bookmarks: [BookmarkItem] = []
    @State private var isLoading: Bool = false

    // New Note Composer
    @State private var showNewNoteSheet: Bool = false
    @State private var newTitle: String = ""
    @State private var newTopic: String = "personal_reflection"
    @State private var newVerses: String = ""
    @State private var newContent: String = ""
    @State private var isSavingNew: Bool = false

    private var es: Bool { loc.language == .es }

    private var totalNotesCount: Int { studyNotes.count + verseNotes.count }

    private var filteredStudyNotes: [StudyNote] {
        guard noteFilter == "all" || noteFilter == "study" else { return [] }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return studyNotes }
        return studyNotes.filter {
            $0.title.localizedCaseInsensitiveContains(q) ||
            $0.content.localizedCaseInsensitiveContains(q) ||
            ($0.related_verses ?? []).joined(separator: " ").localizedCaseInsensitiveContains(q)
        }
    }

    private var filteredVerseNotes: [UserNote] {
        guard noteFilter == "all" || noteFilter == "verse" else { return [] }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return verseNotes }
        return verseNotes.filter {
            $0.verse_ref.localizedCaseInsensitiveContains(q) ||
            $0.note_text.localizedCaseInsensitiveContains(q)
        }
    }

    private var filteredHighlights: [UserHighlight] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return highlights }
        return highlights.filter { $0.verse_ref.localizedCaseInsensitiveContains(q) }
    }

    private var filteredBookmarks: [BookmarkItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return bookmarks }
        return bookmarks.filter {
            $0.verse_ref.localizedCaseInsensitiveContains(q) ||
            ($0.label ?? "").localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        VeritasPullToRefreshScrollView(showsIndicators: false) {
            await loadAll()
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                if !auth.isAuthenticated {
                    VStack(spacing: 14) {
                        Image(systemName: "books.vertical.fill")
                            .font(.system(size: 46))
                            .foregroundStyle(VeritasPalette.gold)
                        Text(es ? "Tu Biblioteca y Notas" : "Your Scripture Library & Notes")
                            .font(.system(size: 22, weight: .semibold, design: .serif))
                            .foregroundStyle(VeritasPalette.foreground)
                        Text(es ? "Inicia sesión para guardar y editar tus notas de estudio, notas de versículos, subrayados y marcadores." : "Sign in to create, edit, and sync study notes, verse notes, highlights, and bookmarks across devices.")
                            .font(.subheadline)
                            .foregroundStyle(VeritasPalette.muted)
                            .multilineTextAlignment(.center)
                        Button(loc.s("signIn")) { auth.showAuthSheet = true }
                            .font(.headline)
                            .padding(.horizontal, 24).padding(.vertical, 12)
                            .background(VeritasPalette.gold).foregroundStyle(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity)
                    .veritasFullBleedButton(cornerRadius: 20, fill: VeritasPalette.card)
                } else {
                    // Quick Action Strip: New Note + Library AI Organizer
                    HStack(spacing: 10) {
                        Button {
                            newTitle = ""
                            newContent = ""
                            newVerses = ""
                            newTopic = "personal_reflection"
                            showNewNoteSheet = true
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "square.and.pencil")
                                Text(es ? "Nueva Nota" : "New Note")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(VeritasPalette.gold)
                            .foregroundStyle(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            router.assistantInitialAgent = "library_organizer"
                            router.showAssistant = true
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "sparkles")
                                Text(es ? "Organizador IA" : "Library AI")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .foregroundStyle(VeritasPalette.gold)
                            .veritasFullBleedButton(cornerRadius: 13, fill: VeritasPalette.card)
                        }
                        .buttonStyle(.plain)
                    }

                    // Search Bar
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(VeritasPalette.gold)
                        TextField(es ? "Buscar en notas, versículos o temas..." : "Search notes, verses, or themes...", text: $searchText)
                        if !searchText.isEmpty {
                            Button { searchText = "" } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(VeritasPalette.muted)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .veritasFullBleedButton(cornerRadius: 13, fill: VeritasPalette.card, intensity: 0.78)

                    // Primary Section Tabs (Notes first!)
                    Picker("Library Section", selection: $tab) {
                        Text("\(loc.s("notes")) (\(totalNotesCount))").tag("notes")
                        Text("\(loc.s("highlights")) (\(highlights.count))").tag("highlights")
                        Text("\(loc.s("bookmarks")) (\(bookmarks.count))").tag("bookmarks")
                    }
                    .pickerStyle(.segmented)

                    if isLoading && totalNotesCount == 0 && highlights.isEmpty && bookmarks.isEmpty {
                        ProgressView().tint(VeritasPalette.gold).frame(maxWidth: .infinity).padding(.vertical, 40)
                    } else if tab == "notes" {
                        unifiedNotesSection
                    } else if tab == "highlights" {
                        highlightsList
                    } else {
                        bookmarksList
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 100)
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .navigationTitle(loc.s("notesLibrary"))
        .navigationBarTitleDisplayMode(.large)
        .task(id: auth.user?.id ?? "guest") {
            if !auth.isAuthenticated {
                studyNotes = []
                verseNotes = []
                highlights = []
                bookmarks = []
            } else {
                studyNotes = []
                verseNotes = []
                highlights = []
                bookmarks = []
                await loadAll()
            }
        }
        .sheet(isPresented: $showNewNoteSheet) { newNoteComposerSheet }
    }

    // MARK: - Unified Openable & Editable Notes (Study Notes + Verse Notes)

    private var unifiedNotesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Filter Pills: All / Study Notes / Verse Notes
            HStack(spacing: 8) {
                noteFilterPill(id: "all", label: "\(loc.s("all")) (\(totalNotesCount))")
                noteFilterPill(id: "study", label: "\(es ? "Estudio" : "Study") (\(studyNotes.count))")
                noteFilterPill(id: "verse", label: "\(es ? "Versículos" : "Verses") (\(verseNotes.count))")
            }

            if filteredStudyNotes.isEmpty && filteredVerseNotes.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "note.text")
                        .font(.largeTitle)
                        .foregroundStyle(VeritasPalette.gold.opacity(0.8))
                    Text(es ? "No hay notas todavía. Crea una nota de estudio o toca cualquier versículo al leer." : "No notes yet. Create a study note above or tap any verse while reading.")
                        .font(.subheadline)
                        .foregroundStyle(VeritasPalette.muted)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 36)
            } else {
                // 1. Study Notes (Open full native reader/editor!)
                if !filteredStudyNotes.isEmpty {
                    Text(es ? "NOTAS DE ESTUDIO" : "STUDY NOTES")
                        .font(.caption2.weight(.bold))
                        .tracking(1.3)
                        .foregroundStyle(VeritasPalette.muted)

                    LazyVStack(spacing: 10) {
                        ForEach(filteredStudyNotes) { note in
                            NavigationLink {
                                UnifiedNoteDetailView(
                                    mode: .study(note),
                                    onStudyUpdated: { updated in
                                        if let i = studyNotes.firstIndex(where: { $0.id == updated.id }) {
                                            studyNotes[i] = updated
                                        }
                                    },
                                    onStudyDeleted: { id in
                                        studyNotes.removeAll { $0.id == id }
                                    },
                                    onVerseUpdated: { _ in },
                                    onVerseDeleted: { _ in }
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
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(VeritasPalette.surface)
                                            .foregroundStyle(VeritasPalette.gold)
                                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(VeritasPalette.gold)
                                    }
                                    Text(note.content)
                                        .font(.subheadline)
                                        .foregroundStyle(VeritasPalette.muted)
                                        .lineLimit(3)
                                        .multilineTextAlignment(.leading)
                                    if let verses = note.related_verses, !verses.isEmpty {
                                        HStack(spacing: 6) {
                                            ForEach(verses.prefix(3), id: \.self) { ref in
                                                Text(loc.localizedBookRef(ref))
                                                    .font(.caption2.weight(.semibold))
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 3)
                                                    .background(VeritasPalette.gold.opacity(0.16))
                                                    .foregroundStyle(VeritasPalette.gold)
                                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                            }
                                        }
                                    }
                                }
                                .padding(15)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .veritasFullBleedButton(cornerRadius: 15, fill: VeritasPalette.card, intensity: 0.78)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // 2. Verse Notes (NOW OPENS FULL NOTE EDITOR — NEVER JUMPS STRAIGHT TO BIBLE!)
                if !filteredVerseNotes.isEmpty {
                    Text(es ? "NOTAS DE VERSÍCULOS" : "VERSE NOTES")
                        .font(.caption2.weight(.bold))
                        .tracking(1.3)
                        .foregroundStyle(VeritasPalette.muted)
                        .padding(.top, filteredStudyNotes.isEmpty ? 0 : 6)

                    LazyVStack(spacing: 10) {
                        ForEach(filteredVerseNotes) { vn in
                            NavigationLink {
                                UnifiedNoteDetailView(
                                    mode: .verse(vn),
                                    onStudyUpdated: { _ in },
                                    onStudyDeleted: { _ in },
                                    onVerseUpdated: { updated in
                                        if let i = verseNotes.firstIndex(where: { $0.id == updated.id }) {
                                            verseNotes[i] = updated
                                        }
                                    },
                                    onVerseDeleted: { id in
                                        verseNotes.removeAll { $0.id == id }
                                    }
                                )
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Label(loc.localizedBookRef(vn.verse_ref), systemImage: "book.closed.fill")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(VeritasPalette.gold)
                                        Spacer()
                                        Text(es ? "Abrir nota" : "Open Note")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(VeritasPalette.muted)
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(VeritasPalette.gold)
                                    }
                                    Text(vn.note_text)
                                        .font(.subheadline)
                                        .lineSpacing(3)
                                        .foregroundStyle(VeritasPalette.foreground)
                                        .lineLimit(4)
                                        .multilineTextAlignment(.leading)
                                }
                                .padding(15)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .veritasFullBleedButton(cornerRadius: 15, fill: VeritasPalette.card, intensity: 0.78)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func noteFilterPill(id: String, label: String) -> some View {
        let active = noteFilter == id
        return Button {
            withAnimation(.easeInOut(duration: 0.16)) { noteFilter = id }
        } label: {
            Text(label)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(active ? VeritasPalette.gold : VeritasPalette.card)
                .foregroundStyle(active ? Color.black : VeritasPalette.foreground)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(VeritasGoldPulseOverlay(cornerRadius: 10, intensity: active ? 0 : 0.78))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Highlights List

    @ViewBuilder
    private var highlightsList: some View {
        if filteredHighlights.isEmpty {
            emptyBox(es ? "Aún no tienes subrayados. Toca cualquier versículo al leer para subrayarlo." : "No highlights yet. Tap any verse in the Bible Reader to highlight it.")
        } else {
            LazyVStack(spacing: 10) {
                ForEach(filteredHighlights) { h in
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(VeritasPalette.highlightDot(h.color))
                            .frame(width: 14, height: 34)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.localizedBookRef(h.verse_ref))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(VeritasPalette.foreground)
                            if let tr = h.translation {
                                Text(tr).font(.caption2).foregroundStyle(VeritasPalette.muted)
                            }
                        }
                        Spacer()
                        Button {
                            router.openVerseRef(h.verse_ref)
                        } label: {
                            Image(systemName: "book.open")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(VeritasPalette.gold)
                                .frame(width: 34, height: 34)
                                .veritasFullBleedButton(cornerRadius: 9, fill: VeritasPalette.surface)
                        }
                        .buttonStyle(.plain)

                        Button {
                            Task {
                                highlights.removeAll { $0.id == h.id }
                                try? await Base44Client.shared.deleteEntity("UserHighlight", id: h.id)
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(VeritasPalette.muted)
                                .frame(width: 34, height: 34)
                                .veritasFullBleedButton(cornerRadius: 9, fill: VeritasPalette.surface, intensity: 0.5)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(14)
                    .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card, intensity: 0.72)
                }
            }
        }
    }

    // MARK: - Bookmarks List

    @ViewBuilder
    private var bookmarksList: some View {
        if filteredBookmarks.isEmpty {
            emptyBox(es ? "Aún no tienes marcadores. Toca un versículo al leer para guardarlo." : "No bookmarks yet. Tap any verse while reading to save a bookmark.")
        } else {
            LazyVStack(spacing: 10) {
                ForEach(filteredBookmarks) { b in
                    Button {
                        router.openVerseRef(b.verse_ref)
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "bookmark.fill").foregroundStyle(VeritasPalette.gold).padding(.top, 2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(loc.localizedBookRef(b.verse_ref))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.foreground)
                                if let lbl = b.label, !lbl.isEmpty {
                                    Text(lbl).font(.caption).foregroundStyle(VeritasPalette.muted).lineLimit(2).multilineTextAlignment(.leading)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(VeritasPalette.gold)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card, intensity: 0.72)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - New Note Composer with Quick Study Templates

    private var newNoteComposerSheet: some View {
        NavigationStack {
            Form {
                Section(es ? "Plantilla rápida" : "Quick Template") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            templateChip("SOAP", body: es
                                ? "S — Escritura:\n\nO — Observación:\n\nA — Aplicación:\n\nP — Oración:\n"
                                : "S — Scripture:\n\nO — Observation:\n\nA — Application:\n\nP — Prayer:\n")
                            templateChip(es ? "Inductivo" : "Inductive", body: es
                                ? "1. Contexto histórico:\n\n2. Palabras clave (Hebreo/Griego):\n\n3. Verdad teológica:\n\n4. Aplicación:\n"
                                : "1. Historical Context:\n\n2. Key Hebrew/Greek Words:\n\n3. Core Theology:\n\n4. Application:\n")
                            templateChip(es ? "Sermón" : "Sermon", body: es
                                ? "Predicador / Fecha:\nPasaje base:\n\nPuntos clave:\n• \n• \n\nLlamado personal:\n"
                                : "Speaker / Date:\nPassage:\n\nKey Points:\n• \n• \n\nPersonal Takeaway:\n")
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section(es ? "Detalles" : "Details") {
                    TextField(es ? "Título de la nota" : "Note Title", text: $newTitle)
                    Picker(es ? "Categoría" : "Category", selection: $newTopic) {
                        Text(es ? "Reflexión Personal" : "Personal Reflection").tag("personal_reflection")
                        Text(es ? "Teología" : "Theology").tag("theology")
                        Text(es ? "Exégesis (Hebreo/Griego)" : "Exegesis (Hebrew/Greek)").tag("exegesis")
                    }
                    TextField(es ? "Versículos relacionados (ej. Juan 3:16, Salmo 23:1)" : "Linked Verses (e.g. John 3:16, Psalm 23:1)", text: $newVerses)
                }

                Section(es ? "Contenido" : "Content") {
                    TextEditor(text: $newContent)
                        .frame(minHeight: 200)
                }
            }
            .navigationTitle(es ? "Nueva Nota" : "New Study Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showNewNoteSheet = false
                    } label: {
                        Text(loc.s("cancel"))
                            .font(.subheadline.weight(.medium))
                            .veritasCleanPill(prominent: false, horizontalPadding: 13, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await createNewStudyNote() }
                    } label: {
                        Text(isSavingNew ? "..." : loc.s("save"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                    .disabled(isSavingNew || newTitle.trimmingCharacters(in: .whitespaces).isEmpty || newContent.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func templateChip(_ label: String, body: String) -> some View {
        Button(label) {
            if newTitle.isEmpty { newTitle = label }
            newContent = body
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(VeritasPalette.gold.opacity(0.18))
        .foregroundStyle(VeritasPalette.gold)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func emptyBox(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(VeritasPalette.muted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 36)
    }

    private func createNewStudyNote() async {
        isSavingNew = true
        defer { isSavingNew = false }
        let refs = newVerses.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if let created: StudyNote = try? await Base44Client.shared.createEntity("StudyNote", data: [
            "title": newTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            "content": newContent.trimmingCharacters(in: .whitespacesAndNewlines),
            "topic": newTopic,
            "related_verses": refs
        ]) {
            studyNotes.insert(created, at: 0)
            if let uid = auth.user?.id {
                await UserPersistenceActor.shared.saveEntityCache(studyNotes, name: "study_notes", userId: uid)
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            showNewNoteSheet = false
        }
    }

    private func loadAll() async {
        guard auth.isAuthenticated, let userId = auth.user?.id else {
            studyNotes = []
            verseNotes = []
            highlights = []
            bookmarks = []
            return
        }

        // 0ms instant restore from per-user persistent disk cache
        if let cached: [StudyNote] = await UserPersistenceActor.shared.loadEntityCache(name: "study_notes", userId: userId) {
            studyNotes = cached
        }
        if let cached: [UserNote] = await UserPersistenceActor.shared.loadEntityCache(name: "notes", userId: userId) {
            verseNotes = cached
        }
        if let cached: [UserHighlight] = await UserPersistenceActor.shared.loadEntityCache(name: "highlights", userId: userId) {
            highlights = cached
        }
        if let cached: [BookmarkItem] = await UserPersistenceActor.shared.loadEntityCache(name: "bookmarks", userId: userId) {
            bookmarks = cached
        }

        isLoading = true
        defer { isLoading = false }

        async let sTask: [StudyNote]? = try? Base44Client.shared.listEntities("StudyNote", sort: "-created_date", limit: 200)
        async let nTask: [UserNote]? = try? Base44Client.shared.listEntities("UserNote", sort: "-created_date", limit: 200)
        async let hTask: [UserHighlight]? = try? Base44Client.shared.listEntities("UserHighlight", sort: "-created_date", limit: 200)
        async let bTask: [BookmarkItem]? = try? Base44Client.shared.listEntities("Bookmark", sort: "-created_date", limit: 200)

        let (sn, vn, hs, bs) = await (sTask, nTask, hTask, bTask)
        guard auth.user?.id == userId else { return }
        if let sn {
            studyNotes = sn
            await UserPersistenceActor.shared.saveEntityCache(sn, name: "study_notes", userId: userId)
        }
        if let vn {
            verseNotes = vn
            await UserPersistenceActor.shared.saveEntityCache(vn, name: "notes", userId: userId)
        }
        if let hs {
            highlights = hs
            await UserPersistenceActor.shared.saveEntityCache(hs, name: "highlights", userId: userId)
        }
        if let bs {
            bookmarks = bs
            await UserPersistenceActor.shared.saveEntityCache(bs, name: "bookmarks", userId: userId)
        }
    }
}

// MARK: - Unified Full-Screen Note Reader & Editor (Opens BOTH Study Notes AND Verse Notes!)

enum UnifiedNoteMode {
    case study(StudyNote)
    case verse(UserNote)
}

struct UnifiedNoteDetailView: View {
    let mode: UnifiedNoteMode
    let onStudyUpdated: (StudyNote) -> Void
    let onStudyDeleted: (String) -> Void
    let onVerseUpdated: (UserNote) -> Void
    let onVerseDeleted: (String) -> Void

    @ObservedObject var router = AppRouter.shared
    @ObservedObject var loc = LocalizationManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var isEditing: Bool = false
    @State private var isSaving: Bool = false
    @State private var titleDraft: String = ""
    @State private var contentDraft: String = ""
    @State private var topicDraft: String = "personal_reflection"
    @State private var versesDraft: String = ""

    @State private var studyState: StudyNote?
    @State private var verseState: UserNote?
    @State private var showLexiconSheet: Bool = false
    @State private var toastMsg: String? = nil

    private var es: Bool { loc.language == .es }

    init(
        mode: UnifiedNoteMode,
        onStudyUpdated: @escaping (StudyNote) -> Void,
        onStudyDeleted: @escaping (String) -> Void,
        onVerseUpdated: @escaping (UserNote) -> Void,
        onVerseDeleted: @escaping (String) -> Void
    ) {
        self.mode = mode
        self.onStudyUpdated = onStudyUpdated
        self.onStudyDeleted = onStudyDeleted
        self.onVerseUpdated = onVerseUpdated
        self.onVerseDeleted = onVerseDeleted
        switch mode {
        case .study(let s):
            self._studyState = State(initialValue: s)
            self._verseState = State(initialValue: nil)
        case .verse(let v):
            self._studyState = State(initialValue: nil)
            self._verseState = State(initialValue: v)
        }
    }

    private var displayTitle: String {
        if let s = studyState { return s.title }
        if let v = verseState { return loc.localizedBookRef(v.verse_ref) }
        return ""
    }

    private var displayBody: String {
        if let s = studyState { return s.content }
        if let v = verseState { return v.note_text }
        return ""
    }

    private var linkedVerses: [String] {
        if let s = studyState { return s.related_verses ?? [] }
        if let v = verseState { return [v.verse_ref] }
        return []
    }

    var body: some View {
        Group {
            if isEditing {
                Form {
                    if studyState != nil {
                        Section(es ? "Título y Categoría" : "Title & Category") {
                            TextField(es ? "Título" : "Title", text: $titleDraft)
                            Picker(es ? "Categoría" : "Category", selection: $topicDraft) {
                                Text(es ? "Reflexión Personal" : "Personal Reflection").tag("personal_reflection")
                                Text(es ? "Teología" : "Theology").tag("theology")
                                Text(es ? "Exégesis" : "Exegesis").tag("exegesis")
                            }
                        }
                        Section(es ? "Versículos relacionados" : "Linked Verses") {
                            TextField("Juan 3:16, Romanos 8:28", text: $versesDraft)
                        }
                    } else if let v = verseState {
                        Section(es ? "Versículo vinculado" : "Linked Scripture") {
                            Text(loc.localizedBookRef(v.verse_ref))
                                .foregroundStyle(VeritasPalette.gold)
                        }
                    }

                    Section(es ? "Contenido de la Nota" : "Note Content") {
                        TextEditor(text: $contentDraft)
                            .frame(minHeight: 280)
                    }
                }
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        // Category Badge + Quick Action Bar
                        HStack {
                            Text(studyState != nil
                                 ? (studyState?.topic ?? "study").replacingOccurrences(of: "_", with: " ").capitalized
                                 : (es ? "Nota de Versículo" : "Verse Note"))
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(VeritasPalette.gold.opacity(0.18))
                                .foregroundStyle(VeritasPalette.gold)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            Spacer()
                        }

                        Text(displayTitle)
                            .font(.system(size: 28, weight: .semibold, design: .serif))
                            .foregroundStyle(VeritasPalette.foreground)

                        // Explicit Linked Verse Pills (ONLY opens Bible if the user taps the verse pill!)
                        if !linkedVerses.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(linkedVerses, id: \.self) { ref in
                                        Button {
                                            router.openVerseRef(ref)
                                        } label: {
                                            Label("\(es ? "Leer" : "Read") \(loc.localizedBookRef(ref))", systemImage: "book.open")
                                                .font(.caption.weight(.semibold))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 8)
                                                .foregroundStyle(VeritasPalette.gold)
                                                .veritasFullBleedButton(cornerRadius: 10, fill: VeritasPalette.card)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        Divider().overlay(VeritasPalette.hairline)

                        // Full Readable Note Body
                        Text(.init(displayBody))
                            .font(.system(size: 17, design: .serif))
                            .lineSpacing(7)
                            .foregroundStyle(VeritasPalette.foreground)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if let toastMsg {
                            Label(toastMsg, systemImage: "checkmark.circle.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(VeritasPalette.sage)
                        }

                        // Interconnected World-Class Actions Strip
                        VStack(spacing: 10) {
                            HStack(spacing: 10) {
                                Button {
                                    beginEditing()
                                } label: {
                                    Label(es ? "Editar Nota" : "Edit Note", systemImage: "pencil")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 44)
                                        .background(VeritasPalette.gold)
                                        .foregroundStyle(Color.black)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    showLexiconSheet = true
                                } label: {
                                    Label(es ? "Hebreo / Griego" : "Hebrew / Greek", systemImage: "character.book.closed")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 44)
                                        .foregroundStyle(VeritasPalette.gold)
                                        .veritasFullBleedButton(cornerRadius: 12, fill: VeritasPalette.card)
                                }
                                .buttonStyle(.plain)
                            }

                            HStack(spacing: 10) {
                                Button {
                                    Task { await sendToPrayerJournal() }
                                } label: {
                                    Label(es ? "Enviar a Oración" : "Add to Prayer", systemImage: "heart")
                                        .font(.caption.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 40)
                                        .foregroundStyle(VeritasPalette.foreground)
                                        .veritasFullBleedButton(cornerRadius: 11, fill: VeritasPalette.card, intensity: 0.75)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    presentSystemShareSheet(items: ["\(displayTitle)\n\n\(displayBody)"])
                                } label: {
                                    Label(es ? "Compartir" : "Share", systemImage: "square.and.arrow.up")
                                        .font(.caption.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 40)
                                        .foregroundStyle(VeritasPalette.foreground)
                                        .veritasFullBleedButton(cornerRadius: 11, fill: VeritasPalette.card, intensity: 0.75)
                                }
                                .buttonStyle(.plain)

                                Button(role: .destructive) {
                                    Task { await deleteCurrentNote() }
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.subheadline)
                                        .frame(width: 44, height: 40)
                                        .foregroundStyle(VeritasPalette.softRed)
                                        .veritasFullBleedButton(cornerRadius: 11, fill: VeritasPalette.card, intensity: 0.6)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.top, 12)
                    }
                    .padding(18)
                    .padding(.bottom, 100)
                }
                .background(VeritasPalette.background.ignoresSafeArea())
            }
        }
        .navigationTitle(isEditing ? (es ? "Editar Nota" : "Edit Note") : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isEditing {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isEditing = false
                    } label: {
                        Text(loc.s("cancel"))
                            .font(.subheadline.weight(.medium))
                            .veritasCleanPill(prominent: false, horizontalPadding: 13, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await saveEdits() }
                    } label: {
                        Text(isSaving ? "..." : loc.s("save"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                    .disabled(isSaving || contentDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .sheet(isPresented: $showLexiconSheet) {
            HebrewGreekWordStudySheet(
                verseRef: linkedVerses.first ?? displayTitle,
                verseText: ""
            )
        }
    }

    private func beginEditing() {
        if let s = studyState {
            titleDraft = s.title
            contentDraft = s.content
            topicDraft = s.topic ?? "personal_reflection"
            versesDraft = (s.related_verses ?? []).joined(separator: ", ")
        } else if let v = verseState {
            contentDraft = v.note_text
        }
        isEditing = true
    }

    private func saveEdits() async {
        isSaving = true
        defer { isSaving = false }
        let trimmedBody = contentDraft.trimmingCharacters(in: .whitespacesAndNewlines)

        if let s = studyState {
            let refs = versesDraft.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if let updated: StudyNote = try? await Base44Client.shared.updateEntity("StudyNote", id: s.id, data: [
                "title": titleDraft.trimmingCharacters(in: .whitespacesAndNewlines),
                "content": trimmedBody,
                "topic": topicDraft,
                "related_verses": refs
            ]) {
                studyState = updated
                onStudyUpdated(updated)
                isEditing = false
                toastMsg = es ? "Nota actualizada" : "Note saved"
            }
        } else if let v = verseState {
            if let updated: UserNote = try? await Base44Client.shared.updateEntity("UserNote", id: v.id, data: [
                "note_text": trimmedBody
            ]) {
                verseState = updated
                onVerseUpdated(updated)
                isEditing = false
                toastMsg = es ? "Nota actualizada" : "Note saved"
            }
        }
    }

    private func sendToPrayerJournal() async {
        let payload: [String: Any] = [
            "prayer_text": "\(displayTitle): \(displayBody)",
            "verse_ref": linkedVerses.first ?? "",
            "mood": "grateful",
            "answered": false
        ]
        if let _: PrayerEntry = try? await Base44Client.shared.createEntity("PrayerJournal", data: payload) {
            toastMsg = es ? "Añadido a tu Diario de Oración" : "Added to your Prayer Journal"
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    private func deleteCurrentNote() async {
        if let s = studyState {
            try? await Base44Client.shared.deleteEntity("StudyNote", id: s.id)
            onStudyDeleted(s.id)
        } else if let v = verseState {
            try? await Base44Client.shared.deleteEntity("UserNote", id: v.id)
            onVerseDeleted(v.id)
        }
        dismiss()
    }
}
