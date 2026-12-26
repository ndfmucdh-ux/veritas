import Foundation

struct BibleBook: Identifiable, Hashable {
    var id: Int { num }
    let name: String
    let abbr: String
    let chapters: Int
    let testament: String // "OT" | "NT"
    let num: Int

    func localizedName(_ lang: AppLanguage) -> String {
        switch lang {
        case .es: return BibleCatalog.namesES[name] ?? name
        case .pt: return BibleCatalog.namesPT[name] ?? name
        case .fr: return BibleCatalog.namesFR[name] ?? name
        case .de: return BibleCatalog.namesDE[name] ?? name
        case .en: return name
        }
    }
}

struct BibleTranslationOption: Identifiable, Hashable, Codable {
    var id: String { code }
    let code: String
    let name: String
    let language: String
    let bollsCode: String

    init(code: String, name: String, language: String, bollsCode: String? = nil) {
        self.code = code
        self.name = name
        self.language = language
        self.bollsCode = bollsCode ?? code
    }
}

/// Dynamically syncs the full 158-translation live catalog from https://bolls.life/static/bolls/app/views/languages.json
/// while keeping 93 core translations built-in offline so every version is immediately available.
@MainActor
final class TranslationStore: ObservableObject {
    static let shared = TranslationStore()

    @Published var translations: [BibleTranslationOption] = BibleCatalog.builtInTranslations
    @Published var languages: [String] = []
    private var hasSyncedLive = false

    private init() {
        rebuildLanguages()
        Task { await syncFromBollsIfNeeded() }
    }

    private func rebuildLanguages() {
        let priority = ["English", "Español", "Português", "Français", "Deutsch", "Italiano / Latin", "Greek Ελληνικά", "Hebrew עברית"]
        var seen = Set<String>()
        var ordered: [String] = []
        for p in priority {
            if translations.contains(where: { $0.language == p }) {
                ordered.append(p)
                seen.insert(p)
            }
        }
        for t in translations where !seen.contains(t.language) {
            ordered.append(t.language)
            seen.insert(t.language)
        }
        self.languages = ordered
    }

    func bollsCode(for code: String) -> String {
        if let found = translations.first(where: { $0.code.caseInsensitiveCompare(code) == .orderedSame }) {
            return found.bollsCode
        }
        let map: [String: String] = [
            "RVR1960": "RV1960", "PDDPT": "PDT", "CSB": "CSB17",
            "NRSV": "NRSVCE", "LSG": "FRLSG", "NVI-PT": "NVIPT", "ARC": "ARC09"
        ]
        return map[code.uppercased()] ?? code
    }

    func syncFromBollsIfNeeded() async {
        guard !hasSyncedLive else { return }
        guard let url = URL(string: "https://bolls.life/static/bolls/app/views/languages.json") else { return }

        struct BollsLangGroup: Decodable {
            let language: String
            let translations: [BollsEntry]
        }
        struct BollsEntry: Decodable {
            let short_name: String
            let full_name: String
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let groups = try JSONDecoder().decode([BollsLangGroup].self, from: data)
            var merged = BibleCatalog.builtInTranslations
            var existingBolls = Set(merged.map { $0.bollsCode.uppercased() })
            var existingCodes = Set(merged.map { $0.code.uppercased() })

            for group in groups {
                let normalizedLang = normalizeLanguageLabel(group.language)
                for item in group.translations {
                    let short = item.short_name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !short.isEmpty else { continue }
                    if !existingBolls.contains(short.uppercased()) && !existingCodes.contains(short.uppercased()) {
                        merged.append(BibleTranslationOption(
                            code: short,
                            name: item.full_name,
                            language: normalizedLang,
                            bollsCode: short
                        ))
                        existingBolls.insert(short.uppercased())
                        existingCodes.insert(short.uppercased())
                    }
                }
            }
            self.translations = merged
            self.rebuildLanguages()
            self.hasSyncedLive = true
        } catch {
            // Built-in 93 verified Bolls.life translations remain active offline
        }
    }

    private func normalizeLanguageLabel(_ raw: String) -> String {
        let lower = raw.lowercased()
        if lower.contains("english") { return "English" }
        if lower.contains("español") || lower.contains("spanish") { return "Español" }
        if lower.contains("portug") { return "Português" }
        if lower.contains("français") || lower.contains("french") { return "Français" }
        if lower.contains("deutsch") || lower.contains("german") { return "Deutsch" }
        if lower.contains("ital") || lower.contains("latin") { return "Italiano / Latin" }
        if lower.contains("greek") { return "Greek Ελληνικά" }
        if lower.contains("hebrew") { return "Hebrew עברית" }
        return raw
    }
}

struct CuratedVerse: Identifiable, Hashable {
    var id: String { ref }
    let ref: String
    let book: String
    let chapter: Int
    let verse: Int
    let text: String
    let theme: String
}

struct PresetPlanDay: Identifiable, Hashable {
    var id: Int { day }
    let day: Int
    let title: String
    let verses: [String]
    let devotional: String
    let prayer: String
}

struct PresetPlan: Identifiable, Hashable {
    var id: String { "\(lang)_\(title)" }
    let title: String
    let description: String
    let durationDays: Int
    let category: String
    let lang: String
    let icon: String
    let photo: String
    var accentHex: String = "#C9964A"
    var coverLabel: String? = nil
    let days: [PresetPlanDay]

    var shortCoverTitle: String {
        if let coverLabel, !coverLabel.isEmpty { return coverLabel }
        return title
    }
}

enum BibleCatalog {
    static let books: [BibleBook] = [
        // Old Testament
        BibleBook(name: "Genesis", abbr: "Gen", chapters: 50, testament: "OT", num: 1),
        BibleBook(name: "Exodus", abbr: "Exo", chapters: 40, testament: "OT", num: 2),
        BibleBook(name: "Leviticus", abbr: "Lev", chapters: 27, testament: "OT", num: 3),
        BibleBook(name: "Numbers", abbr: "Num", chapters: 36, testament: "OT", num: 4),
        BibleBook(name: "Deuteronomy", abbr: "Deu", chapters: 34, testament: "OT", num: 5),
        BibleBook(name: "Joshua", abbr: "Jos", chapters: 24, testament: "OT", num: 6),
        BibleBook(name: "Judges", abbr: "Jdg", chapters: 21, testament: "OT", num: 7),
        BibleBook(name: "Ruth", abbr: "Rut", chapters: 4, testament: "OT", num: 8),
        BibleBook(name: "1 Samuel", abbr: "1Sa", chapters: 31, testament: "OT", num: 9),
        BibleBook(name: "2 Samuel", abbr: "2Sa", chapters: 24, testament: "OT", num: 10),
        BibleBook(name: "1 Kings", abbr: "1Ki", chapters: 22, testament: "OT", num: 11),
        BibleBook(name: "2 Kings", abbr: "2Ki", chapters: 25, testament: "OT", num: 12),
        BibleBook(name: "1 Chronicles", abbr: "1Ch", chapters: 29, testament: "OT", num: 13),
        BibleBook(name: "2 Chronicles", abbr: "2Ch", chapters: 36, testament: "OT", num: 14),
        BibleBook(name: "Ezra", abbr: "Ezr", chapters: 10, testament: "OT", num: 15),
        BibleBook(name: "Nehemiah", abbr: "Neh", chapters: 13, testament: "OT", num: 16),
        BibleBook(name: "Esther", abbr: "Est", chapters: 10, testament: "OT", num: 17),
        BibleBook(name: "Job", abbr: "Job", chapters: 42, testament: "OT", num: 18),
        BibleBook(name: "Psalms", abbr: "Psa", chapters: 150, testament: "OT", num: 19),
        BibleBook(name: "Proverbs", abbr: "Pro", chapters: 31, testament: "OT", num: 20),
        BibleBook(name: "Ecclesiastes", abbr: "Ecc", chapters: 12, testament: "OT", num: 21),
        BibleBook(name: "Song of Solomon", abbr: "Son", chapters: 8, testament: "OT", num: 22),
        BibleBook(name: "Isaiah", abbr: "Isa", chapters: 66, testament: "OT", num: 23),
        BibleBook(name: "Jeremiah", abbr: "Jer", chapters: 52, testament: "OT", num: 24),
        BibleBook(name: "Lamentations", abbr: "Lam", chapters: 5, testament: "OT", num: 25),
        BibleBook(name: "Ezekiel", abbr: "Eze", chapters: 48, testament: "OT", num: 26),
        BibleBook(name: "Daniel", abbr: "Dan", chapters: 12, testament: "OT", num: 27),
        BibleBook(name: "Hosea", abbr: "Hos", chapters: 14, testament: "OT", num: 28),
        BibleBook(name: "Joel", abbr: "Joe", chapters: 3, testament: "OT", num: 29),
        BibleBook(name: "Amos", abbr: "Amo", chapters: 9, testament: "OT", num: 30),
        BibleBook(name: "Obadiah", abbr: "Oba", chapters: 1, testament: "OT", num: 31),
        BibleBook(name: "Jonah", abbr: "Jon", chapters: 4, testament: "OT", num: 32),
        BibleBook(name: "Micah", abbr: "Mic", chapters: 7, testament: "OT", num: 33),
        BibleBook(name: "Nahum", abbr: "Nah", chapters: 3, testament: "OT", num: 34),
        BibleBook(name: "Habakkuk", abbr: "Hab", chapters: 3, testament: "OT", num: 35),
        BibleBook(name: "Zephaniah", abbr: "Zep", chapters: 3, testament: "OT", num: 36),
        BibleBook(name: "Haggai", abbr: "Hag", chapters: 2, testament: "OT", num: 37),
        BibleBook(name: "Zechariah", abbr: "Zec", chapters: 14, testament: "OT", num: 38),
        BibleBook(name: "Malachi", abbr: "Mal", chapters: 4, testament: "OT", num: 39),
        // New Testament
        BibleBook(name: "Matthew", abbr: "Mat", chapters: 28, testament: "NT", num: 40),
        BibleBook(name: "Mark", abbr: "Mar", chapters: 16, testament: "NT", num: 41),
        BibleBook(name: "Luke", abbr: "Luk", chapters: 24, testament: "NT", num: 42),
        BibleBook(name: "John", abbr: "Joh", chapters: 21, testament: "NT", num: 43),
        BibleBook(name: "Acts", abbr: "Act", chapters: 28, testament: "NT", num: 44),
        BibleBook(name: "Romans", abbr: "Rom", chapters: 16, testament: "NT", num: 45),
        BibleBook(name: "1 Corinthians", abbr: "1Co", chapters: 16, testament: "NT", num: 46),
        BibleBook(name: "2 Corinthians", abbr: "2Co", chapters: 13, testament: "NT", num: 47),
        BibleBook(name: "Galatians", abbr: "Gal", chapters: 6, testament: "NT", num: 48),
        BibleBook(name: "Ephesians", abbr: "Eph", chapters: 6, testament: "NT", num: 49),
        BibleBook(name: "Philippians", abbr: "Phi", chapters: 4, testament: "NT", num: 50),
        BibleBook(name: "Colossians", abbr: "Col", chapters: 4, testament: "NT", num: 51),
        BibleBook(name: "1 Thessalonians", abbr: "1Th", chapters: 5, testament: "NT", num: 52),
        BibleBook(name: "2 Thessalonians", abbr: "2Th", chapters: 3, testament: "NT", num: 53),
        BibleBook(name: "1 Timothy", abbr: "1Ti", chapters: 6, testament: "NT", num: 54),
        BibleBook(name: "2 Timothy", abbr: "2Ti", chapters: 4, testament: "NT", num: 55),
        BibleBook(name: "Titus", abbr: "Tit", chapters: 3, testament: "NT", num: 56),
        BibleBook(name: "Philemon", abbr: "Phm", chapters: 1, testament: "NT", num: 57),
        BibleBook(name: "Hebrews", abbr: "Heb", chapters: 13, testament: "NT", num: 58),
        BibleBook(name: "James", abbr: "Jam", chapters: 5, testament: "NT", num: 59),
        BibleBook(name: "1 Peter", abbr: "1Pe", chapters: 5, testament: "NT", num: 60),
        BibleBook(name: "2 Peter", abbr: "2Pe", chapters: 3, testament: "NT", num: 61),
        BibleBook(name: "1 John", abbr: "1Jo", chapters: 5, testament: "NT", num: 62),
        BibleBook(name: "2 John", abbr: "2Jo", chapters: 1, testament: "NT", num: 63),
        BibleBook(name: "3 John", abbr: "3Jo", chapters: 1, testament: "NT", num: 64),
        BibleBook(name: "Jude", abbr: "Jud", chapters: 1, testament: "NT", num: 65),
        BibleBook(name: "Revelation", abbr: "Rev", chapters: 22, testament: "NT", num: 66),
    ]

