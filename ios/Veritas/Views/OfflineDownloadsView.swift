import SwiftUI

struct OfflineDownloadsView: View {
    @ObservedObject var bibleMgr = OfflineBibleManager.shared
    @ObservedObject var audioMgr = OfflineAudioManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var translationStore = TranslationStore.shared

    @State private var mode: String = "text" // text | audio
    @State private var selectedTranslation: String = AppRouter.shared.readerTranslation
    @State private var searchBook: String = ""
    @State private var quickChapterBook: String = "John"
    @State private var quickChapterNum: Int = 3

    private var filteredBooks: [BibleBook] {
        guard !searchBook.isEmpty else { return BibleCatalog.books }
        return BibleCatalog.books.filter {
            $0.name.localizedCaseInsensitiveContains(searchBook) ||
            $0.localizedName(loc.language).localizedCaseInsensitiveContains(searchBook)
        }
    }

    var body: some View {
        List {
            // Mode & Translation selector
            Section {
                Picker("Download Type", selection: $mode) {
                    Text("Bible Text").tag("text")
                    Text("Audio Bible").tag("audio")
                }
                .pickerStyle(.segmented)

                Picker("Translation", selection: $selectedTranslation) {
                    ForEach(translationStore.translations) { tr in
                        Text("\(tr.code) — \(tr.name)").tag(tr.code)
                    }
                }
            }

            if mode == "text" {
                bibleTextSections
            } else {
                audioBibleSections
            }
        }
        .searchable(text: $searchBook, prompt: "Filter books...")
        .navigationTitle("Offline Downloads")
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            selectedTranslation = router.readerTranslation
            bibleMgr.refreshInventory()
            audioMgr.refreshInventory()
        }
    }

    // MARK: - Offline Bible Text Sections

    @ViewBuilder
    private var bibleTextSections: some View {
        if bibleMgr.isDownloading || !bibleMgr.downloadStatus.isEmpty {
            Section("Download Status") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(bibleMgr.downloadStatus)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(VeritasPalette.foreground)
                        Spacer()
                        if bibleMgr.isDownloading {
                            Button("Cancel", role: .destructive) { bibleMgr.cancelDownload() }
                                .font(.caption.weight(.semibold))
                        }
                    }
                    if bibleMgr.isDownloading {
                        ProgressView(value: bibleMgr.downloadProgress)
                            .tint(VeritasPalette.gold)
                    }
                }
                .padding(.vertical, 4)
            }
        }

        Section("Quick Bulk Download (\(selectedTranslation))") {
            Button {
                bibleMgr.downloadFullTranslation(selectedTranslation)
            } label: {
                Label("Download Entire Bible (66 Books · 1,189 ch)", systemImage: "arrow.down.circle.fill")
                    .foregroundStyle(VeritasPalette.gold)
            }
            .disabled(bibleMgr.isDownloading)

            Button {
                bibleMgr.downloadTestament(translation: selectedTranslation, testament: "NT")
            } label: {
                Label("Download New Testament (27 Books · 260 ch)", systemImage: "book.closed.fill")
            }
            .disabled(bibleMgr.isDownloading)

            Button {
                bibleMgr.downloadTestament(translation: selectedTranslation, testament: "OT")
            } label: {
                Label("Download Old Testament (39 Books · 929 ch)", systemImage: "books.vertical.fill")
            }
            .disabled(bibleMgr.isDownloading)
        }

        if !bibleMgr.downloadedChapterCounts.isEmpty {
            Section("Downloaded Bibles · \(bibleMgr.formattedStorageSize)") {
                ForEach(bibleMgr.downloadedChapterCounts.keys.sorted(), id: \.self) { tr in
                    let count = bibleMgr.downloadedChapterCounts[tr] ?? 0
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr).font(.headline)
                            Text("\(count) / 1,189 chapters stored offline")
                                .font(.caption)
                                .foregroundStyle(VeritasPalette.muted)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            bibleMgr.deleteTranslation(tr)
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
        }

        Section("Download Individual Books (\(selectedTranslation))") {
            ForEach(filteredBooks) { book in
                let done = bibleMgr.downloadedChaptersInBook(translation: selectedTranslation, book: book)
                let complete = done >= book.chapters
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(book.localizedName(loc.language))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(VeritasPalette.foreground)
                        Text("\(done) / \(book.chapters) chapters offline")
                            .font(.caption2)
                            .foregroundStyle(complete ? VeritasPalette.sage : VeritasPalette.muted)
                    }
                    Spacer()
                    if complete {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(VeritasPalette.sage)
                        Button(role: .destructive) {
                            bibleMgr.deleteBook(translation: selectedTranslation, book: book)
                        } label: {
                            Image(systemName: "trash").font(.caption)
                        }
                    } else {
                        Button {
                            bibleMgr.downloadBook(translation: selectedTranslation, book: book)
                        } label: {
                            Image(systemName: "arrow.down.circle")
                                .font(.title3)
                                .foregroundStyle(VeritasPalette.gold)
                        }
                        .disabled(bibleMgr.isDownloading)
                    }
                }
            }
        }
    }

    // MARK: - Offline Studio Audio Sections

    @ViewBuilder
    private var audioBibleSections: some View {
        if audioMgr.isDownloading || !audioMgr.downloadStatus.isEmpty {
            Section("Audio Download Status") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(audioMgr.downloadStatus)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(VeritasPalette.foreground)
                        Spacer()
                        if audioMgr.isDownloading {
                            Button("Cancel", role: .destructive) { audioMgr.cancelDownload() }
                                .font(.caption.weight(.semibold))
                        }
                    }
                    if audioMgr.isDownloading {
                        ProgressView(value: audioMgr.downloadProgress)
                            .tint(VeritasPalette.gold)
                    }
                }
                .padding(.vertical, 4)
            }
        }

        if let err = audioMgr.lastError {
            Section {
                Text(err).font(.footnote).foregroundStyle(VeritasPalette.softRed)
            }
        }

        // Download a specific Chapter's Studio Audio
        Section("Download Specific Chapter Audio") {
            let chosenBook = BibleCatalog.book(named: quickChapterBook)
            Picker("Book", selection: $quickChapterBook) {
                ForEach(BibleCatalog.books) { b in
                    Text(b.localizedName(loc.language)).tag(b.name)
                }
            }
            .onChange(of: quickChapterBook) { _, _ in
                quickChapterNum = min(quickChapterNum, BibleCatalog.book(named: quickChapterBook).chapters)
            }

            Stepper("Chapter \(quickChapterNum)", value: $quickChapterNum, in: 1...chosenBook.chapters)

            Button {
                audioMgr.downloadChapterAudio(
                    translation: selectedTranslation,
                    book: chosenBook,
                    chapter: quickChapterNum,
                    language: loc.language
                )
            } label: {
                let saved = audioMgr.isChapterAudioDownloaded(translation: selectedTranslation, bookNum: chosenBook.num, chapter: quickChapterNum)
                Label(
                    saved ? "Chapter Audio Ready Offline" : "Download \(chosenBook.localizedName(loc.language)) \(quickChapterNum) Audio",
                    systemImage: saved ? "checkmark.circle.fill" : "arrow.down.circle.fill"
                )
                .foregroundStyle(saved ? VeritasPalette.sage : VeritasPalette.gold)
            }
            .disabled(audioMgr.isDownloading)
        }

        Section("Audio Storage · \(audioMgr.formattedStorageSize)") {
            HStack {
                Text("Downloaded Audio Chapters")
                Spacer()
                Text("\(audioMgr.downloadedChapters.count)")
                    .foregroundStyle(VeritasPalette.gold)
                    .fontWeight(.semibold)
            }
            if !audioMgr.downloadedChapters.isEmpty {
                Button("Remove All Downloaded Audio", role: .destructive) {
                    audioMgr.deleteAllAudio()
                }
            }
        }

        Section("Download Studio Audio by Book (\(selectedTranslation))") {
            ForEach(filteredBooks) { book in
                let done = audioMgr.downloadedAudioChaptersCount(translation: selectedTranslation, book: book)
                let complete = done >= book.chapters
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(book.localizedName(loc.language))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(VeritasPalette.foreground)
                        Text("\(done) / \(book.chapters) chapters audio offline")
                            .font(.caption2)
                            .foregroundStyle(complete ? VeritasPalette.sage : VeritasPalette.muted)
                    }
                    Spacer()
                    if complete {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(VeritasPalette.sage)
                        Button(role: .destructive) {
                            audioMgr.deleteBookAudio(translation: selectedTranslation, book: book)
                        } label: {
                            Image(systemName: "trash").font(.caption)
                        }
                    } else {
                        Button {
                            audioMgr.downloadBookAudio(translation: selectedTranslation, book: book, language: loc.language)
                        } label: {
                            Image(systemName: "headphones.circle")
                                .font(.title3)
                                .foregroundStyle(VeritasPalette.gold)
                        }
                        .disabled(audioMgr.isDownloading)
                    }
                }
            }
        }
    }
}

