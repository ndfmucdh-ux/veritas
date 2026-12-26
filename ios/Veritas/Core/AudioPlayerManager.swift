import AVFoundation
import Foundation

/// Verse-by-verse Audio Bible engine powered by Base44's studio human narrator (`getChapterAudio` / OpenAI cedar voice)
/// with lookahead pre-fetching for seamless playback and real-time `activeVerseNumber` tracking.
@MainActor
final class AudioPlayerManager: NSObject, ObservableObject {
    static let shared = AudioPlayerManager()

    @Published var isPlaying: Bool = false
    @Published var isLoading: Bool = false
    @Published var currentTitle: String = ""
    @Published var narratorLabel: String = ""
    @Published var playbackRate: Float = {
        let saved = UserDefaults.standard.float(forKey: "veritas_audio_rate")
        return (saved >= 0.5 && saved <= 2.0) ? saved : 1.0
    }() {
        didSet {
            UserDefaults.standard.set(playbackRate, forKey: "veritas_audio_rate")
            if let player = avPlayer, isPlaying {
                player.rate = playbackRate
            }
            UserProfileSyncManager.shared.persistCurrentState(syncToCloud: false)
        }
    }
    @Published var activeBook: String = ""
    @Published var activeChapter: Int = 0
    @Published var activeVerseNumber: Int? = nil
    @Published var errorMessage: String? = nil
    @Published var sleepTimerMinutes: Int = 0

    private var sleepTimerTask: Task<Void, Never>? = nil

    private var queue: [BibleVerse] = []
    private var currentIndex: Int = 0
    private var currentTranslation: String = "KJV"
    private var currentLanguage: AppLanguage = .en
    private var prefetchedURLs: [Int: URL] = [:]
    private var prefetchTask: Task<Void, Never>? = nil
    private var playbackTask: Task<Void, Never>? = nil

    private var avPlayer: AVPlayer?
    private let synthesizer = AVSpeechSynthesizer()
    private var endObserver: Any?
    private var failObserver: Any?
    private var interruptionObserver: Any?
    private var routeObserver: Any?
    private var playbackToken = UUID()
    private var isPausedByUser: Bool = false

    private override init() {
        super.init()
        synthesizer.delegate = self
        setupAudioSessionNotifications()
    }

