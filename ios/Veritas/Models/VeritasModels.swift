import Foundation

// MARK: - Dynamic AnyCodable for flexible Base44 JSON fields

struct AnyCodable: Codable, Hashable {
    let value: Any

    init(_ value: Any) { self.value = value }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { value = NSNull() }
        else if let v = try? container.decode(Bool.self) { value = v }
        else if let v = try? container.decode(Int.self) { value = v }
        else if let v = try? container.decode(Double.self) { value = v }
        else if let v = try? container.decode(String.self) { value = v }
        else if let v = try? container.decode([AnyCodable].self) { value = v.map(\.value) }
        else if let v = try? container.decode([String: AnyCodable].self) { value = v.mapValues(\.value) }
        else { value = NSNull() }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case is NSNull: try container.encodeNil()
        case let v as Bool: try container.encode(v)
        case let v as Int: try container.encode(v)
        case let v as Double: try container.encode(v)
        case let v as String: try container.encode(v)
        case let v as [Any]: try container.encode(v.map { AnyCodable($0) })
        case let v as [String: Any]: try container.encode(v.mapValues { AnyCodable($0) })
        default: try container.encodeNil()
        }
    }

    static func == (lhs: AnyCodable, rhs: AnyCodable) -> Bool {
        String(describing: lhs.value) == String(describing: rhs.value)
    }
    func hash(into hasher: inout Hasher) {
        hasher.combine(String(describing: value))
    }
}

// MARK: - User & Auth

struct VeritasUser: Codable, Identifiable {
    let id: String
    var email: String?
    var full_name: String?
    var role: String?
    var avatar_url: String?

    var displayName: String {
        if let name = full_name, !name.trimmingCharacters(in: .whitespaces).isEmpty {
            return name
        }
        return email?.components(separatedBy: "@").first ?? "Beloved"
    }

    var firstName: String {
        displayName.components(separatedBy: " ").first ?? "Beloved"
    }

    var initial: String {
        String(displayName.prefix(1)).uppercased()
    }
}

struct LoginResponse: Codable {
    let access_token: String?
    let token: String?
    let user: VeritasUser?
    let detail: String?
    let error: String?
    let message: String?

    var resolvedToken: String? { access_token ?? token }
}

// MARK: - Daily Verse & Morning Inspiration

struct DailyVerseResponse: Codable {
    let dailyVerse: DailyVerse?
}

struct DailyVerse: Codable, Identifiable {
    var id: String?
    var date: String?
    var verse_ref: String
    var book: String?
    var chapter: Int?
    var verse: Int?
    var translation: String?
    var text: String
    var reflection: String?
    var theme: String?
}

struct MorningInspirationResponse: Codable {
    let inspiration: MorningInspiration?
    let title: String?
    let message: String?
    let verse_ref: String?
    let verse_text: String?
    let prayer: String?

    var resolved: MorningInspiration {
        if let insp = inspiration { return insp }
        return MorningInspiration(
            title: title ?? "Morning Grace",
            message: message ?? "The Father's mercies are new every morning. Walk in peace and courage today.",
            verse_ref: verse_ref ?? "Lamentations 3:22-23",
            verse_text: verse_text ?? "It is of the LORD's mercies that we are not consumed, because his compassions fail not. They are new every morning: great is thy faithfulness.",
            prayer: prayer ?? "Father, thank You for this new day. Guide my steps in Your truth and grace. Amen."
        )
    }
}

struct MorningInspiration: Codable {
    var title: String?
    var message: String?
    var verse_ref: String?
    var verse_text: String?
    var prayer: String?
}

// MARK: - Bible Reader & Search

struct ChapterResponse: Codable {
    let verses: [BibleVerse]?
}

struct BibleVerse: Codable, Identifiable, Hashable {
    var id: String { "\(book ?? "")_\(chapter ?? 0)_\(verse)" }
    var book: String?
    var chapter: Int?
    var verse: Int
    var text: String
    var translation: String?
    var red_letter: Bool?

    enum CodingKeys: String, CodingKey {
        case book, chapter, verse, text, translation, red_letter
    }

    init(book: String? = nil, chapter: Int? = nil, verse: Int, text: String, translation: String? = nil, red_letter: Bool? = nil) {
        self.book = book
        self.chapter = chapter
        self.verse = verse
        self.text = text
        self.translation = translation
        self.red_letter = red_letter
    }
}

struct BollsVerse: Codable {
    let pk: Int?
    let verse: Int
    let text: String
}

struct SearchVersesResponse: Codable {
    let verses: [SearchVerseResult]?
}

struct SearchVerseResult: Codable, Identifiable {
    var id: String { "\(ref)_\(translation ?? "")" }
    let ref: String
    let book: String?
    let chapter: Int?
    let verse: Int?
    let text: String
    let translation: String?
    let relevance: String?
}

struct ChapterAudioResponse: Codable {
    let audio_url: String?
    let narrator: String?
    let cached: Bool?
    let error: String?
}

struct VerseReflectionResponse: Codable {
    let reflection: String?
    let summary: String?
    let context: String?
    let application: String?
    let prayer: String?
}

// MARK: - User Annotations (Highlights, Bookmarks, Notes)

struct UserHighlight: Codable, Identifiable {
    let id: String
    var verse_ref: String
    var book: String?
    var chapter: Int?
    var verse: Int?
    var translation: String?
    var color: String
    var created_date: String?
}

struct BookmarkItem: Codable, Identifiable {
    let id: String
    var verse_ref: String
    var book: String?
    var chapter: Int?
    var verse: Int?
    var translation: String?
    var label: String?
    var tags: [String]?
    var created_date: String?
}

