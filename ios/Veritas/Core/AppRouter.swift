import Foundation
import SwiftUI

enum MainTab: Int, Hashable, CaseIterable {
    case home = 0
    case read = 1
    case plans = 2
    case discover = 3
    case you = 4
}

enum HomeSegment: String, Hashable, CaseIterable {
    case today
    case community
}

enum HomePushRoute: Hashable {
    case search
    case plans
    case prayerJournal
    case studyCenter
    case community
    case verseArt
    case profile
    case offlineDownloads
    case audioStudio
    case notes
    case give
    case bibleCharacters
    case bibleCharacterDetail(String)
    case discoverCategory(String)
}

enum MoreDestination: String, Identifiable, Hashable {
    case search
    case plans
    case prayerJournal
    case studyCenter
    case community
    case verseArt
    case profile
    case offlineDownloads
    case audioStudio
    case notes
    case give
    case bibleCharacters
    case assistant

    var id: String { rawValue }
}

@MainActor
final class AppRouter: ObservableObject {
    static let shared = AppRouter()

    @Published var selectedTab: MainTab = .home {
        didSet {
            if selectedTab != .read && isFocusReadingMode {
                isFocusReadingMode = false
            }
        }
    }
    @Published var homeSegment: HomeSegment = .today
    @Published var homePath: [HomePushRoute] = []
    @Published var youPath: [MoreDestination] = []

    @Published var readerBook: String {
        didSet {
            UserDefaults.standard.set(readerBook, forKey: "veritas_last_book")
            UserProfileSyncManager.shared.persistCurrentState(syncToCloud: false)
        }
    }
    @Published var readerChapter: Int {
        didSet {
            UserDefaults.standard.set(readerChapter, forKey: "veritas_last_chapter")
            UserProfileSyncManager.shared.persistCurrentState(syncToCloud: false)
        }
    }
    @Published var readerTargetVerse: Int? = nil
    @Published var readerTranslation: String {
        didSet {
            UserDefaults.standard.set(readerTranslation, forKey: "veritas_translation")
            UserProfileSyncManager.shared.persistCurrentState(syncToCloud: true)
        }
    }
    @Published var showAssistant: Bool = false
    @Published var assistantInitialAgent: String = "veritas_guide"
    @Published var activeMoreDestination: MoreDestination? = nil
    @Published var discoverCategory: String = "general"
    @Published var isFocusReadingMode: Bool = false

    /// Allows jumping straight into a specific plan from Home's "Continue Your Plan" card.
    @Published var pendingOpenPlanTitle: String? = nil

    private init() {
        self.readerBook = UserDefaults.standard.string(forKey: "veritas_last_book") ?? "John"
        let ch = UserDefaults.standard.integer(forKey: "veritas_last_chapter")
        self.readerChapter = ch > 0 ? ch : 3
        self.readerTranslation = UserDefaults.standard.string(forKey: "veritas_translation") ?? "KJV"
    }

    private static let verseRefRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^((?:[1-3]\s+)?[\p{L}\s]+?)\s+(\d+)(?::(\d+))?"#
    )

    /// Pushes onto Home's native NavigationStack (enabling real iOS swipe-back!),
    /// deduplicating rapid repeated taps on the same destination.
    func pushFromHome(_ route: HomePushRoute) {
        if isFocusReadingMode { isFocusReadingMode = false }
        if route == .plans {
            selectedTab = .plans
            return
        }
        selectedTab = .home
        if homePath.last != route {
            homePath.append(route)
        }
    }

    func openPlans(planTitle: String? = nil) {
        if isFocusReadingMode { isFocusReadingMode = false }
        if let planTitle { pendingOpenPlanTitle = planTitle }
        selectedTab = .plans
    }

    func openCommunity() {
        if isFocusReadingMode { isFocusReadingMode = false }
        homePath = []
        homeSegment = .community
        selectedTab = .home
    }

    func openNotes() {
        if isFocusReadingMode { isFocusReadingMode = false }
        selectedTab = .you
        if youPath.last != .notes {
            youPath = [.notes]
        }
    }

    func openPassage(book: String, chapter: Int, verse: Int? = nil, translation: String? = nil) {
        let canonical = BibleCatalog.book(named: book).name
        readerBook = canonical
        readerChapter = max(1, min(chapter, BibleCatalog.book(named: canonical).chapters))
        readerTargetVerse = verse
        if let translation, !translation.isEmpty {
            readerTranslation = translation
        }
        selectedTab = .read
    }

    func openVerseRef(_ ref: String) {
        let trimmed = ref.trimmingCharacters(in: .whitespacesAndNewlines)
        if let regex = Self.verseRefRegex,
           let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
           let bookRange = Range(match.range(at: 1), in: trimmed),
           let chapRange = Range(match.range(at: 2), in: trimmed),
           let chap = Int(trimmed[chapRange]) {
            let bookName = String(trimmed[bookRange]).trimmingCharacters(in: .whitespaces)
            var verseNum: Int? = nil
            if match.range(at: 3).location != NSNotFound, let vRange = Range(match.range(at: 3), in: trimmed) {
                verseNum = Int(trimmed[vRange])
            }
            openPassage(book: bookName, chapter: chap, verse: verseNum)
            return
        }
        selectedTab = .read
    }

    func openDiscover(category: String) {
        discoverCategory = category
        pushFromHome(.discoverCategory(category))
    }

    func openCharacter(_ characterId: String) {
        pushFromHome(.bibleCharacterDetail(characterId))
    }

    func openFeature(_ dest: MoreDestination) {
        switch dest {
        case .search: pushFromHome(.search)
        case .plans: openPlans()
        case .prayerJournal: pushFromHome(.prayerJournal)
        case .studyCenter: pushFromHome(.studyCenter)
        case .community: openCommunity()
        case .verseArt: pushFromHome(.verseArt)
        case .profile: pushFromHome(.profile)
        case .offlineDownloads: pushFromHome(.offlineDownloads)
        case .audioStudio: pushFromHome(.audioStudio)
        case .notes: openNotes()
        case .give: pushFromHome(.give)
        case .bibleCharacters: pushFromHome(.bibleCharacters)
        case .assistant: showAssistant = true
        }
    }
}