    static func book(named name: String) -> BibleBook {
        let lower = name.lowercased().trimmingCharacters(in: .whitespaces)
        if lower == "psalm" || lower == "salmo" || lower == "psalmen" { return books[18] }
        return books.first {
            $0.name.lowercased() == lower
            || $0.abbr.lowercased() == lower
            || (namesES[$0.name]?.lowercased() == lower)
            || (namesPT[$0.name]?.lowercased() == lower)
            || (namesFR[$0.name]?.lowercased() == lower)
            || (namesDE[$0.name]?.lowercased() == lower)
        } ?? books[42]
    }

    static var translations: [BibleTranslationOption] { builtInTranslations }

    /// 93 verified Bolls.life Bible translations built in (plus live sync adds all 158+ Bolls.life versions across 33 languages).
    static let builtInTranslations: [BibleTranslationOption] = [
        // English (43 verified Bolls.life versions)
        BibleTranslationOption(code: "KJV", name: "King James Version (1769)", language: "English", bollsCode: "KJV"),
        BibleTranslationOption(code: "NKJV", name: "New King James Version (1982)", language: "English", bollsCode: "NKJV"),
        BibleTranslationOption(code: "NIV", name: "New International Version (1984)", language: "English", bollsCode: "NIV"),
        BibleTranslationOption(code: "NIV2011", name: "New International Version (2011)", language: "English", bollsCode: "NIV2011"),
        BibleTranslationOption(code: "ESV", name: "English Standard Version", language: "English", bollsCode: "ESV"),
        BibleTranslationOption(code: "NLT", name: "New Living Translation (2015)", language: "English", bollsCode: "NLT"),
        BibleTranslationOption(code: "NASB", name: "New American Standard Bible (1995)", language: "English", bollsCode: "NASB"),
        BibleTranslationOption(code: "LSB", name: "Legacy Standard Bible", language: "English", bollsCode: "LSB"),
        BibleTranslationOption(code: "AMP", name: "Amplified Bible (2015)", language: "English", bollsCode: "AMP"),
        BibleTranslationOption(code: "CSB", name: "Christian Standard Bible (2017)", language: "English", bollsCode: "CSB17"),
        BibleTranslationOption(code: "MSG", name: "The Message (2002)", language: "English", bollsCode: "MSG"),
        BibleTranslationOption(code: "BSB", name: "Berean Standard Bible", language: "English", bollsCode: "BSB"),
        BibleTranslationOption(code: "WEB", name: "World English Bible", language: "English", bollsCode: "WEB"),
        BibleTranslationOption(code: "NET", name: "New English Translation (2007)", language: "English", bollsCode: "NET"),
        BibleTranslationOption(code: "NRSVCE", name: "New Revised Standard Version CE", language: "English", bollsCode: "NRSVCE"),
        BibleTranslationOption(code: "RSV", name: "Revised Standard Version (1952)", language: "English", bollsCode: "RSV"),
        BibleTranslationOption(code: "RSV2CE", name: "Revised Standard Version 2CE", language: "English", bollsCode: "RSV2CE"),
        BibleTranslationOption(code: "ASV", name: "American Standard Version (1901)", language: "English", bollsCode: "ASV"),
        BibleTranslationOption(code: "YLT", name: "Young's Literal Translation (1898)", language: "English", bollsCode: "YLT"),
        BibleTranslationOption(code: "LSV", name: "Literal Standard Version", language: "English", bollsCode: "LSV"),
        BibleTranslationOption(code: "MEV", name: "Modern English Version", language: "English", bollsCode: "MEV"),
        BibleTranslationOption(code: "CJB", name: "The Complete Jewish Bible (1998)", language: "English", bollsCode: "CJB"),
        BibleTranslationOption(code: "TLV", name: "Tree of Life Version", language: "English", bollsCode: "TLV"),
        BibleTranslationOption(code: "TS2009", name: "The Scriptures 2009", language: "English", bollsCode: "TS2009"),
        BibleTranslationOption(code: "GNV", name: "Geneva Bible (1599)", language: "English", bollsCode: "GNV"),
        BibleTranslationOption(code: "DRB", name: "Douay-Rheims Bible", language: "English", bollsCode: "DRB"),
        BibleTranslationOption(code: "NABRE", name: "New American Bible Revised", language: "English", bollsCode: "NABRE"),
        BibleTranslationOption(code: "NJB1985", name: "New Jerusalem Bible (1985)", language: "English", bollsCode: "NJB1985"),
        BibleTranslationOption(code: "CEB", name: "Common English Bible (2011)", language: "English", bollsCode: "CEB"),
        BibleTranslationOption(code: "CEVD", name: "Contemporary English Version", language: "English", bollsCode: "CEVD"),
        BibleTranslationOption(code: "GNT", name: "Good News Bible (1976)", language: "English", bollsCode: "GNT"),
        BibleTranslationOption(code: "GNTD", name: "Good News Translation (US)", language: "English", bollsCode: "GNTD"),
        BibleTranslationOption(code: "ERV", name: "Easy-to-Read Version (2006)", language: "English", bollsCode: "ERV"),
        BibleTranslationOption(code: "ISV", name: "International Standard Version", language: "English", bollsCode: "ISV"),
        BibleTranslationOption(code: "NLV", name: "New Life Version (1969)", language: "English", bollsCode: "NLV"),
        BibleTranslationOption(code: "NIVUK", name: "NIV Anglicised (2011)", language: "English", bollsCode: "NIVUK"),
        BibleTranslationOption(code: "TNIV", name: "Today's New International Version", language: "English", bollsCode: "TNIV"),
        BibleTranslationOption(code: "NIRV", name: "New International Reader's Version", language: "English", bollsCode: "NIRV"),
        BibleTranslationOption(code: "AUV", name: "An Understandable Version", language: "English", bollsCode: "AUV"),
        BibleTranslationOption(code: "LXXE", name: "English Septuagint (1851)", language: "English", bollsCode: "LXXE"),
        BibleTranslationOption(code: "LBP", name: "Aramaic Peshitta (Lamsa)", language: "English", bollsCode: "LBP"),
        BibleTranslationOption(code: "SPE", name: "Samaritan Pentateuch in English", language: "English", bollsCode: "SPE"),
        BibleTranslationOption(code: "WPNT", name: "Wilbur Pickering's NT", language: "English", bollsCode: "WPNT"),

        // Spanish (8 verified Bolls.life versions)
        BibleTranslationOption(code: "BTX3", name: "La Biblia Textual 3ra Edición", language: "Español", bollsCode: "BTX3"),
        BibleTranslationOption(code: "RVR1960", name: "Reina-Valera 1960", language: "Español", bollsCode: "RV1960"),
        BibleTranslationOption(code: "RV2004", name: "Reina-Valera Gómez 2004", language: "Español", bollsCode: "RV2004"),
        BibleTranslationOption(code: "NVI", name: "Nueva Versión Internacional (2015)", language: "Español", bollsCode: "NVI"),
        BibleTranslationOption(code: "NTV", name: "Nueva Traducción Viviente (2009)", language: "Español", bollsCode: "NTV"),
        BibleTranslationOption(code: "LBLA", name: "La Biblia de las Américas (1997)", language: "Español", bollsCode: "LBLA"),
        BibleTranslationOption(code: "PDT", name: "Palabra de Dios para Todos", language: "Español", bollsCode: "PDT"),
        BibleTranslationOption(code: "NTBT", name: "Nueva Traducción BibliaTodo", language: "Español", bollsCode: "NTBT"),

        // Portuguese (17 verified Bolls.life versions)
        BibleTranslationOption(code: "ARA", name: "Almeida Revista e Atualizada", language: "Português", bollsCode: "ARA"),
        BibleTranslationOption(code: "NAA", name: "Nova Almeida Atualizada (2017)", language: "Português", bollsCode: "NAA"),
        BibleTranslationOption(code: "NVIPT", name: "Nova Versão Internacional", language: "Português", bollsCode: "NVIPT"),
        BibleTranslationOption(code: "NVT", name: "Nova Versão Transformadora (2016)", language: "Português", bollsCode: "NVT"),
        BibleTranslationOption(code: "NTLH", name: "Nova Tradução na Linguagem de Hoje", language: "Português", bollsCode: "NTLH"),
        BibleTranslationOption(code: "ARC09", name: "Almeida Revista e Corrigida (2009)", language: "Português", bollsCode: "ARC09"),
        BibleTranslationOption(code: "ACF11", name: "Almeida Corrigida Fiel (2011)", language: "Português", bollsCode: "ACF11"),
        BibleTranslationOption(code: "KJA", name: "Bíblia King James Atualizada", language: "Português", bollsCode: "KJA"),
        BibleTranslationOption(code: "ALM21", name: "Almeida Século 21", language: "Português", bollsCode: "ALM21"),
        BibleTranslationOption(code: "VFL", name: "Versão Fácil de Ler", language: "Português", bollsCode: "VFL"),
        BibleTranslationOption(code: "OL", name: "O Livro", language: "Português", bollsCode: "OL"),
        BibleTranslationOption(code: "TB10", name: "Tradução Brasileira (2010)", language: "Português", bollsCode: "TB10"),
        BibleTranslationOption(code: "CNBB", name: "Bíblia CNBB", language: "Português", bollsCode: "CNBB"),
        BibleTranslationOption(code: "NBV07", name: "Nova Bíblia Viva (2007)", language: "Português", bollsCode: "NBV07"),
        BibleTranslationOption(code: "MENS", name: "Bíblia A Mensagem", language: "Português", bollsCode: "MENS"),
        BibleTranslationOption(code: "BEREIA", name: "Bíblia Bereia", language: "Português", bollsCode: "BEREIA"),
        BibleTranslationOption(code: "NTJud", name: "Novo Testamento Judaico", language: "Português", bollsCode: "NTJud"),

        // French (5 verified Bolls.life versions)
        BibleTranslationOption(code: "FRLSG", name: "Bible Louis Segond 1910", language: "Français", bollsCode: "FRLSG"),
        BibleTranslationOption(code: "BDS", name: "La Bible du Semeur (2015)", language: "Français", bollsCode: "BDS"),
        BibleTranslationOption(code: "NBS", name: "Nouvelle Bible Segond (2002)", language: "Français", bollsCode: "NBS"),
        BibleTranslationOption(code: "FRPDV17", name: "Parole de Vie (2017)", language: "Français", bollsCode: "FRPDV17"),
        BibleTranslationOption(code: "FRDBY", name: "La Bible de Darby (1890)", language: "Français", bollsCode: "FRDBY"),

        // German (7 verified Bolls.life versions)
        BibleTranslationOption(code: "LUT", name: "Lutherbibel (1912)", language: "Deutsch", bollsCode: "LUT"),
        BibleTranslationOption(code: "ELB", name: "Elberfelder Bibel", language: "Deutsch", bollsCode: "ELB"),
        BibleTranslationOption(code: "S00", name: "Schlachter 2000", language: "Deutsch", bollsCode: "S00"),
        BibleTranslationOption(code: "SCH", name: "Schlachter (1951)", language: "Deutsch", bollsCode: "SCH"),
        BibleTranslationOption(code: "HFA", name: "Hoffnung für Alle (2015)", language: "Deutsch", bollsCode: "HFA"),
        BibleTranslationOption(code: "NeU", name: "Neue evangelistische Übersetzung", language: "Deutsch", bollsCode: "NeU"),
        BibleTranslationOption(code: "MB", name: "Menge-Bibel", language: "Deutsch", bollsCode: "MB"),

        // Italian & Latin (2 verified Bolls.life versions)
        BibleTranslationOption(code: "NR06", name: "Nuova Riveduta (2006)", language: "Italiano / Latin", bollsCode: "NR06"),
        BibleTranslationOption(code: "VULG", name: "Biblia Sacra Vulgata", language: "Italiano / Latin", bollsCode: "VULG"),

        // Original Greek (6 verified Bolls.life versions)
        BibleTranslationOption(code: "NA28", name: "Novum Testamentum Graece (NA28)", language: "Greek Ελληνικά", bollsCode: "NA28"),
        BibleTranslationOption(code: "SBLGNT", name: "SBL Greek New Testament", language: "Greek Ελληνικά", bollsCode: "SBLGNT"),
        BibleTranslationOption(code: "TR", name: "Textus Receptus (1624)", language: "Greek Ελληνικά", bollsCode: "TR"),
        BibleTranslationOption(code: "LXX", name: "Septuagint (LXX)", language: "Greek Ελληνικά", bollsCode: "LXX"),
        BibleTranslationOption(code: "TISCH", name: "Tischendorf Greek NT (Strong's)", language: "Greek Ελληνικά", bollsCode: "TISCH"),
        BibleTranslationOption(code: "NTGT", name: "Greek NT Tischendorf 8th Ed.", language: "Greek Ελληνικά", bollsCode: "NTGT"),

        // Original Hebrew (5 verified Bolls.life versions)
        BibleTranslationOption(code: "WLC", name: "Westminster Leningrad Codex", language: "Hebrew עברית", bollsCode: "WLC"),
        BibleTranslationOption(code: "WLCa", name: "WLC (Vowels, Accents & Strong's)", language: "Hebrew עברית", bollsCode: "WLCa"),
        BibleTranslationOption(code: "WLCC", name: "WLC (Consonants)", language: "Hebrew עברית", bollsCode: "WLCC"),
        BibleTranslationOption(code: "HAC", name: "Aleppo Codex (Tanah)", language: "Hebrew עברית", bollsCode: "HAC"),
        BibleTranslationOption(code: "DHNT", name: "Delitzsch Hebrew New Testament", language: "Hebrew עברית", bollsCode: "DHNT"),
    ]

