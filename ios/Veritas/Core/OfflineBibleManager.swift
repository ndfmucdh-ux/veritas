import Foundation

/// High-performance on-demand Offline Bible Text manager.
/// Supports instant chapter caching plus downloading single chapters, individual books,
/// Old/New Testaments, or complete 66-book Bible translations using concurrent Swift TaskGroups.
@MainActor
final class OfflineBibleManager: ObservableObject {
    static let shared = OfflineBibleManager()

    @Published var isDownloading: Bool = false
    @Published var downloadProgress: Double = 0
    @Published var downloadStatus: String = ""
    @Published var downloadedChapterCounts: [String: Int] = [:] // translation -> chapter count
    @Published var downloadedChapterKeys: Set<String> = []      // "safeTr|bookNum|chapter" for O(1) UI checks
    @Published var totalStorageBytes: Int64 = 0

    private var activeTask: Task<Void, Never>? = nil
    private let fm = FileManager.default
    private let decoder = JSONDecoder()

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

    private nonisolated static func resolveRootDir() -> URL {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        var dir = appSupport.appendingPathComponent("VeritasOffline", isDirectory: true)
            .appendingPathComponent("Bibles", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? dir.setResourceValues(values)
        }
        return dir
    }

    private var rootDir: URL { Self.resolveRootDir() }

    private init() {
        refreshInventory()
    }

    private nonisolated static func chapterURL(root: URL, translation: String, bookNum: Int, chapter: Int, createDir: Bool = false) -> URL {
        let safeTr = safeTranslation(translation)
        let trDir = root.appendingPathComponent(safeTr, isDirectory: true)
        if createDir && !FileManager.default.fileExists(atPath: trDir.path) {
            try? FileManager.default.createDirectory(at: trDir, withIntermediateDirectories: true)
        }
        return trDir.appendingPathComponent("\(bookNum)_\(chapter).json")
    }

    private func chapterKey(translation: String, bookNum: Int, chapter: Int) -> String {
        "\(Self.safeTranslation(translation))|\(bookNum)|\(chapter)"
    }

    // MARK: - Instant O(1) Offline Read / Write

    func isChapterDownloaded(translation: String, bookNum: Int, chapter: Int) -> Bool {
        let key = chapterKey(translation: translation, bookNum: bookNum, chapter: chapter)
        if downloadedChapterKeys.contains(key) { return true }
        let url = Self.chapterURL(root: rootDir, translation: translation, bookNum: bookNum, chapter: chapter)
        if fm.fileExists(atPath: url.path) {
            downloadedChapterKeys.insert(key)
            return true
        }
        return false
    }

    func downloadedChaptersInBook(translation: String, book: BibleBook) -> Int {
        let safeTr = Self.safeTranslation(translation)
        var count = 0
        for ch in 1...book.chapters {
            if downloadedChapterKeys.contains("\(safeTr)|\(book.num)|\(ch)") {
                count += 1
            }
        }
        return count
    }

    func loadLocalChapter(translation: String, bookNum: Int, chapter: Int) -> [BibleVerse]? {
        let url = Self.chapterURL(root: rootDir, translation: translation, bookNum: bookNum, chapter: chapter)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode([BibleVerse].self, from: data)
    }