    private func setupAudioSessionNotifications() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let info = note.userInfo,
                  let typeVal = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeVal) else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                if type == .began && self.isPlaying {
                    self.avPlayer?.pause()
                    if self.synthesizer.isSpeaking && !self.synthesizer.isPaused {
                        self.synthesizer.pauseSpeaking(at: .word)
                    }
                    self.isPlaying = false
                }
            }
        }
        routeObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let info = note.userInfo,
                  let reasonVal = info[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  let reason = AVAudioSession.RouteChangeReason(rawValue: reasonVal),
                  reason == .oldDeviceUnavailable else { return }
            Task { @MainActor [weak self] in
                guard let self, self.isPlaying else { return }
                self.isPausedByUser = true
                self.avPlayer?.pause()
                if self.synthesizer.isSpeaking { self.synthesizer.pauseSpeaking(at: .word) }
                self.isPlaying = false
            }
        }
    }

    func isActiveVerse(book: String, chapter: Int, verse: Int) -> Bool {
        (isPlaying || isLoading) && activeBook == book && activeChapter == chapter && activeVerseNumber == verse
    }

    func playChapter(
        book: String,
        chapter: Int,
        translation: String,
        verses: [BibleVerse],
        language: AppLanguage,
        startingAtVerse: Int? = nil
    ) async {
        stop()
        guard !verses.isEmpty else { return }

        queue = verses
        activeBook = book
        activeChapter = chapter
        currentTranslation = translation
        currentLanguage = language
        currentTitle = "\(BibleCatalog.book(named: book).localizedName(language)) \(chapter) (\(translation))"
        isPausedByUser = false
        errorMessage = nil

        if let startV = startingAtVerse, let idx = verses.firstIndex(where: { $0.verse == startV }) {
            currentIndex = idx
        } else {
            currentIndex = 0
        }

        playVerseAtIndex(currentIndex)
    }

    private func playVerseAtIndex(_ index: Int) {
        guard index >= 0, index < queue.count else {
            stop()
            return
        }
        currentIndex = index
        let verse = queue[index]
        activeVerseNumber = verse.verse
        isLoading = true

        playbackTask?.cancel()
        playbackTask = Task { [weak self] in
            guard let self else { return }
            let cleanText = Base44Client.cleanBollsText(verse.text)
            guard !cleanText.isEmpty else {
                self.advanceToNextVerse()
                return
            }

            let bookNum = BibleCatalog.book(named: self.activeBook).num

            // 0. Check local offline studio MP3 first (0ms offline playback, zero data usage!)
            if let localFile = OfflineAudioManager.shared.localAudioURL(
                translation: self.currentTranslation,
                bookNum: bookNum,
                chapter: self.activeChapter,
                verse: verse.verse
            ) {
                self.isLoading = false
                self.narratorLabel = "Studio Narrator · Offline"
                self.startAVPlayer(url: localFile)
                self.prefetchNextVerse(after: index)
                return
            }

            // 1. Prefer Base44's Studio Human Narrator (OpenAI `cedar` voice via `getChapterAudio`)
            if AuthManager.shared.isAuthenticated {
                if let cachedURL = self.prefetchedURLs[verse.verse] {
                    self.isLoading = false
                    self.narratorLabel = "Studio Narrator"
                    self.startAVPlayer(url: cachedURL)
                    self.prefetchNextVerse(after: index)
                    return
                }

                if let url = await self.fetchStudioAudioURL(for: verse, cleanText: cleanText) {
                    if Task.isCancelled { return }
                    self.isLoading = false
                    self.narratorLabel = "Studio Narrator"
                    self.startAVPlayer(url: url)
                    self.prefetchNextVerse(after: index)
                    return
                }
            }

            if Task.isCancelled { return }

            // 2. Fallback for guests/offline: Apple's highest-quality Enhanced/Premium Neural voice (never compact robotic voice)
            self.isLoading = false
            self.narratorLabel = AuthManager.shared.isAuthenticated ? "Natural iOS Voice" : "Sign in for Studio Voice"
            self.speakWithBestNaturalVoice(text: cleanText, language: self.currentLanguage)
        }
    }

    private func fetchStudioAudioURL(for verse: BibleVerse, cleanText: String) async -> URL? {
        let reqBook = activeBook
        let reqChapter = activeChapter
        let reqTranslation = currentTranslation
        do {
            let res: ChapterAudioResponse = try await Base44Client.shared.invokeFunction("getChapterAudio", payload: [
                "book": reqBook,
                "chapter": reqChapter,
                "translation": reqTranslation,
                "text": String(cleanText.prefix(1400)),
                "language": currentLanguage.rawValue
            ])
            guard !Task.isCancelled,
                  activeBook == reqBook,
                  activeChapter == reqChapter,
                  currentTranslation == reqTranslation else { return nil }
            if let urlStr = res.audio_url, let url = URL(string: urlStr) {
                prefetchedURLs[verse.verse] = url
                return url
            }
        } catch {
            return nil
        }
        return nil
    }

    private func prefetchNextVerse(after index: Int) {
        let nextIdx = index + 1
        guard nextIdx < queue.count else { return }
        let nextVerse = queue[nextIdx]
        guard prefetchedURLs[nextVerse.verse] == nil else { return }

        prefetchTask?.cancel()
        prefetchTask = Task { [weak self] in
            guard let self else { return }
            let clean = Base44Client.cleanBollsText(nextVerse.text)
            _ = await self.fetchStudioAudioURL(for: nextVerse, cleanText: clean)
        }
    }

    private func startAVPlayer(url: URL) {
        if let obs = endObserver { NotificationCenter.default.removeObserver(obs); endObserver = nil }
        if let fobs = failObserver { NotificationCenter.default.removeObserver(fobs); failObserver = nil }
        let token = UUID()
        playbackToken = token
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        self.avPlayer = player
        endObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.playbackToken == token else { return }
                self.advanceToNextVerse()
            }
        }
        failObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemFailedToPlayToEndTime, object: item, queue: .main) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.playbackToken == token else { return }
                // Gracefully fall back to natural iOS voice instead of stalling silently
                if self.currentIndex < self.queue.count {
                    let text = Base44Client.cleanBollsText(self.queue[self.currentIndex].text)
                    self.avPlayer = nil
                    self.speakWithBestNaturalVoice(text: text, language: self.currentLanguage)
                } else {
                    self.advanceToNextVerse()
                }
            }
        }
        player.play()
        player.rate = playbackRate
        isPlaying = true
    }

    private func speakWithBestNaturalVoice(text: String, language: AppLanguage) {
        let langPrefix = language.rawValue // "en", "es", "pt", "fr", "de"
        let allVoices = AVSpeechSynthesisVoice.speechVoices()
        // Prioritize Apple's Premium (Neural/Siri) > Enhanced > Default natural voices, excluding novelty voices
        let candidates = allVoices.filter { v in
            v.language.lowercased().hasPrefix(langPrefix) &&
            !v.identifier.lowercased().contains("novelty") &&
            !v.identifier.lowercased().contains("compact")
        }.sorted { lhs, rhs in
            if lhs.quality.rawValue != rhs.quality.rawValue {
                return lhs.quality.rawValue > rhs.quality.rawValue
            }
            return lhs.language == language.speechLocale && rhs.language != language.speechLocale
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = candidates.first ?? AVSpeechSynthesisVoice(language: language.speechLocale)
        // Calm, warm audiobook pacing
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * min(max(playbackRate * 0.94, 0.72), 1.25)
        utterance.pitchMultiplier = 0.98
        utterance.postUtteranceDelay = 0.28
        synthesizer.speak(utterance)
        isPlaying = true
    }

    private func advanceToNextVerse() {
        guard !isPausedByUser else { return }
        let continuous = UserDefaults.standard.object(forKey: "veritas_audio_continuous") as? Bool ?? true
        if continuous && currentIndex + 1 < queue.count {
            playVerseAtIndex(currentIndex + 1)
        } else {
            isPlaying = false
            activeVerseNumber = nil
        }
    }

    func skipNextVerse() {
        guard currentIndex + 1 < queue.count else { return }
        isPausedByUser = false
        cleanupCurrentPlaybackOnly()
        playVerseAtIndex(currentIndex + 1)
    }

    func skipPreviousVerse() {
        let prev = max(0, currentIndex - 1)
        isPausedByUser = false
        cleanupCurrentPlaybackOnly()
        playVerseAtIndex(prev)
    }

    func togglePlayPause() {
        if isLoading {
            isPausedByUser = true
            playbackTask?.cancel()
            isLoading = false
            isPlaying = false
            return
        }
        if let player = avPlayer {
            if isPlaying {
                isPausedByUser = true
                player.pause()
                isPlaying = false
            } else {
                isPausedByUser = false
                player.play()
                player.rate = playbackRate
                isPlaying = true
            }
        } else if synthesizer.isSpeaking {
            if synthesizer.isPaused {
                isPausedByUser = false
                synthesizer.continueSpeaking()
                isPlaying = true
            } else {
                isPausedByUser = true
                synthesizer.pauseSpeaking(at: .word)
                isPlaying = false
            }
        } else if !queue.isEmpty {
            isPausedByUser = false
            playVerseAtIndex(currentIndex)
        }
    }

    func setRate(_ rate: Float) {
        playbackRate = rate
    }

    func setSleepTimer(minutes: Int) {
        sleepTimerTask?.cancel()
        sleepTimerTask = nil
        sleepTimerMinutes = minutes
        guard minutes > 0 else { return }
        sleepTimerTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(minutes) * 60 * 1_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self?.sleepTimerMinutes = 0
                self?.stop()
            }
        }
    }

    private func cleanupCurrentPlaybackOnly() {
        playbackToken = UUID()
        playbackTask?.cancel()
        if let obs = endObserver { NotificationCenter.default.removeObserver(obs); endObserver = nil }
        if let fobs = failObserver { NotificationCenter.default.removeObserver(fobs); failObserver = nil }
        avPlayer?.pause()
        avPlayer = nil
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    func stop() {
        isPausedByUser = true
        prefetchTask?.cancel()
        cleanupCurrentPlaybackOnly()
        queue = []
        prefetchedURLs = [:]
        isPlaying = false
        isLoading = false
        activeVerseNumber = nil
    }
}

extension AudioPlayerManager: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            if self.avPlayer == nil && !self.isPausedByUser && self.isPlaying {
                self.advanceToNextVerse()
            }
        }
    }
}