    static let featuredVerses: [CuratedVerse] = [
        CuratedVerse(ref: "John 3:16", book: "John", chapter: 3, verse: 16, text: "For God so loved the world, that he gave his only begotten Son, that whosoever believeth in him should not perish, but have everlasting life.", theme: "Love"),
        CuratedVerse(ref: "Psalm 23:1", book: "Psalms", chapter: 23, verse: 1, text: "The LORD is my shepherd; I shall not want.", theme: "Peace"),
        CuratedVerse(ref: "Philippians 4:13", book: "Philippians", chapter: 4, verse: 13, text: "I can do all things through Christ which strengtheneth me.", theme: "Strength"),
        CuratedVerse(ref: "Jeremiah 29:11", book: "Jeremiah", chapter: 29, verse: 11, text: "For I know the thoughts that I think toward you, saith the LORD, thoughts of peace, and not of evil, to give you an expected end.", theme: "Hope"),
        CuratedVerse(ref: "Romans 8:28", book: "Romans", chapter: 8, verse: 28, text: "And we know that all things work together for good to them that love God, to them who are the called according to his purpose.", theme: "Faith"),
        CuratedVerse(ref: "Isaiah 40:31", book: "Isaiah", chapter: 40, verse: 31, text: "But they that wait upon the LORD shall renew their strength; they shall mount up with wings as eagles.", theme: "Renewal"),
    ]