    func saveLocalChapter(translation: String, bookNum: Int, chapter: Int, verses: [BibleVerse]) {
        guard !verses.isEmpty else { return }
        let key = chapterKey(translation: translation, bookNum: bookNum, chapter: chapter)
        downloadedChapterKeys.insert(key)
        let safeTr = Self.safeTranslation(translation)
        downloadedChapterCounts[safeTr] = max(downloadedChapterCounts[safeTr] ?? 0, 1)
        let root = rootDir
        Task.detached(priority: .utility) {
            let url = Self.chapterURL(root: root, translation: translation, bookNum: bookNum, chapter: chapter, createDir: true)
            if let data = try? JSONEncoder().encode(verses) {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    // MARK: - On-Demand Downloaders (Chapter / Book / Testament / Full Bible)

    func downloadChapter(translation: String, book: BibleBook, chapter: Int) async -> Bool {
        if isChapterDownloaded(translation: translation, bookNum: book.num, chapter: chapter) {
            return true
        }
        do {
            let verses = try await Base44Client.shared.fetchBollsChapter(bookNum: book.num, chapter: chapter, translation: translation)
            guard !verses.isEmpty else { return false }
            saveLocalChapter(translation: translation, bookNum: book.num, chapter: chapter, verses: verses)
            refreshInventory()
            return true
        } catch {
            return false
        }
    }

    func downloadBook(translation: String, book: BibleBook) {
        let items = (1...book.chapters).map { (book, $0) }
        startBatchDownload(translation: translation, label: "\(book.name) (\(translation))", items: items)
    }

    func downloadTestament(translation: String, testament: String) {
        let books = BibleCatalog.books.filter { $0.testament == testament }
        let items = books.flatMap { b in (1...b.chapters).map { (b, $0) } }
        let title = testament == "OT" ? "Old Testament (\(translation))" : "New Testament (\(translation))"
        startBatchDownload(translation: translation, label: title, items: items)
    }

    func downloadFullTranslation(_ translation: String) {
        let items = BibleCatalog.books.flatMap { b in (1...b.chapters).map { (b, $0) } }
        startBatchDownload(translation: translation, label: "Full Bible (\(translation))", items: items)
    }

    func cancelDownload() {
        activeTask?.cancel()
        activeTask = nil
        isDownloading = false
        downloadStatus = "Download cancelled"
        refreshInventory()
    }

    private func startBatchDownload(translation: String, label: String, items: [(BibleBook, Int)]) {
        activeTask?.cancel()
        isDownloading = true
        downloadProgress = 0
        downloadStatus = "Preparing \(label)..."

        let total = max(items.count, 1)
        activeTask = Task { [weak self] in
            guard let self else { return }
            var completed = 0
            let batchSize = 8

            for chunkStart in stride(from: 0, to: items.count, by: batchSize) {
                if Task.isCancelled { break }
                let chunkEnd = min(chunkStart + batchSize, items.count)
                let slice = Array(items[chunkStart..<chunkEnd])

                await withTaskGroup(of: Void.self) { group in
                    for (book, ch) in slice {
                        group.addTask {
                            if await MainActor.run(body: { self.isChapterDownloaded(translation: translation, bookNum: book.num, chapter: ch) }) {
                                return
                            }
                            if let verses = try? await Base44Client.shared.fetchBollsChapter(bookNum: book.num, chapter: ch, translation: translation),
                               !verses.isEmpty {
                                await MainActor.run {
                                    self.saveLocalChapter(translation: translation, bookNum: book.num, chapter: ch, verses: verses)
                                }
                            }
                        }
                    }
                }

                completed += slice.count
                self.downloadProgress = Double(completed) / Double(total)
                self.downloadStatus = "\(label): \(completed) / \(total) chapters"
            }

            self.isDownloading = false
            if !Task.isCancelled {
                self.downloadStatus = "Downloaded \(label)"
            }
            self.refreshInventory()
        }
    }

    // MARK: - Storage Management

    func deleteTranslation(_ translation: String) {
        let safeTr = Self.safeTranslation(translation)
        let dir = rootDir.appendingPathComponent(safeTr, isDirectory: true)
        downloadedChapterCounts.removeValue(forKey: safeTr)
        downloadedChapterKeys = downloadedChapterKeys.filter { !$0.hasPrefix("\(safeTr)|") }
        Task.detached(priority: .utility) {
            try? FileManager.default.removeItem(at: dir)
            await MainActor.run { self.refreshInventory() }
        }
    }

    func deleteBook(translation: String, book: BibleBook) {
        let safeTr = Self.safeTranslation(translation)
        let root = rootDir
        for ch in 1...book.chapters {
            downloadedChapterKeys.remove("\(safeTr)|\(book.num)|\(ch)")
        }
        Task.detached(priority: .utility) {
            let fm = FileManager.default
            for ch in 1...book.chapters {
                try? fm.removeItem(at: Self.chapterURL(root: root, translation: translation, bookNum: book.num, chapter: ch))
            }
            await MainActor.run { self.refreshInventory() }
        }
    }

    func refreshInventory() {
        let root = rootDir
        Task.detached(priority: .utility) { [weak self] in
            let fm = FileManager.default
            var counts: [String: Int] = [:]
            var keys = Set<String>()
            var bytes: Int64 = 0
            if let trDirs = try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) {
                for trDir in trDirs where trDir.hasDirectoryPath {
                    let trName = trDir.lastPathComponent
                    if let files = try? fm.contentsOfDirectory(at: trDir, includingPropertiesForKeys: [.fileSizeKey]) {
                        let jsonFiles = files.filter { $0.pathExtension == "json" }
                        if !jsonFiles.isEmpty {
                            counts[trName] = jsonFiles.count
                            for f in jsonFiles {
                                let stem = f.deletingPathExtension().lastPathComponent
                                let parts = stem.split(separator: "_")
                                if parts.count == 2 {
                                    keys.insert("\(trName)|\(parts[0])|\(parts[1])")
                                }
                                if let sz = try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                                    bytes += Int64(sz)
                                }
                            }
                        }
                    }
                }
            }
            let finalCounts = counts
            let finalKeys = keys
            let finalBytes = bytes
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.downloadedChapterCounts = finalCounts
                self.downloadedChapterKeys = finalKeys
                self.totalStorageBytes = finalBytes
            }
        }
    }

    var formattedStorageSize: String {
        ByteCountFormatter.string(fromByteCount: totalStorageBytes, countStyle: .file)
    }
}
