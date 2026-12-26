import Foundation

/// On-demand Offline Studio Audio Bible Manager.
/// Downloads natural studio human narration MP3s (`getChapterAudio`) per chapter or per book
/// so users can listen 100% offline with live verse-by-verse highlighting and zero buffering.
@MainActor
final class OfflineAudioManager: ObservableObject {
    static let shared = OfflineAudioManager()

    @Published var isDownloading: Bool = false
    @Published var downloadProgress: Double = 0
    @Published var downloadStatus: String = ""
    @Published var downloadedChapters: Set<String> = [] // "KJV|43|3"
    @Published var totalAudioBytes: Int64 = 0
    @Published var lastError: String? = nil

    private var activeTask: Task<Void, Never>? = nil
    private let fm = FileManager.default

    private var rootDir: URL {
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        var dir = appSupport.appendingPathComponent("VeritasOffline", isDirectory: true)
            .appendingPathComponent("Audio", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? dir.setResourceValues(values)
        }
        return dir
    }

    private init() {
        refreshInventory()
    }

    private nonisolated static func safeTranslation(_ translation: String) -> String {
        var out = ""
        out.reserveCapacity(translation.count)
        for ch in translation.unicodeScalars {
            let v = ch.value
            if (v >= 48 && v <= 57) || (v >= 65 && v <= 90) || (v >= 97 && v <= 122) || v == 95 || v == 45 {
                out.unicodeScalars.append(ch)
            } else {
                out.append("_")
            }
        }
        return out
    }