    static let discoverVerses: [String: [CuratedVerse]] = [
        "general": featuredVerses,
        "men": [
            CuratedVerse(ref: "Joshua 1:9", book: "Joshua", chapter: 1, verse: 9, text: "Be strong and of a good courage; be not afraid, neither be thou dismayed: for the LORD thy God is with thee whithersoever thou goest.", theme: "Courage"),
            CuratedVerse(ref: "1 Corinthians 16:13", book: "1 Corinthians", chapter: 16, verse: 13, text: "Watch ye, stand fast in the faith, quit you like men, be strong.", theme: "Strength"),
            CuratedVerse(ref: "Proverbs 27:17", book: "Proverbs", chapter: 27, verse: 17, text: "Iron sharpeneth iron; so a man sharpeneth the countenance of his friend.", theme: "Brotherhood"),
        ],
        "women": [
            CuratedVerse(ref: "Proverbs 31:25", book: "Proverbs", chapter: 31, verse: 25, text: "Strength and honour are her clothing; and she shall rejoice in time to come.", theme: "Strength"),
            CuratedVerse(ref: "1 Peter 3:4", book: "1 Peter", chapter: 3, verse: 4, text: "The hidden man of the heart, in that which is not corruptible, even the ornament of a meek and quiet spirit, which is in the sight of God of great price.", theme: "Grace"),
            CuratedVerse(ref: "Psalm 139:14", book: "Psalms", chapter: 139, verse: 14, text: "I will praise thee; for I am fearfully and wonderfully made: marvellous are thy works.", theme: "Identity"),
        ],
        "youth": [
            CuratedVerse(ref: "1 Timothy 4:12", book: "1 Timothy", chapter: 4, verse: 12, text: "Let no man despise thy youth; but be thou an example of the believers, in word, in conversation, in charity, in spirit, in faith, in purity.", theme: "Identity"),
            CuratedVerse(ref: "Psalm 119:9", book: "Psalms", chapter: 119, verse: 9, text: "Wherewithal shall a young man cleanse his way? by taking heed thereto according to thy word.", theme: "Purity"),
            CuratedVerse(ref: "Jeremiah 29:11", book: "Jeremiah", chapter: 29, verse: 11, text: "For I know the thoughts that I think toward you, saith the LORD, thoughts of peace, and not of evil, to give you an expected end.", theme: "Purpose"),
        ],
        "kids": [
            CuratedVerse(ref: "Philippians 4:13", book: "Philippians", chapter: 4, verse: 13, text: "I can do all this through him who gives me strength.", theme: "Strength"),
            CuratedVerse(ref: "Proverbs 3:5", book: "Proverbs", chapter: 3, verse: 5, text: "Trust in the LORD with all thine heart; and lean not unto thine own understanding.", theme: "Trust"),
            CuratedVerse(ref: "John 3:16", book: "John", chapter: 3, verse: 16, text: "For God so loved the world, that he gave his only begotten Son.", theme: "Love"),
        ],
        "marriage": [
            CuratedVerse(ref: "1 Corinthians 13:4", book: "1 Corinthians", chapter: 13, verse: 4, text: "Charity suffereth long, and is kind; charity envieth not; charity vaunteth not itself, is not puffed up.", theme: "Love"),
            CuratedVerse(ref: "Ephesians 5:25", book: "Ephesians", chapter: 5, verse: 25, text: "Husbands, love your wives, even as Christ also loved the church, and gave himself for it.", theme: "Covenant"),
            CuratedVerse(ref: "Proverbs 18:22", book: "Proverbs", chapter: 18, verse: 22, text: "Whoso findeth a wife findeth a good thing, and obtaineth favour of the LORD.", theme: "Marriage"),
        ],
        "new_believer": [
            CuratedVerse(ref: "Ephesians 2:8", book: "Ephesians", chapter: 2, verse: 8, text: "For by grace are ye saved through faith; and that not of yourselves: it is the gift of God.", theme: "Grace"),
            CuratedVerse(ref: "2 Corinthians 5:17", book: "2 Corinthians", chapter: 5, verse: 17, text: "Therefore if any man be in Christ, he is a new creature: old things are passed away; behold, all things are become new.", theme: "New Life"),
            CuratedVerse(ref: "Romans 10:9", book: "Romans", chapter: 10, verse: 9, text: "That if thou shalt confess with thy mouth the Lord Jesus, and shalt believe in thine heart that God hath raised him from the dead, thou shalt be saved.", theme: "Salvation"),
        ]
    ]