// MARK: - Audio Bible Studio (Native Equivalent of Original AudioDashboard.jsx)

struct AudioBibleStudioView: View {
    @ObservedObject var audio = AudioPlayerManager.shared
    @ObservedObject var offlineAudio = OfflineAudioManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var loc = LocalizationManager.shared

    @State private var loadingPlaylistId: String? = nil

    private var es: Bool { loc.language == .es }

    private struct AudioPlaylistItem: Identifiable {
        let id: String
        let titleEN: String
        let titleES: String
        let subtitleEN: String
        let subtitleES: String
        let book: String
        let chapter: Int
        let photo: String
    }

    private let playlists: [AudioPlaylistItem] = [
        AudioPlaylistItem(id: "ps23", titleEN: "Psalms of Peace", titleES: "Salmos de Paz", subtitleEN: "Psalm 23 · Rest & Assurance", subtitleES: "Salmo 23 · Descanso y Confianza", book: "Psalms", chapter: 23, photo: "stillwaters"),
        AudioPlaylistItem(id: "john1", titleEN: "The Living Word", titleES: "El Verbo Vivo", subtitleEN: "John 1 · In the Beginning", subtitleES: "Juan 1 · En el Principio", book: "John", chapter: 1, photo: "sunrise"),
        AudioPlaylistItem(id: "rom8", titleEN: "More Than Conquerors", titleES: "Más Que Vencedores", subtitleEN: "Romans 8 · Life in the Spirit", subtitleES: "Romanos 8 · Vida en el Espíritu", book: "Romans", chapter: 8, photo: "mountains"),
        AudioPlaylistItem(id: "prov3", titleEN: "Morning Wisdom", titleES: "Sabiduría Matutina", subtitleEN: "Proverbs 3 · Trust in the Lord", subtitleES: "Proverbios 3 · Confía en el Señor", book: "Proverbs", chapter: 3, photo: "forest"),
        AudioPlaylistItem(id: "matt5", titleEN: "Sermon on the Mount", titleES: "Sermón del Monte", subtitleEN: "Matthew 5 · The Beatitudes", subtitleES: "Mateo 5 · Las Bienaventuranzas", book: "Matthew", chapter: 5, photo: "valley"),
        AudioPlaylistItem(id: "gen1", titleEN: "Creation Dawn", titleES: "Alba de la Creación", subtitleEN: "Genesis 1 · Let There Be Light", subtitleES: "Génesis 1 · Sea la Luz", book: "Genesis", chapter: 1, photo: "starfield")
    ]