    private func chapterDir(translation: String, bookNum: Int, chapter: Int, createDir: Bool = false) -> URL {
        let safeTr = Self.safeTranslation(translation)
        let dir = rootDir
            .appendingPathComponent(safeTr, isDirectory: true)
            .appendingPathComponent("\(bookNum)", isDirectory: true)
            .appendingPathComponent("\(chapter)", isDirectory: true)
        if createDir && !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    func localAudioURL(translation: String, bookNum: Int, chapter: Int, verse: Int) -> URL? {
        let file = chapterDir(translation: translation, bookNum: bookNum, chapter: chapter)
            .appendingPathComponent("v\(verse).mp3")
        return fm.fileExists(atPath: file.path) ? file : nil
    }

    func saveAudioData(_ data: Data, translation: String, bookNum: Int, chapter: Int, verse: Int) -> URL? {
        let file = chapterDir(translation: translation, bookNum: bookNum, chapter: chapter, createDir: true)
            .appendingPathComponent("v\(verse).mp3")
        do {
            try data.write(to: file, options: .atomic)
            return file
        } catch {
            return nil
        }
    }

    func isChapterAudioDownloaded(translation: String, bookNum: Int, chapter: Int) -> Bool {
        downloadedChapters.contains("\(Self.safeTranslation(translation))|\(bookNum)|\(chapter)")
    }

    func downloadedAudioChaptersCount(translation: String, book: BibleBook) -> Int {
        (1...book.chapters).filter { isChapterAudioDownloaded(translation: translation, bookNum: book.num, chapter: $0) }.count
    }

    // MARK: - Download Chapter Audio (all verses in chapter)

    func downloadChapterAudio(translation: String, book: BibleBook, chapter: Int, language: AppLanguage) {
        downloadChaptersAudio(translation: translation, book: book, chapters: [chapter], language: language, label: "\(book.localizedName(language)) \(chapter)")
    }

    // MARK: - Download Entire Book Audio (every chapter & verse in book)

    func downloadBookAudio(translation: String, book: BibleBook, language: AppLanguage) {
        let allChapters = Array(1...book.chapters)
        downloadChaptersAudio(translation: translation, book: book, chapters: allChapters, language: language, label: "\(book.localizedName(language)) (\(book.chapters) ch)")
    }

    func cancelDownload() {
        activeTask?.cancel()
        activeTask = nil
        isDownloading = false
        downloadStatus = "Audio download cancelled"
        refreshInventory()
    }

    private func downloadChaptersAudio(translation: String, book: BibleBook, chapters: [Int], language: AppLanguage, label: String) {
        guard AuthManager.shared.isAuthenticated else {
            lastError = "Sign in to download Studio Human Narrator audio."
            AuthManager.shared.showAuthSheet = true
            return
        }

        activeTask?.cancel()
        isDownloading = true
        downloadProgress = 0
        lastError = nil
        downloadStatus = "Preparing audio for \(label)..."

        activeTask = Task { [weak self] in
            guard let self else { return }

            // 1. Ensure Bible text for requested chapters is loaded (offline-first, then Bolls.life)
            var verseJobs: [(Int, BibleVerse)] = []
            for ch in chapters {
                if Task.isCancelled { break }
                let verses: [BibleVerse]
                if let cached = OfflineBibleManager.shared.loadLocalChapter(translation: translation, bookNum: book.num, chapter: ch) {
                    verses = cached
                } else if let fetched = try? await Base44Client.shared.fetchBollsChapter(bookNum: book.num, chapter: ch, translation: translation) {
                    OfflineBibleManager.shared.saveLocalChapter(translation: translation, bookNum: book.num, chapter: ch, verses: fetched)
                    verses = fetched
                } else {
                    verses = []
                }
                for v in verses {
                    verseJobs.append((ch, v))
                }
            }

            let totalVerses = max(verseJobs.count, 1)
            var completed = 0
            var succeeded = 0
            var failed = 0
            let concurrency = 3

            for chunkStart in stride(from: 0, to: verseJobs.count, by: concurrency) {
                if Task.isCancelled { break }
                let chunkEnd = min(chunkStart + concurrency, verseJobs.count)
                let slice = Array(verseJobs[chunkStart..<chunkEnd])

                let chunkSucceeded = await withTaskGroup(of: Bool.self, returning: Int.self) { group in
                    for (ch, verse) in slice {
                        group.addTask {
                            if await MainActor.run(body: { self.localAudioURL(translation: translation, bookNum: book.num, chapter: ch, verse: verse.verse) != nil }) {
                                return true
                            }
                            let cleanText = Base44Client.cleanBollsText(verse.text)
                            guard !cleanText.isEmpty else { return true }
                            do {
                                let res: ChapterAudioResponse = try await Base44Client.shared.invokeFunction("getChapterAudio", payload: [
                                    "book": book.name,
                                    "chapter": ch,
                                    "translation": translation,
                                    "text": String(cleanText.prefix(1400)),
                                    "language": language.rawValue
                                ])
                                if let urlStr = res.audio_url, let remoteURL = URL(string: urlStr) {
                                    let (mp3Data, _) = try await URLSession.shared.data(from: remoteURL)
                                    let saved = await MainActor.run {
                                        self.saveAudioData(mp3Data, translation: translation, bookNum: book.num, chapter: ch, verse: verse.verse) != nil
                                    }
                                    return saved
                                }
                                return false
                            } catch {
                                return false
                            }
                        }
                    }
                    var okCount = 0
                    for await ok in group {
                        if ok { okCount += 1 }
                    }
                    return okCount
                }

                succeeded += chunkSucceeded
                failed += (slice.count - chunkSucceeded)
                completed += slice.count
                self.downloadProgress = Double(completed) / Double(totalVerses)
                self.downloadStatus = "\(label): \(completed) / \(totalVerses) verses"
            }

            self.isDownloading = false
            if !Task.isCancelled {
                if succeeded == 0 && !verseJobs.isEmpty {
                    self.lastError = "Audio download failed for \(label). Please check your connection and try again."
                    self.downloadStatus = "Download failed"
                } else if failed > 0 {
                    self.lastError = "Downloaded \(succeeded)/\(verseJobs.count) verses (\(failed) could not be fetched)."
                    self.downloadStatus = "Partially downloaded: \(label)"
                } else {
                    self.downloadStatus = "Audio ready offline: \(label)"
                }
            }
            self.refreshInventory()
        }
    }

    // MARK: - Storage & Deletion

    func deleteBookAudio(translation: String, book: BibleBook) {
        let safeTr = Self.safeTranslation(translation)
        let dir = rootDir.appendingPathComponent(safeTr, isDirectory: true).appendingPathComponent("\(book.num)", isDirectory: true)
        downloadedChapters = downloadedChapters.filter { !$0.hasPrefix("\(safeTr)|\(book.num)|") }
        Task.detached(priority: .utility) {
            try? FileManager.default.removeItem(at: dir)
            await MainActor.run { self.refreshInventory() }
        }
    }

    func deleteAllAudio() {
        let root = rootDir
        downloadedChapters = []
        totalAudioBytes = 0
        Task.detached(priority: .utility) {
            try? FileManager.default.removeItem(at: root)
            await MainActor.run { self.refreshInventory() }
        }
    }

    func refreshInventory() {
        let root = rootDir
        Task.detached(priority: .utility) { [weak self] in
            let fm = FileManager.default
            var chapters = Set<String>()
            var bytes: Int64 = 0

            if let trDirs = try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) {
                for trDir in trDirs where trDir.hasDirectoryPath {
                    let tr = trDir.lastPathComponent
                    if let bookDirs = try? fm.contentsOfDirectory(at: trDir, includingPropertiesForKeys: nil) {
                        for bookDir in bookDirs where bookDir.hasDirectoryPath {
                            let bNum = bookDir.lastPathComponent
                            if let chDirs = try? fm.contentsOfDirectory(at: bookDir, includingPropertiesForKeys: nil) {
                                for chDir in chDirs where chDir.hasDirectoryPath {
                                    let chNum = chDir.lastPathComponent
                                    if let files = try? fm.contentsOfDirectory(at: chDir, includingPropertiesForKeys: [.fileSizeKey]) {
                                        let mp3s = files.filter { $0.pathExtension == "mp3" }
                                        if !mp3s.isEmpty {
                                            chapters.insert("\(tr)|\(bNum)|\(chNum)")
                                            for f in mp3s {
                                                if let sz = try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                                                    bytes += Int64(sz)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            let finalChapters = chapters
            let finalBytes = bytes
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.downloadedChapters = finalChapters
                self.totalAudioBytes = finalBytes
            }
        }
    }

    var formattedStorageSize: String {
        ByteCountFormatter.string(fromByteCount: totalAudioBytes, countStyle: .file)
    }
}