    static let presetPlans: [PresetPlan] = [
        // ── ENGLISH PLANS (12 Subject-Matched Editorial Plans) ─────────────────
        PresetPlan(
            title: "Paul & The Gospel",
            description: "10 days sailing through the grace, mission, and unshakable joy of Paul's letters",
            durationDays: 10,
            category: "general",
            lang: "en",
            icon: "water.waves",
            photo: "sea_boat",
            accentHex: "#3C7EA6",
            coverLabel: "PAUL &\nGOSPEL",
            days: [
                PresetPlanDay(day: 1, title: "Not Ashamed of the Gospel", verses: ["Romans 1:16-17"], devotional: "The Gospel is not good advice for self-improvement — it is the living power of God that rescues, transforms, and renews everyone who believes.", prayer: "Father, renew my wonder at the Gospel today. Let Your grace overflow through my life. Amen."),
                PresetPlanDay(day: 2, title: "No Condemnation in Christ", verses: ["Romans 8:1-4", "Romans 8:38-39"], devotional: "Because Christ stood in your place, shame no longer holds the microphone. Nothing in all creation can separate you from God's covenant love.", prayer: "Jesus, thank You that I stand fully loved and forgiven in You today. Amen."),
                PresetPlanDay(day: 3, title: "Joy in Every Season", verses: ["Philippians 4:4-9"], devotional: "Paul wrote about overflowing joy from a Roman prison cell — proving Christian joy rests in Christ's nearness, never shifting circumstances.", prayer: "Lord, anchor my joy in Your presence rather than my circumstances. Amen."),
            ]
        ),
        PresetPlan(
            title: "Holy Week: Journey to the Cross",
            description: "7 sacred days walking with Jesus from Palm Sunday to the empty tomb",
            durationDays: 7,
            category: "general",
            lang: "en",
            icon: "leaf.fill",
            photo: "olive_gold",
            accentHex: "#A83E28",
            coverLabel: "Holy\nWeek",
            days: [
                PresetPlanDay(day: 1, title: "The Humble King Enters", verses: ["Matthew 21:1-11"], devotional: "Jesus entered Jerusalem not on a warhorse of domination, but on a colt of peace — showing us a Kingdom built on sacrificial love.", prayer: "King Jesus, I welcome You into every corner of my heart today. Hosanna! Amen."),
                PresetPlanDay(day: 2, title: "The Upper Room & the Basin", verses: ["John 13:1-17"], devotional: "Knowing all authority belonged to Him, Jesus picked up a towel and washed His disciples' feet. Greatness in God's Kingdom always kneels to serve.", prayer: "Lord, shape my heart with Your servant humility today. Amen."),
                PresetPlanDay(day: 3, title: "He Is Risen", verses: ["Luke 24:1-12"], devotional: "The stone was rolled away not to let Jesus out, but to let us see in: death is defeated and living hope has dawned forever.", prayer: "Risen Savior, fill my home and my heart with resurrection hope today. Amen."),
            ]
        ),
        PresetPlan(
            title: "Teach Us to Pray",
            description: "14 days learning the rhythm, intimacy, and quiet power of authentic prayer",
            durationDays: 14,
            category: "general",
            lang: "en",
            icon: "hands.sparkles.fill",
            photo: "pray_chapel",
            accentHex: "#495672",
            coverLabel: "TEACH US\nTO PRAY",
            days: [
                PresetPlanDay(day: 1, title: "Our Father in Heaven", verses: ["Matthew 6:5-13", "Luke 11:1-4"], devotional: "Prayer begins not with striving to impress God, but with resting in the name Jesus gave us: 'Our Father' — attentive, near, and good.", prayer: "Father, teach me to pray with childlike honesty and quiet trust. Amen."),
                PresetPlanDay(day: 2, title: "Listening in the Secret Place", verses: ["1 Kings 19:11-13", "Psalms 46:10"], devotional: "Often God speaks not in the noise of the wind or fire, but in a gentle whisper heard when our hurried souls grow still.", prayer: "Quiet my anxious thoughts today so I may hear Your gentle voice. Amen."),
                PresetPlanDay(day: 3, title: "Boldness at the Throne of Grace", verses: ["Hebrews 4:14-16"], devotional: "Because Jesus is our compassionate High Priest, we don't tiptoe in fear — we approach the throne of grace with confidence for timely mercy.", prayer: "Thank You, Jesus, for welcoming me boldly into grace and mercy today. Amen."),
            ]
        ),
        PresetPlan(
            title: "Believe & Rest in His Promise",
            description: "14 days trading striving for deep trust and spiritual rest in God's inheritance",
            durationDays: 14,
            category: "general",
            lang: "en",
            icon: "sun.horizon.fill",
            photo: "rest_summit",
            accentHex: "#2F8A9C",
            coverLabel: "BELIEVE\n& REST",
            days: [
                PresetPlanDay(day: 1, title: "Entering His Rest", verses: ["Hebrews 4:1-11", "Matthew 11:28-30"], devotional: "Rest is not laziness — it is the courageous confession that God is faithful even while we lay down our striving.", prayer: "Lord, I release the weight I was never meant to carry and receive Your rest. Amen."),
                PresetPlanDay(day: 2, title: "Unshakable Inheritance", verses: ["Ephesians 1:11-14", "1 Peter 1:3-5"], devotional: "Your future is sealed by the Spirit and guarded by God's power. Walk today from abundance, not scarcity.", prayer: "Father, open my eyes to the inheritance of peace and purpose You have prepared. Amen."),
            ]
        ),
        PresetPlan(
            title: "Kingdom Fathers",
            description: "21 days blessing, guiding, and covering your family with the Father's heart",
            durationDays: 21,
            category: "men",
            lang: "en",
            icon: "figure.2.and.child.holdinghands",
            photo: "fathers_light",
            accentHex: "#C78D4E",
            coverLabel: "KINGDOM\nFATHERS",
            days: [
                PresetPlanDay(day: 1, title: "The Heart of the Father", verses: ["Luke 15:20-24", "Psalms 103:13"], devotional: "Before a father ever corrects or instructs, he mirrors God by running toward his children with compassion and delight.", prayer: "Heavenly Father, pour Your patience, wisdom, and tender strength into how I love my family. Amen."),
                PresetPlanDay(day: 2, title: "Building a Legacy of Faith", verses: ["Deuteronomy 6:4-9", "Joshua 24:15"], devotional: "Faith is caught more than taught — woven into meals, car rides, forgiveness, and daily prayer around the table.", prayer: "Lord, let our home be filled with Your peace, laughter, and Word. Amen."),
            ]
        ),
        PresetPlan(
            title: "New Believer Foundation",
            description: "A 30-day journey through the essentials of Christian faith",
            durationDays: 30,
            category: "new_believer",
            lang: "en",
            icon: "leaf.fill",
            photo: "forest",
            accentHex: "#4E7A56",
            coverLabel: "NEW\nBELIEVER",
            days: [
                PresetPlanDay(day: 1, title: "Who Is God?", verses: ["John 1:1-14"], devotional: "In the beginning was the Word, and the Word was with God, and the Word was God. From eternity past, God has existed — not as a concept or distant force, but as a living, loving Person. Sit with the mystery of His eternal nature today.", prayer: "Father, open my eyes to who You truly are. I come to You with curiosity and humility. Teach me Your nature. Amen."),
                PresetPlanDay(day: 2, title: "God's Love for You", verses: ["John 3:16-17", "Romans 5:8"], devotional: "Before you did a single thing to deserve it, God loved you. This is not performance-based love. God's love is radical, costly, and completely unconditional. You don't earn it — you simply receive it.", prayer: "Father, help me receive Your love today. Let it change how I see myself. Amen."),
                PresetPlanDay(day: 3, title: "The Gift of Salvation", verses: ["Ephesians 2:8-9", "Romans 10:9-10"], devotional: "Salvation cannot be earned through good deeds, religious rituals, or personal effort. The Greek word for grace is 'charis' — unmerited favor. God gives freely what we could never buy.", prayer: "Jesus, I believe You died for me and rose again. I receive You as Lord and Savior of my life. Amen."),
                PresetPlanDay(day: 4, title: "Walking in the Spirit", verses: ["Galatians 5:22-25"], devotional: "Spiritual fruit grows naturally when we abide close to the Vine rather than striving in our own strength.", prayer: "Father, fill me with Your Spirit and grow Your fruit in me each day. Amen."),
                PresetPlanDay(day: 5, title: "The Power of Scripture", verses: ["2 Timothy 3:16-17", "Psalm 119:105"], devotional: "God's Word is not an ancient museum piece — it is living light for your next step today.", prayer: "Father, let Your Word be a lamp to my feet and a light to my path. Amen."),
            ]
        ),
        PresetPlan(
            title: "Psalms of David",
            description: "Journey through the heart of worship and honest prayer in 30 days",
            durationDays: 30,
            category: "general",
            lang: "en",
            icon: "music.note",
            photo: "starfield",
            accentHex: "#5B6D94",
            coverLabel: "PSALMS OF\nDAVID",
            days: [
                PresetPlanDay(day: 1, title: "The Blessed Life", verses: ["Psalms 1"], devotional: "Blessing is found in delight. When you delight in God's Word, meditating on it day and night, you become like a tree planted by streams of water.", prayer: "Father, let Your Word be my delight, not merely a duty. Plant me deep beside living water. Amen."),
                PresetPlanDay(day: 2, title: "The Lord My Shepherd", verses: ["Psalms 23"], devotional: "Notice the shift from 'He' to 'You' in verse 4. In the dark valley, the relationship becomes deeply personal. You are never alone.", prayer: "Good Shepherd, walk with me through every valley. I trust You completely. Amen."),
                PresetPlanDay(day: 3, title: "Crying Out to God", verses: ["Psalms 22:1-11"], devotional: "Authentic faith doesn't pretend — it brings honest pain into God's presence and discovers His steadfast faithfulness.", prayer: "Father, I bring You what I have carried silently. Hear my cry and anchor my heart. Amen."),
                PresetPlanDay(day: 4, title: "Create in Me a Clean Heart", verses: ["Psalms 51:1-12"], devotional: "True restoration begins not with hiding our failure, but with honest repentance before a merciful Father.", prayer: "Create in me a clean heart and renew a steadfast spirit within me. Amen."),
            ]
        ),
        PresetPlan(
            title: "Men of Integrity",
            description: "30 days of strength, honor, and godly manhood rooted in Scripture",
            durationDays: 30,
            category: "men",
            lang: "en",
            icon: "shield.fill",
            photo: "mountains",
            accentHex: "#B58D43",
            coverLabel: "MEN OF\nINTEGRITY",
            days: [
                PresetPlanDay(day: 1, title: "Be Strong & Courageous", verses: ["Joshua 1:1-9"], devotional: "Four times God tells Joshua: be strong and courageous. True godly courage is not bravado — it is a settled trust in the presence of God wherever you go.", prayer: "Father, give me courage rooted in knowing You walk beside me today. Amen."),
                PresetPlanDay(day: 2, title: "The Heart of a Leader", verses: ["1 Samuel 16:1-13"], devotional: "Man looks at outward appearance, but the Lord looks at the hidden heart. Character formed in secret determines leadership in public.", prayer: "Father, purify my heart in secret more than my reputation in public. Amen."),
                PresetPlanDay(day: 3, title: "Iron Sharpens Iron", verses: ["Proverbs 27:17", "Ecclesiastes 4:9-12"], devotional: "No man was designed to fight spiritual battles alone. Brotherhood strengthens endurance and guards integrity.", prayer: "Father, surround me with faithful brothers and make me a man who strengthens others. Amen."),
            ]
        ),
        PresetPlan(
            title: "Proverbs 31 Woman",
            description: "A 31-day devotional journey through noble strength, wisdom, and grace",
            durationDays: 31,
            category: "women",
            lang: "en",
            icon: "heart.fill",
            photo: "lily",
            accentHex: "#C97A7E",
            coverLabel: "PROVERBS 31\nWOMAN",
            days: [
                PresetPlanDay(day: 1, title: "A Noble Character", verses: ["Proverbs 31:10-12"], devotional: "The Hebrew word translated 'noble' is 'chayil' — used for mighty warriors. The Proverbs 31 woman is clothed with quiet strength and steadfast wisdom.", prayer: "Father, build noble character in me. Let my strength flow from You, not striving. Amen."),
                PresetPlanDay(day: 2, title: "Clothed with Dignity", verses: ["Proverbs 31:25-26"], devotional: "She can smile at the future because her confidence rests in God's faithfulness rather than shifting circumstances.", prayer: "Father, clothe me in strength, kindness, and wisdom for every conversation today. Amen."),
                PresetPlanDay(day: 3, title: "Unfading Beauty", verses: ["1 Peter 3:3-4", "Psalms 139:14"], devotional: "True beauty is the serene radiance of a heart fully anchored in the Father's love.", prayer: "Thank You that I am fearfully and wonderfully made. Quiet my soul in Your love. Amen."),
            ]
        ),
        PresetPlan(
            title: "Youth Identity",
            description: "Who am I? 21 days discovering your true identity and calling in Christ",
            durationDays: 21,
            category: "youth",
            lang: "en",
            icon: "bolt.fill",
            photo: "sunrise",
            accentHex: "#D97F3E",
            coverLabel: "YOUTH\nIDENTITY",
            days: [
                PresetPlanDay(day: 1, title: "Made in His Image", verses: ["Genesis 1:26-27", "Psalms 139:13-14"], devotional: "You are not an accident. You were deliberately crafted by the God who spoke galaxies into existence — and He made you in His image.", prayer: "Father, I receive the truth that I am wonderfully made. Help me live from that truth today. Amen."),
                PresetPlanDay(day: 2, title: "Set an Example", verses: ["1 Timothy 4:12"], devotional: "God doesn't wait for you to grow older before calling you to lead with integrity, love, and courage.", prayer: "Father, let my speech, love, and faith reflect Christ right where I am. Amen."),
                PresetPlanDay(day: 3, title: "Anchored in Purpose", verses: ["Jeremiah 29:11", "Proverbs 3:5-6"], devotional: "When comparison and pressure pull in every direction, God's voice brings clarity and peace.", prayer: "Guide my steps and direct my future according to Your good purpose. Amen."),
            ]
        ),
        PresetPlan(
            title: "Sacred Marriage",
            description: "30 days strengthening covenant love, grace, and unity in marriage",
            durationDays: 30,
            category: "marriage",
            lang: "en",
            icon: "sparkles",
            photo: "goldenhour",
            accentHex: "#B86E58",
            coverLabel: "SACRED\nMARRIAGE",
            days: [
                PresetPlanDay(day: 1, title: "The Original Design", verses: ["Genesis 2:18-25"], devotional: "Before sin ever entered the world, God instituted marriage and called it very good — two distinct lives reflecting His unity.", prayer: "Father, restore and deepen the covenant unity You designed for our marriage. Amen."),
                PresetPlanDay(day: 2, title: "Patient & Kind Love", verses: ["1 Corinthians 13:4-7"], devotional: "Covenant love is practiced in ordinary moments: choosing patience over haste, tenderness over pride.", prayer: "Teach us to love each other with Your patient, enduring grace today. Amen."),
                PresetPlanDay(day: 3, title: "Serving One Another", verses: ["Ephesians 5:21-25"], devotional: "Christ-centered marriage thrives when both spouses compete to serve and honor each other first.", prayer: "Show me one practical way to honor and serve my spouse today. Amen."),
            ]
        ),
        PresetPlan(
            title: "Kids Bible Heroes",
            description: "14 fun family devotionals exploring courage, trust, and God's big love",
            durationDays: 14,
            category: "kids",
            lang: "en",
            icon: "star.fill",
            photo: "wheat",
            accentHex: "#D49B35",
            coverLabel: "KIDS BIBLE\nHEROES",
            days: [
                PresetPlanDay(day: 1, title: "David & the Giant", verses: ["1 Samuel 17:45-47"], devotional: "David was small, but he trusted a very big God! Whenever something feels scary, remember God is right beside you.", prayer: "Thank You, God, for being bigger than every fear. Help me be brave today! Amen."),
                PresetPlanDay(day: 2, title: "Daniel in the Lions' Den", verses: ["Daniel 6:16-22"], devotional: "Daniel kept praying even when it was hard, and God sent an angel to keep him safe all night long.", prayer: "God, thank You that You always hear my prayers and watch over me. Amen."),
                PresetPlanDay(day: 3, title: "Jesus Calms the Storm", verses: ["Mark 4:35-41"], devotional: "Even the wind and waves obey Jesus! Whenever our hearts feel stormy, Jesus brings peace.", prayer: "Jesus, thank You for bringing peace to my heart and my family. Amen."),
            ]
        ),
        PresetPlan(
            title: "Peace in Anxious Times",
            description: "14 days trading worry and overwhelm for the steady peace of Christ",
            durationDays: 14,
            category: "general",
            lang: "en",
            icon: "wind",
            photo: "stillwaters",
            accentHex: "#4D8285",
            coverLabel: "PEACE IN\nEVERY STORM",
            days: [
                PresetPlanDay(day: 1, title: "Guard Your Heart with Peace", verses: ["Philippians 4:6-7"], devotional: "God invites you to exchange anxious loops for honest prayer — and promises a peace that surpasses every anxious calculation.", prayer: "Father, I hand You every burden I've carried today. Guard my heart and mind in Christ. Amen."),
                PresetPlanDay(day: 2, title: "Cast Every Care on Him", verses: ["1 Peter 5:7", "Matthew 11:28-30"], devotional: "You were never meant to shoulder tomorrow's weight today. Rest is an act of trust.", prayer: "Jesus, I lay down my exhaustion and receive Your gentle rest. Amen."),
            ]
        ),

        // ── SPANISH PLANS (13 Subject-Matched Editorial Plans) ──
        PresetPlan(
            title: "Pablo y el Evangelio",
            description: "10 días navegando por la gracia, la misión y el gozo firme de las cartas de Pablo",
            durationDays: 10,
            category: "general",
            lang: "es",
            icon: "water.waves",
            photo: "sea_boat",
            accentHex: "#3C7EA6",
            coverLabel: "PABLO Y EL\nEVANGELIO",
            days: [
                PresetPlanDay(day: 1, title: "El Poder del Evangelio", verses: ["Romanos 1:16-17"], devotional: "El Evangelio no es un simple consejo de superación: es el poder vivo de Dios que rescata, transforma y renueva a todo aquel que cree.", prayer: "Padre, renueva hoy mi asombro por Tu Evangelio y llena mi vida de Tu gracia. Amén."),
                PresetPlanDay(day: 2, title: "Ninguna Condenación en Cristo", verses: ["Romanos 8:1-4", "Romanos 8:38-39"], devotional: "Porque Cristo ocupó nuestro lugar, la culpa ya no tiene la última palabra. Nada en toda la creación podrá separarte del amor de Dios.", prayer: "Jesús, gracias porque en Ti camino plenamente amado, libre y perdonado. Amén."),
                PresetPlanDay(day: 3, title: "Gozo en Todo Tiempo", verses: ["Filipenses 4:4-9"], devotional: "Pablo escribió sobre el gozo inagotable desde una prisión en Roma, demostrando que el gozo verdadero nace de la cercanía de Cristo.", prayer: "Señor, ancla mi gozo en Tu presencia fiel por encima de cualquier circunstancia. Amén."),
            ]
        ),
        PresetPlan(
            title: "Semana Santa",
            description: "7 días caminando junto a Jesús desde el Domingo de Ramos hasta la tumba vacía",
            durationDays: 7,
            category: "general",
            lang: "es",
            icon: "leaf.fill",
            photo: "olive_gold",
            accentHex: "#A83E28",
            coverLabel: "Semana\nSanta",
            days: [
                PresetPlanDay(day: 1, title: "El Rey Humilde Entra", verses: ["Mateo 21:1-11"], devotional: "Jesús entró a Jerusalén no en un caballo de guerra sino en un pollino de paz, revelando un Reino edificado sobre el amor sacrificial.", prayer: "Rey Jesús, te recibo hoy en cada rincón de mi corazón y de mi hogar. Amén."),
                PresetPlanDay(day: 2, title: "El Aposento Alto y la Toalla", verses: ["Juan 13:1-17"], devotional: "Sabiendo que toda autoridad le pertenecía, Jesús tomó una toalla y lavó los pies de sus discípulos. En Su Reino, la grandeza siempre sirve.", prayer: "Señor, forma en mí un corazón humilde que refleje Tu amor sirviendo a otros. Amén."),
                PresetPlanDay(day: 3, title: "¡Él Ha Resucitado!", verses: ["Lucas 24:1-12"], devotional: "La piedra fue removida no para que Jesús saliera, sino para que nosotros viéramos que la muerte fue vencida y la esperanza viva amaneció.", prayer: "Salvador resucitado, llena hoy mi casa y mi alma con Tu esperanza viva. Amén."),
            ]
        ),
        PresetPlan(
            title: "Enséñanos a Orar",
            description: "14 días cultivando intimidad, constancia y poder en el lugar secreto de oración",
            durationDays: 14,
            category: "general",
            lang: "es",
            icon: "hands.sparkles.fill",
            photo: "pray_chapel",
            accentHex: "#495672",
            coverLabel: "ENSÉÑANOS\nA ORAR",
            days: [
                PresetPlanDay(day: 1, title: "Padre Nuestro", verses: ["Mateo 6:5-13", "Lucas 11:1-4"], devotional: "La oración no comienza tratando de impresionar a Dios, sino descansando en el nombre que Jesús nos enseñó: Padre nuestro, cercano y fiel.", prayer: "Padre, enséñame a orar con sinceridad, confianza y deleite en Tu presencia. Amén."),
                PresetPlanDay(day: 2, title: "Escuchar en el Silencio", verses: ["1 Reyes 19:11-13", "Salmos 46:10"], devotional: "Muchas veces Dios no habla en el ruido de la prisa, sino en un silbo apacible que se escucha cuando aquietamos el alma delante de Él.", prayer: "Aquieta hoy mis pensamientos para discernir con claridad Tu voz. Amén."),
                PresetPlanDay(day: 3, title: "Confiados al Trono de Gracia", verses: ["Hebreos 4:14-16"], devotional: "Porque Jesús es nuestro Sumo Sacerdote compasivo, podemos acercarnos confiadamente al trono de la gracia para hallar oportuno socorro.", prayer: "Gracias Jesús por recibirme hoy con misericordia y gracia oportuna. Amén."),
            ]
        ),
        PresetPlan(
            title: "Creer y Descansar, Para Su Herencia Alcanzar",
            description: "14 días cambiando el afán por una fe serena que abraza las promesas de Dios",
            durationDays: 14,
            category: "general",
            lang: "es",
            icon: "sun.horizon.fill",
            photo: "rest_summit",
            accentHex: "#2F8A9C",
            coverLabel: "CREER Y\nDESCANSAR",
            days: [
                PresetPlanDay(day: 1, title: "Entrando en Su Reposo", verses: ["Hebreos 4:1-11", "Mateo 11:28-30"], devotional: "Descansar en Dios no es pasividad: es la confesión valiente de que Él es fiel incluso cuando soltamos el control y el agotamiento.", prayer: "Señor, entrego hoy el peso que no me corresponde cargar y recibo Tu reposo. Amén."),
                PresetPlanDay(day: 2, title: "Herencia Incorruptible", verses: ["Efesios 1:11-14", "1 Pedro 1:3-5"], devotional: "Tu futuro está sellado por el Espíritu Santo y guardado por el poder de Dios. Camina hoy desde Su abundancia y paz.", prayer: "Padre, abre mis ojos para caminar con seguridad en la herencia que preparaste. Amén."),
            ]
        ),
        PresetPlan(
            title: "Padres del Reino",
            description: "21 días bendiciendo, formando y cubriendo a tu familia con el corazón del Padre",
            durationDays: 21,
            category: "men",
            lang: "es",
            icon: "figure.2.and.child.holdinghands",
            photo: "fathers_light",
            accentHex: "#C78D4E",
            coverLabel: "PADRES\nDEL REINO",
            days: [
                PresetPlanDay(day: 1, title: "El Corazón del Padre", verses: ["Lucas 15:20-24", "Salmos 103:13"], devotional: "Antes de corregir o instruir, un padre refleja a Dios cuando corre hacia sus hijos con compasión, presencia y deleite.", prayer: "Padre celestial, derrama Tu paciencia, sabiduría y ternura en mi forma de amar a mi familia. Amén."),
                PresetPlanDay(day: 2, title: "Un Legado de Fe en Casa", verses: ["Deuteronomio 6:4-9", "Josué 24:15"], devotional: "La fe se contagia más en lo cotidiano que en los discursos: en la mesa, en el perdón pronto y en la oración diaria en familia.", prayer: "Señor, haz de nuestro hogar un altar de paz, alegría y fidelidad a Tu Palabra. Amén."),
            ]
        ),
        PresetPlan(
            title: "Hombres de Integridad",
            description: "30 días de fortaleza, carácter noble y hombría piadosa",
            durationDays: 30,
            category: "men",
            lang: "es",
            icon: "shield.fill",
            photo: "mountains",
            accentHex: "#B58D43",
            coverLabel: "HOMBRES DE\nINTEGRIDAD",
            days: [
                PresetPlanDay(day: 1, title: "Sé Fuerte y Valiente", verses: ["Josué 1:1-9"], devotional: "Cuatro veces Dios le dice a Josué: sé fuerte y valiente. El verdadero valor piadoso no es valentía autogenerada, sino una confianza firme en la presencia constante de Dios dondequiera que vayas.", prayer: "Padre, dame la valentía que nace de saber que caminas conmigo hoy. Doy el paso con fe. Amén."),
                PresetPlanDay(day: 2, title: "El Corazón de un Líder", verses: ["1 Samuel 16:1-13"], devotional: "El hombre mira la apariencia exterior, pero el Señor mira el corazón. Quien eres en lo secreto define tu autoridad espiritual en lo público.", prayer: "Padre, purifica mi corazón en lo secreto y fórmame como un hombre íntegro. Amén."),
                PresetPlanDay(day: 3, title: "Hierro con Hierro", verses: ["Proverbios 27:17", "1 Corintios 16:13"], devotional: "Ningún hombre fue diseñado para caminar solo. La hermandad piadosa afila el carácter y sostiene en tiempos de prueba.", prayer: "Padre, rodéame de hermanos fieles y hazme un hombre que edifique a otros. Amén."),
            ]
        ),
        PresetPlan(
            title: "Fundamentos de la Fe",
            description: "30 días descubriendo los pilares esenciales de la vida cristiana",
            durationDays: 30,
            category: "new_believer",
            lang: "es",
            icon: "leaf.fill",
            photo: "forest",
            accentHex: "#4E7A56",
            coverLabel: "FUNDAMENTOS\nDE LA FE",
            days: [
                PresetPlanDay(day: 1, title: "¿Quién Es Dios?", verses: ["Juan 1:1-14"], devotional: "En el principio era el Verbo, y el Verbo era con Dios, y el Verbo era Dios. Desde la eternidad, Dios ha existido — no como un concepto lejano, sino como una Persona viva y amorosa. Hoy, dedica tiempo a contemplar la naturaleza eterna de Dios. Él es el Creador increado, y todo fluye de Él.", prayer: "Padre, abre mis ojos para conocerte como realmente eres. Vengo a ti con humildad y gratitud. Enséñame Tu corazón. Amén."),
                PresetPlanDay(day: 2, title: "El Amor de Dios por Ti", verses: ["Juan 3:16", "Romanos 5:8"], devotional: "Antes de que hicieras una sola cosa para merecerlo, Dios ya te amaba. Mientras aún estábamos rotos, Cristo dio su vida por nosotros. Este no es un amor basado en el rendimiento — es radical, costoso y completamente incondicional. No te lo ganas; simplemente lo recibes.", prayer: "Padre, ayúdame a recibir Tu amor hoy. Que transforme la forma en que me veo a mí mismo y a los demás. Amén."),
                PresetPlanDay(day: 3, title: "La Gracia Salvadora", verses: ["Efesios 2:8-9", "Romanos 10:9-10"], devotional: "La salvación no se gana mediante buenas obras, rituales ni esfuerzo propio. Es un regalo ofrecido libremente y recibido por fe. La palabra griega 'charis' significa favor inmerecido: Dios da lo que nunca podríamos comprar.", prayer: "Jesús, creo que moriste por mí y resucitaste. Te recibo como Señor y Salvador de mi vida. Gracias por Tu gracia. Amén."),
                PresetPlanDay(day: 4, title: "Caminando en el Espíritu", verses: ["Gálatas 5:22-25"], devotional: "El fruto del Espíritu no nace del esfuerzo ansioso sino de permanecer cerca de la Vid verdadera cada día.", prayer: "Padre, lléname hoy de Tu Espíritu y produce en mí amor, gozo y paz. Amén."),
                PresetPlanDay(day: 5, title: "Lámpara a Mis Pies", verses: ["Salmos 119:105", "2 Timoteo 3:16-17"], devotional: "Las Sagradas Escrituras no son un libro antiguo olvidado; son luz viva que ilumina cada decisión de tu camino.", prayer: "Padre, que Tu Palabra guíe mis pasos y renueve mi mente hoy. Amén."),
            ]
        ),
        PresetPlan(
            title: "Salmos de David",
            description: "30 días recorriendo el corazón de la adoración y la oración sincera",
            durationDays: 30,
            category: "general",
            lang: "es",
            icon: "music.note",
            photo: "starfield",
            accentHex: "#5B6D94",
            coverLabel: "SALMOS DE\nDAVID",
            days: [
                PresetPlanDay(day: 1, title: "La Vida Bienaventurada", verses: ["Salmos 1"], devotional: "El primer Salmo marca el tono de toda la vida espiritual: la verdadera bendición nace del deleite en la Palabra de Dios, plantados junto a corrientes de aguas vivas.", prayer: "Padre, que Tu Palabra sea mi deleite diario y no solo un deber. Amén."),
                PresetPlanDay(day: 2, title: "El Señor es Mi Pastor", verses: ["Salmos 23"], devotional: "Observa cómo David pasa de hablar de 'Él' a hablar directamente con 'Tú' en el valle de sombra. En los momentos más oscuros, nuestra relación con el Padre se vuelve profundamente personal.", prayer: "Buen Pastor, camina conmigo hoy; confío en que nada me faltará en Ti. Amén."),
                PresetPlanDay(day: 3, title: "Clamando con Sinceridad", verses: ["Salmos 22:1-11"], devotional: "La fe auténtica no finge estar siempre bien: lleva su dolor honesto ante Dios y descubre que Él sigue siendo fiel y cercano.", prayer: "Padre, pongo delante de Ti lo que llevo en silencio. Escucha mi clamor y fortalece mi fe. Amén."),
                PresetPlanDay(day: 4, title: "Crea en Mí un Corazón Limpio", verses: ["Salmos 51:1-12"], devotional: "La restauración verdadera comienza cuando nos acercamos con sinceridad y humildad al Padre rico en misericordia.", prayer: "Crea en mí, oh Dios, un corazón limpio y renueva un espíritu recto dentro de mí. Amén."),
            ]
        ),
        PresetPlan(
            title: "Mujer de Virtud",
            description: "31 días descubriendo la belleza, sabiduría y fuerza de la mujer piadosa",
            durationDays: 31,
            category: "women",
            lang: "es",
            icon: "heart.fill",
            photo: "lily",
            accentHex: "#C97A7E",
            coverLabel: "MUJER DE\nVIRTUD",
            days: [
                PresetPlanDay(day: 1, title: "Una Mujer Noble", verses: ["Proverbios 31:10-12"], devotional: "La palabra hebrea traducida como 'noble' o 'virtuosa' es 'chayil' — usada para guerreros valientes. La mujer de Proverbios 31 está vestida de fuerza, sabiduría y dignidad que provienen de Dios.", prayer: "Padre, construye en mí un carácter noble. Que mi fortaleza venga de Ti y no del agotamiento propio. Amén."),
                PresetPlanDay(day: 2, title: "Vestida de Fuerza y Dignidad", verses: ["Proverbios 31:25-26"], devotional: "Sonríe ante el mañana porque su seguridad no depende de las circunstancias cambiantes sino del Dios que sostiene su futuro.", prayer: "Padre, llena hoy mis palabras de sabiduría y mi corazón de paz hacia el porvenir. Amén."),
                PresetPlanDay(day: 3, title: "Belleza Incorruptible", verses: ["1 Pedro 3:3-4", "Salmos 139:14"], devotional: "La belleza más duradera es la paz interior de una hija amada plenamente por su Padre celestial.", prayer: "Gracias Padre porque soy creación maravillosa Tuya. Descanso hoy en Tu amor. Amén."),
            ]
        ),
        PresetPlan(
            title: "Jóvenes en Cristo",
            description: "21 días descubriendo tu verdadera identidad y propósito en Cristo",
            durationDays: 21,
            category: "youth",
            lang: "es",
            icon: "bolt.fill",
            photo: "sunrise",
            accentHex: "#D97F3E",
            coverLabel: "JÓVENES\nEN CRISTO",
            days: [
                PresetPlanDay(day: 1, title: "Creado a Su Imagen", verses: ["Génesis 1:26-27", "Salmos 139:13-14"], devotional: "No eres un accidente. Fuiste creado deliberadamente por el Dios que formó las galaxias — y te hizo a Su imagen. Nunca ha habido ni habrá otro como tú.", prayer: "Padre, recibo hoy la verdad de que fui creado maravillosamente por Ti. Ayúdame a vivir desde esa identidad. Amén."),
                PresetPlanDay(day: 2, title: "Sé Ejemplo", verses: ["1 Timoteo 4:12"], devotional: "Dios no espera a que tengas más edad para usarte con poder. Tu palabra, amor y pureza hoy inspiran a toda tu generación.", prayer: "Padre, que mi manera de hablar, amar y vivir refleje a Jesús donde estudio y trabajo. Amén."),
                PresetPlanDay(day: 3, title: "Planes de Esperanza", verses: ["Jeremías 29:11", "Proverbios 3:5-6"], devotional: "En medio de presiones y comparaciones, la voz del Padre te recuerda que tu futuro está seguro en Sus manos.", prayer: "Guía mis decisiones hoy y dirige mis pasos conforme a Tu propósito bueno. Amén."),
            ]
        ),
        PresetPlan(
            title: "Matrimonio Sagrado",
            description: "30 días fortaleciendo tu matrimonio con la Palabra de Dios",
            durationDays: 30,
            category: "marriage",
            lang: "es",
            icon: "sparkles",
            photo: "goldenhour",
            accentHex: "#B86E58",
            coverLabel: "MATRIMONIO\nSAGRADO",
            days: [
                PresetPlanDay(day: 1, title: "El Diseño Original", verses: ["Génesis 2:18-25"], devotional: "Antes de que existiera el pecado, Dios instituyó el matrimonio y lo llamó 'muy bueno'. El diseño original es unidad profunda — dos vidas distintas reflejando juntas el amor de Dios.", prayer: "Padre, restaura y fortalece en nuestro matrimonio el diseño de unidad que Tú creaste desde el principio. Amén."),
                PresetPlanDay(day: 2, title: "Amor Paciente y Bondadoso", verses: ["1 Corintios 13:4-7"], devotional: "El amor de pacto se construye cada día en lo cotidiano: eligiendo la paciencia sobre la prisa y la ternura sobre el orgullo.", prayer: "Enséñanos a amarnos hoy con Tu gracia paciente y constante. Amén."),
                PresetPlanDay(day: 3, title: "Servirse con Amor", verses: ["Efesios 5:21-25"], devotional: "Un matrimonio centrado en Cristo florece cuando ambos buscan honrar y servir al otro con humildad.", prayer: "Muéstrame hoy una forma práctica de bendecir y honrar a mi cónyuge. Amén."),
            ]
        ),
        PresetPlan(
            title: "Héroes Bíblicos para Niños",
            description: "14 devocionales en familia llenos de fe, valentía y el gran amor de Dios",
            durationDays: 14,
            category: "kids",
            lang: "es",
            icon: "star.fill",
            photo: "wheat",
            accentHex: "#D49B35",
            coverLabel: "HÉROES\nBÍBLICOS",
            days: [
                PresetPlanDay(day: 1, title: "David y el Gigante", verses: ["1 Samuel 17:45-47"], devotional: "David era pequeño, pero confiaba en un Dios muy grande. Cuando algo te dé miedo, recuerda que Dios camina a tu lado.", prayer: "Gracias Dios porque eres más grande que cualquier miedo. Ayúdame a ser valiente hoy. Amén."),
                PresetPlanDay(day: 2, title: "Daniel en el Foso de los Leones", verses: ["Daniel 6:16-22"], devotional: "Daniel siguió orando a Dios con fidelidad, y Dios envió a Su ángel para cuidarlo toda la noche.", prayer: "Padre, gracias porque siempre escuchas mis oraciones y me cuidas en todo momento. Amén."),
                PresetPlanDay(day: 3, title: "Jesús Calma la Tormenta", verses: ["Marcos 4:35-41"], devotional: "Hasta el viento y el mar obedecen a Jesús. Cuando nuestro corazón siente tormenta, Jesús nos regala Su paz.", prayer: "Jesús, gracias por traer paz a mi corazón y a toda mi familia. Amén."),
            ]
        ),
        PresetPlan(
            title: "Paz en Tiempos de Ansiedad",
            description: "14 días cambiando la preocupación por la paz firme de Cristo",
            durationDays: 14,
            category: "general",
            lang: "es",
            icon: "wind",
            photo: "stillwaters",
            accentHex: "#4D8285",
            coverLabel: "PAZ EN LA\nTORMENTA",
            days: [
                PresetPlanDay(day: 1, title: "La Paz que Sobrepasa Todo", verses: ["Filipenses 4:6-7"], devotional: "Dios nos invita a entregar cada preocupación en oración honesta, prometiendo una paz que guarda el corazón y los pensamientos.", prayer: "Padre, deposito en Tus manos cada carga que hoy me inquieta. Guarda mi corazón en Tu paz. Amén."),
                PresetPlanDay(day: 2, title: "Descansa en Él", verses: ["1 Pedro 5:7", "Mateo 11:28-30"], devotional: "Nunca fuiste diseñado para cargar solo el peso del mañana. Descansar en Dios es el acto más profundo de confianza.", prayer: "Jesús, entrego mi cansancio y recibo hoy Tu descanso verdadero. Amén."),
            ]
        ),
    ]