    private let sleepOptions = [0, 5, 10, 15, 30, 45, 60]
    private let speeds: [Float] = [0.75, 0.9, 1.0, 1.15, 1.25, 1.5]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                // Now Playing Studio Card
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Label(es ? "ESTUDIO DE AUDIO" : "STUDIO NARRATION", systemImage: "waveform")
                            .font(.caption.weight(.bold))
                            .tracking(1.3)
                            .foregroundStyle(VeritasPalette.gold)
                        Spacer()
                        if audio.sleepTimerMinutes > 0 {
                            Label("\(audio.sleepTimerMinutes)m", systemImage: "moon.zzz.fill")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(VeritasPalette.gold.opacity(0.18))
                                .foregroundStyle(VeritasPalette.gold)
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        }
                    }

                    Text(audio.currentTitle.isEmpty ? (es ? "Elige un capítulo para escuchar" : "Choose a chapter to begin listening") : audio.currentTitle)
                        .font(.system(size: 22, weight: .semibold, design: .serif))
                        .foregroundStyle(VeritasPalette.foreground)

                    if let v = audio.activeVerseNumber, (audio.isPlaying || audio.isLoading) {
                        Text("\(es ? "Versículo" : "Verse") \(v) · \(audio.narratorLabel)")
                            .font(.caption)
                            .foregroundStyle(VeritasPalette.muted)
                    }

                    HStack(spacing: 12) {
                        Button { audio.skipPreviousVerse() } label: {
                            Image(systemName: "backward.fill")
                                .frame(width: 44, height: 44)
                                .foregroundStyle(VeritasPalette.foreground)
                                .veritasFullBleedButton(cornerRadius: 12, fill: VeritasPalette.surface)
                        }
                        .buttonStyle(.plain)

                        Button {
                            if audio.isPlaying || audio.activeVerseNumber != nil {
                                audio.togglePlayPause()
                            } else {
                                Task { await playPassage(book: router.readerBook, chapter: router.readerChapter, id: "current") }
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: audio.isPlaying ? "pause.fill" : "play.fill")
                                Text(audio.isPlaying ? loc.s("pause") : loc.s("listen"))
                                    .font(.subheadline.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(VeritasPalette.gold)
                            .foregroundStyle(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button { audio.skipNextVerse() } label: {
                            Image(systemName: "forward.fill")
                                .frame(width: 44, height: 44)
                                .foregroundStyle(VeritasPalette.foreground)
                                .veritasFullBleedButton(cornerRadius: 12, fill: VeritasPalette.surface)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .veritasFullBleedButton(cornerRadius: 18, fill: VeritasPalette.card)

                // Speed & Sleep Timer Controls
                VStack(alignment: .leading, spacing: 10) {
                    Text(es ? "VELOCIDAD DE NARRACIÓN" : "NARRATION SPEED")
                        .font(.caption2.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(VeritasPalette.muted)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(speeds, id: \.self) { rate in
                                let active = abs(audio.playbackRate - rate) < 0.01
                                Button(String(format: "%.2gx", rate)) {
                                    audio.setRate(rate)
                                }
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 13).padding(.vertical, 8)
                                .background(active ? VeritasPalette.gold : VeritasPalette.card)
                                .foregroundStyle(active ? Color.black : VeritasPalette.foreground)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(VeritasGoldPulseOverlay(cornerRadius: 10, intensity: active ? 0 : 0.78))
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Text(es ? "TEMPORIZADOR DE SUEÑO" : "SLEEP TIMER")
                        .font(.caption2.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(VeritasPalette.muted)
                        .padding(.top, 6)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(sleepOptions, id: \.self) { mins in
                                let active = audio.sleepTimerMinutes == mins
                                Button(mins == 0 ? (es ? "Apagado" : "Off") : "\(mins) min") {
                                    audio.setSleepTimer(minutes: mins)
                                }
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 13).padding(.vertical, 8)
                                .background(active ? VeritasPalette.gold : VeritasPalette.card)
                                .foregroundStyle(active ? Color.black : VeritasPalette.foreground)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(VeritasGoldPulseOverlay(cornerRadius: 10, intensity: active ? 0 : 0.78))
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Curated 1-Tap Audio Playlists
                VStack(alignment: .leading, spacing: 12) {
                    Text(es ? "LISTAS DE ESCUCHA CURADAS" : "CURATED AUDIO PLAYLISTS")
                        .font(.caption2.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(VeritasPalette.muted)

                    ForEach(playlists) { item in
                        Button {
                            Task { await playPassage(book: item.book, chapter: item.chapter, id: item.id) }
                        } label: {
                            VeritasPhotoCard(photo: item.photo, watermarkIcon: "headphones", watermarkSize: 58, cornerRadius: 16) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(es ? item.titleES : item.titleEN)
                                            .font(.system(size: 18, weight: .semibold, design: .serif))
                                            .foregroundStyle(Color.white)
                                        Text(es ? item.subtitleES : item.subtitleEN)
                                            .font(.caption)
                                            .foregroundStyle(Color.white.opacity(0.82))
                                    }
                                    Spacer()
                                    if loadingPlaylistId == item.id {
                                        ProgressView().tint(VeritasPalette.gold)
                                    } else {
                                        Image(systemName: "play.fill")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(Color.black)
                                            .frame(width: 34, height: 34)
                                            .background(VeritasPalette.gold)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    }
                                }
                                .padding(16)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Direct Offline Audio Manager Link
                NavigationLink {
                    OfflineDownloadsView()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.title3)
                            .foregroundStyle(VeritasPalette.gold)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(loc.s("offlineBiblesAudio"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(VeritasPalette.foreground)
                            Text("\(offlineAudio.downloadedChapters.count) \(es ? "capítulos en audio sin conexión" : "offline audio chapters") · \(offlineAudio.formattedStorageSize)")
                                .font(.caption)
                                .foregroundStyle(VeritasPalette.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(VeritasPalette.gold)
                    }
                    .padding(15)
                    .veritasFullBleedButton(cornerRadius: 15, fill: VeritasPalette.card)
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .padding(.bottom, 100)
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .navigationTitle(es ? "Estudio de Audio" : "Audio Bible Studio")
        .navigationBarTitleDisplayMode(.large)
    }

    private func playPassage(book: String, chapter: Int, id: String) async {
        loadingPlaylistId = id
        defer { loadingPlaylistId = nil }
        let bookObj = BibleCatalog.book(named: book)
        let tr = router.readerTranslation
        let verses: [BibleVerse]
        if let local = OfflineBibleManager.shared.loadLocalChapter(translation: tr, bookNum: bookObj.num, chapter: chapter), !local.isEmpty {
            verses = local
        } else if let remote = try? await Base44Client.shared.fetchBollsChapter(bookNum: bookObj.num, chapter: chapter, translation: tr), !remote.isEmpty {
            verses = remote
        } else {
            return
        }
        await audio.playChapter(book: bookObj.name, chapter: chapter, translation: tr, verses: verses, language: loc.language)
    }
}