struct UserNote: Codable, Identifiable {
    let id: String
    var verse_ref: String
    var book: String?
    var chapter: Int?
    var verse: Int?
    var translation: String?
    var note_text: String
    var is_private: Bool?
    var tags: [String]?
    var created_date: String?
}

struct StudyNote: Codable, Identifiable {
    let id: String
    var title: String
    var content: String
    var topic: String?
    var related_verses: [String]?
    var created_date: String?
}

struct FlashcardItem: Codable, Identifiable {
    let id: String
    var verse_ref: String?
    var front: String
    var back: String
    var source: String?
    var deck: String?
    var interval_days: Int?
    var ease_factor: Double?
    var created_date: String?
}

// MARK: - Prayer Journal

struct PrayerEntry: Codable, Identifiable {
    let id: String
    var verse_ref: String?
    var prayer_text: String
    var mood: String?
    var tags: [String]?
    var answered: Bool?
    var answered_note: String?
    var answered_date: String?
    var created_date: String?
}

// MARK: - Devotionals & Reading Plans

struct DevotionalResponse: Codable {
    let devotional: GeneratedDevotional?
}

struct GeneratedDevotional: Codable {
    var title: String?
    var key_verse: String?
    var reflection: String?
    var insights: [String]?
    var application: String?
    var prayer: String?
}

struct DevotionalPlanItem: Codable, Identifiable {
    let id: String
    var title: String
    var description: String?
    var duration_days: Int?
    var category: String?
    var completed_days: [Int]?
    var created_date: String?
}

struct ReadingProgressItem: Codable, Identifiable {
    let id: String
    var book: String
    var chapter: Int
    var translation: String?
    var completed_at: String?
    var created_date: String?
}

// MARK: - XP, Streaks & Preferences

struct UserXPItem: Codable, Identifiable {
    let id: String
    var total_xp: Int?
    var level: String?
    var streak_days: Int?
    var longest_streak: Int?
    var chapters_read: Int?
    var last_activity_date: String?
    var updated_date: String?
}

struct UserPreferencesItem: Codable, Identifiable {
    let id: String
    var default_translation: String?
    var font_size: Int?
    var font_family: String?
    var show_verse_numbers: Bool?
    var show_red_letter: Bool?
    var theme_mode: String?
    var language: String?
}

// MARK: - Study Outline & Verse Art

struct BibleOutlineResponse: Codable {
    let outline: BibleOutlineData?
    let title: String?
    let summary: String?
    let sections: [BibleOutlineSection]?
    let key_themes: [String]?
    let application: String?
}

struct BibleOutlineData: Codable {
    var title: String?
    var summary: String?
    var sections: [BibleOutlineSection]?
    var key_themes: [String]?
    var application: String?
}

struct BibleOutlineSection: Codable, Identifiable {
    var id: String { (heading ?? title ?? "") + (verses ?? "") }
    var heading: String?
    var title: String?
    var verses: String?
    var summary: String?
    var points: [String]?
}

struct VerseImageItem: Codable, Identifiable {
    let id: String
    var verse_ref: String
    var style_template: String?
    var image_url: String
    var shared_count: Int?
    var created_date: String?
}

struct GenerateVerseImageResponse: Codable {
    let image_url: String?
    let verse_ref: String?
    let error: String?
}

// MARK: - Kingdom Family (Community, Groups, Friends & Safe Sharing)

struct CommunityFriendsResponse: Codable {
    let friends: [CommunityFriend]?
    let incoming: [CommunityFriend]?
    let outgoing: [CommunityFriend]?
}

struct CommunityFriend: Codable, Identifiable {
    let id: String
    let userId: String?
    let name: String?
    var email: String? = nil
    var is_following: Bool? = nil
}

struct CommunityGroupItem: Codable, Identifiable {
    let id: String
    var name: String
    var description: String?
    var category: String?
    var member_count: Int?
    var is_public: Bool?
    var invite_code: String? = nil
    var plan_title: String? = nil
    var created_by: String? = nil
    var created_date: String?
}

struct PrayerWallPostItem: Codable, Identifiable {
    let id: String
    var author_name: String?
    var prayer_text: String?
    var content: String?
    var verse_ref: String?
    var verse_text: String? = nil
    var photo_id: String? = nil
    var post_type: String? = nil // prayer | verse_art | group_note
    var group_id: String? = nil
    var prayed_count: Int?
    var likes_count: Int? = nil
    var category: String?
    var created_date: String?

    var displayBody: String { prayer_text ?? content ?? "" }
}

// MARK: - AI Assistant & Base44 Agents

struct ChatMessageItem: Codable, Identifiable, Hashable {
    var id: String { "\(role)_\(created_at ?? "")_\(content.prefix(24))" }
    let role: String
    let content: String
    let created_at: String?
}

struct VeritasAIConversationItem: Codable, Identifiable {
    let id: String
    var title: String?
    var semantic_group: String?
    var summary: String?
    var conversation_date: String?
    var last_message_at: String?
    var messages: [ChatMessageItem]?
    var created_date: String?
}

struct AgentConversationResponse: Codable, Identifiable {
    let id: String
    var agent_name: String?
    var messages: [AgentMessageItem]?
}

struct AgentMessageItem: Codable, Identifiable {
    var id: String { "\(role)_\(content?.prefix(20) ?? "")_\(created_at ?? "")" }
    let role: String
    let content: String?
    let created_at: String?
}

struct GenericEntity: Codable {
    let id: String?
}