    static let namesES: [String: String] = [
        "Genesis": "Génesis", "Exodus": "Éxodo", "Leviticus": "Levítico", "Numbers": "Números", "Deuteronomy": "Deuteronomio",
        "Joshua": "Josué", "Judges": "Jueces", "Ruth": "Rut", "1 Kings": "1 Reyes", "2 Kings": "2 Reyes",
        "1 Chronicles": "1 Crónicas", "2 Chronicles": "2 Crónicas", "Ezra": "Esdras", "Nehemiah": "Nehemías", "Esther": "Ester",
        "Psalms": "Salmos", "Proverbs": "Proverbios", "Ecclesiastes": "Eclesiastés", "Song of Solomon": "Cantares",
        "Isaiah": "Isaías", "Jeremiah": "Jeremías", "Lamentations": "Lamentaciones", "Ezekiel": "Ezequiel",
        "Hosea": "Oseas", "Obadiah": "Abdías", "Jonah": "Jonás", "Micah": "Miqueas", "Nahum": "Nahúm",
        "Habakkuk": "Habacuc", "Zephaniah": "Sofonías", "Haggai": "Hageo", "Zechariah": "Zacarías", "Malachi": "Malaquías",
        "Matthew": "Mateo", "Mark": "Marcos", "Luke": "Lucas", "John": "Juan", "Acts": "Hechos", "Romans": "Romanos",
        "1 Corinthians": "1 Corintios", "2 Corinthians": "2 Corintios", "Galatians": "Gálatas", "Ephesians": "Efesios",
        "Philippians": "Filipenses", "Colossians": "Colosenses", "1 Thessalonians": "1 Tesalonicenses", "2 Thessalonians": "2 Tesalonicenses",
        "1 Timothy": "1 Timoteo", "2 Timothy": "2 Timoteo", "Titus": "Tito", "Philemon": "Filemón", "Hebrews": "Hebreos",
        "James": "Santiago", "1 Peter": "1 Pedro", "2 Peter": "2 Pedro", "1 John": "1 Juan", "2 John": "2 Juan",
        "3 John": "3 Juan", "Jude": "Judas", "Revelation": "Apocalipsis"
    ]

    static let namesPT: [String: String] = [
        "Genesis": "Gênesis", "Exodus": "Êxodo", "Leviticus": "Levítico", "Numbers": "Números", "Deuteronomy": "Deuteronômio",
        "Joshua": "Josué", "Judges": "Juízes", "Ruth": "Rute", "1 Kings": "1 Reis", "2 Kings": "2 Reis",
        "1 Chronicles": "1 Crônicas", "2 Chronicles": "2 Crônicas", "Ezra": "Esdras", "Nehemiah": "Neemias", "Esther": "Ester",
        "Psalms": "Salmos", "Proverbs": "Provérbios", "Isaiah": "Isaías", "Jeremiah": "Jeremias",
        "Matthew": "Mateus", "Mark": "Marcos", "Luke": "Lucas", "John": "João", "Acts": "Atos", "Romans": "Romanos",
        "Revelation": "Apocalipse"
    ]

    static let namesFR: [String: String] = [
        "Genesis": "Genèse", "Exodus": "Exode", "Leviticus": "Lévitique", "Numbers": "Nombres", "Deuteronomy": "Deutéronome",
        "Joshua": "Josué", "Judges": "Juges", "Ruth": "Ruth", "1 Kings": "1 Rois", "2 Kings": "2 Rois",
        "Psalms": "Psaumes", "Proverbs": "Proverbes", "Isaiah": "Ésaïe", "Philippians": "Philippiens",
        "Matthew": "Matthieu", "Mark": "Marc", "Luke": "Luc", "John": "Jean", "Acts": "Actes", "Romans": "Romains",
        "Revelation": "Apocalypse"
    ]

    static let namesDE: [String: String] = [
        "Genesis": "1. Mose", "Exodus": "2. Mose", "Leviticus": "3. Mose", "Numbers": "4. Mose", "Deuteronomy": "5. Mose",
        "Joshua": "Josua", "Judges": "Richter", "Ruth": "Rut", "1 Kings": "1. Könige", "2 Kings": "2. Könige",
        "1 Chronicles": "1. Chronik", "2 Chronicles": "2. Chronik", "Ezra": "Esra", "Nehemiah": "Nehemia", "Esther": "Ester",
        "Job": "Hiob", "Psalms": "Psalmen", "Proverbs": "Sprüche", "Ecclesiastes": "Prediger", "Song of Solomon": "Hohelied",
        "Isaiah": "Jesaja", "Jeremiah": "Jeremia", "Lamentations": "Klagelieder", "Ezekiel": "Hesekiel",
        "Matthew": "Matthäus", "Mark": "Markus", "Luke": "Lukas", "John": "Johannes", "Acts": "Apostelgeschichte",
        "Romans": "Römer", "1 Corinthians": "1. Korinther", "2 Corinthians": "2. Korinther", "Galatians": "Galater",
        "Ephesians": "Epheser", "Philippians": "Philipper", "Colossians": "Kolosser",
        "1 Thessalonians": "1. Thessalonicher", "2 Thessalonians": "2. Thessalonicher",
        "1 Timothy": "1. Timotheus", "2 Timothy": "2. Timotheus", "Hebrews": "Hebräer", "James": "Jakobus",
        "1 Peter": "1. Petrus", "2 Peter": "2. Petrus", "1 John": "1. Johannes", "2 John": "2. Johannes",
        "3 John": "3. Johannes", "Jude": "Judas", "Revelation": "Offenbarung"
    ]
}
