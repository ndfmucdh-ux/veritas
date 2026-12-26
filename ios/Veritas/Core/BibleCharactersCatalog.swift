import Foundation
import CoreLocation
import SwiftUI

// MARK: - Bible Character Study Models

enum CharacterCategory: String, CaseIterable, Identifiable, Codable {
    case all
    case kingsLeaders
    case patriarchs
    case prophets
    case gospels
    case apostlesAuthors
    case cautionary
    case bookAuthors

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .all: return "sparkles"
        case .kingsLeaders: return "crown.fill"
        case .patriarchs: return "star.fill"
        case .prophets: return "flame.fill"
        case .gospels: return "cross.fill"
        case .apostlesAuthors: return "scroll.fill"
        case .cautionary: return "exclamationmark.triangle.fill"
        case .bookAuthors: return "books.vertical.fill"
        }
    }

    func title(_ lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.all, .es): return "Todos"
        case (.all, .pt): return "Todos"
        case (.all, .fr): return "Tous"
        case (.all, .de): return "Alle"
        case (.all, _): return "All"

        case (.kingsLeaders, .es): return "Reyes y Líderes"
        case (.kingsLeaders, .pt): return "Reis e Líderes"
        case (.kingsLeaders, .fr): return "Rois & Chefs"
        case (.kingsLeaders, .de): return "Könige & Leiter"
        case (.kingsLeaders, _): return "Kings & Leaders"

        case (.patriarchs, .es): return "Patriarcas y Pioneros"
        case (.patriarchs, .pt): return "Patriarcas"
        case (.patriarchs, .fr): return "Patriarches"
        case (.patriarchs, .de): return "Patriarchen"
        case (.patriarchs, _): return "Patriarchs"

        case (.prophets, .es): return "Profetas"
        case (.prophets, .pt): return "Profetas"
        case (.prophets, .fr): return "Prophètes"
        case (.prophets, .de): return "Propheten"
        case (.prophets, _): return "Prophets"

        case (.gospels, .es): return "Los Evangelios"
        case (.gospels, .pt): return "Os Evangelhos"
        case (.gospels, .fr): return "Les Évangiles"
        case (.gospels, .de): return "Evangelien"
        case (.gospels, _): return "The Gospels"

        case (.apostlesAuthors, .es): return "Apóstoles y Autores"
        case (.apostlesAuthors, .pt): return "Apóstolos e Autores"
        case (.apostlesAuthors, .fr): return "Apôtres & Auteurs"
        case (.apostlesAuthors, .de): return "Apostel & Autoren"
        case (.apostlesAuthors, _): return "Apostles & Authors"

        case (.cautionary, .es): return "Advertencias"
        case (.cautionary, .pt): return "Advertências"
        case (.cautionary, .fr): return "Avertissements"
        case (.cautionary, .de): return "Warnbilder"
        case (.cautionary, _): return "Cautionary"

        case (.bookAuthors, .es): return "66 Autores"
        case (.bookAuthors, .pt): return "66 Autores"
        case (.bookAuthors, .fr): return "66 Auteurs"
        case (.bookAuthors, .de): return "66 Autoren"
        case (.bookAuthors, _): return "66 Book Authors"
        }
    }
}

struct CharacterWordStudy: Identifiable, Hashable {
    let id: String
    let original: String
    let transliteration: String
    let strongs: String
    let languageTag: String // "Hebrew" | "Greek" | "Aramaic"
    let meaningEN: String
    let meaningES: String
    let insightEN: String
    let insightES: String

    func meaning(_ lang: AppLanguage) -> String { lang == .es ? meaningES : meaningEN }
    func insight(_ lang: AppLanguage) -> String { lang == .es ? insightES : insightEN }
}

struct CharacterStudyDay: Identifiable, Hashable {
    let day: Int
    let titleEN: String
    let titleES: String
    let scriptureRef: String
    let focusEN: String
    let focusES: String
    let reflectionEN: String
    let reflectionES: String

    var id: Int { day }
    func title(_ lang: AppLanguage) -> String { lang == .es ? titleES : titleEN }
    func focus(_ lang: AppLanguage) -> String { lang == .es ? focusES : focusEN }
    func reflection(_ lang: AppLanguage) -> String { lang == .es ? reflectionES : reflectionEN }
}

struct CharacterMilestone: Identifiable, Hashable {
    let id: String
    let titleEN: String
    let titleES: String
    let detailEN: String
    let detailES: String
    let scriptureRef: String

    func title(_ lang: AppLanguage) -> String { lang == .es ? titleES : titleEN }
    func detail(_ lang: AppLanguage) -> String { lang == .es ? detailES : detailEN }
}

struct CharacterCrossRef: Identifiable, Hashable {
    let id: String
    let sourceRef: String
    let targetRef: String
    let themeEN: String
    let themeES: String

    func theme(_ lang: AppLanguage) -> String { lang == .es ? themeES : themeEN }
}

struct CharacterMapStop: Identifiable, Hashable {
    let id: String
    let order: Int
    let nameEN: String
    let nameES: String
    let region: String
    let latitude: Double
    let longitude: Double
    let scriptureRef: String
    let eventEN: String
    let eventES: String

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    func name(_ lang: AppLanguage) -> String { lang == .es ? nameES : nameEN }
    func event(_ lang: AppLanguage) -> String { lang == .es ? eventES : eventEN }
}

struct BibleCharacterProfile: Identifiable, Hashable {
    let id: String
    let nameEN: String
    let nameES: String
    let titleEN: String
    let titleES: String
    let category: CharacterCategory
    let testament: String // "OT" | "NT"
    let eraEN: String
    let eraES: String
    let photo: String
    let icon: String
    let originalName: String
    let transliteration: String
    let strongs: String
    let nameMeaningEN: String
    let nameMeaningES: String
    let authoredBooksEN: String?
    let authoredBooksES: String?
    let keyVerseRef: String
    let keyVerseTextEN: String
    let keyVerseTextES: String
    let walkWithFatherEN: String
    let walkWithFatherES: String
    let studyDays: [CharacterStudyDay]
    let achievements: [CharacterMilestone]
    let struggles: [CharacterMilestone]
    let wordStudies: [CharacterWordStudy]
    let crossReferences: [CharacterCrossRef]
    let mapStops: [CharacterMapStop]

    func name(_ lang: AppLanguage) -> String { lang == .es ? nameES : nameEN }
    func title(_ lang: AppLanguage) -> String { lang == .es ? titleES : titleEN }
    func era(_ lang: AppLanguage) -> String { lang == .es ? eraES : eraEN }
    func nameMeaning(_ lang: AppLanguage) -> String { lang == .es ? nameMeaningES : nameMeaningEN }
    func authoredBooks(_ lang: AppLanguage) -> String? { lang == .es ? authoredBooksES : authoredBooksEN }
    func keyVerseText(_ lang: AppLanguage) -> String { lang == .es ? keyVerseTextES : keyVerseTextEN }
    func walkWithFather(_ lang: AppLanguage) -> String { lang == .es ? walkWithFatherES : walkWithFatherEN }
}

struct BibleBookAuthorship: Identifiable, Hashable {
    let id: String
    let bookNameEN: String
    let bookNameES: String
    let testament: String // "OT" | "NT"
    let authorEN: String
    let authorES: String
    let characterId: String? // Links straight to Character Detail when available
    let originalLanguage: String // "Hebrew" | "Hebrew & Aramaic" | "Koine Greek"
    let era: String
    let themeEN: String
    let themeES: String

    func bookName(_ lang: AppLanguage) -> String { lang == .es ? bookNameES : bookNameEN }
    func author(_ lang: AppLanguage) -> String { lang == .es ? authorES : authorEN }
    func theme(_ lang: AppLanguage) -> String { lang == .es ? themeES : themeEN }
}

// MARK: - Persistent Character Study Progress Store (Zero Gamification)

@MainActor
final class CharacterStudyStore: ObservableObject {
    static let shared = CharacterStudyStore()

    @Published var completedDaysByCharacter: [String: Set<Int>] = [:]
    @Published var savedCharacterIds: Set<String> = []
    @Published var lastStudiedCharacterId: String = "david"

    private let progressKey = "veritas_character_study_progress_v1"
    private let savedKey = "veritas_character_study_saved_v1"
    private let lastKey = "veritas_character_study_last_v1"

    private init() {
        if let raw = UserDefaults.standard.dictionary(forKey: progressKey) as? [String: [Int]] {
            completedDaysByCharacter = raw.mapValues { Set($0) }
        }
        if let saved = UserDefaults.standard.stringArray(forKey: savedKey) {
            savedCharacterIds = Set(saved)
        }
        if let last = UserDefaults.standard.string(forKey: lastKey), !last.isEmpty {
            lastStudiedCharacterId = last
        }
    }

    func toggleDay(_ day: Int, for characterId: String) {
        var set = completedDaysByCharacter[characterId] ?? []
        if set.contains(day) {
            set.remove(day)
        } else {
            set.insert(day)
        }
        completedDaysByCharacter[characterId] = set
        lastStudiedCharacterId = characterId
        persist()
    }

    func isDayCompleted(_ day: Int, for characterId: String) -> Bool {
        completedDaysByCharacter[characterId]?.contains(day) ?? false
    }

    func completedCount(for characterId: String) -> Int {
        completedDaysByCharacter[characterId]?.count ?? 0
    }

    func toggleSaved(_ characterId: String) {
        if savedCharacterIds.contains(characterId) {
            savedCharacterIds.remove(characterId)
        } else {
            savedCharacterIds.insert(characterId)
        }
        persist()
    }

    func isSaved(_ characterId: String) -> Bool {
        savedCharacterIds.contains(characterId)
    }

    func markVisited(_ characterId: String) {
        lastStudiedCharacterId = characterId
        UserDefaults.standard.set(characterId, forKey: lastKey)
    }

    private func persist() {
        let serialized = completedDaysByCharacter.mapValues { Array($0).sorted() }
        UserDefaults.standard.set(serialized, forKey: progressKey)
        UserDefaults.standard.set(Array(savedCharacterIds).sorted(), forKey: savedKey)
        UserDefaults.standard.set(lastStudiedCharacterId, forKey: lastKey)
    }
}

// MARK: - Complete Bible Characters Catalog & 66-Book Authorship Index

enum BibleCharactersCatalog {
    static func character(byId id: String) -> BibleCharacterProfile? {
        all.first { $0.id == id }
    }

    static let all: [BibleCharacterProfile] = [
        // 1. KING DAVID (Flagship 7-Day Study)
        BibleCharacterProfile(
            id: "david",
            nameEN: "King David",
            nameES: "Rey David",
            titleEN: "Shepherd, Psalmist & Man After God's Heart",
            titleES: "Pastor, Salmista y Hombre Conforme al Corazón de Dios",
            category: .kingsLeaders,
            testament: "OT",
            eraEN: "c. 1040–970 BC · United Monarchy",
            eraES: "c. 1040–970 a.C. · Monarquía Unida",
            photo: "stillwaters",
            icon: "crown.fill",
            originalName: "דָּוִד",
            transliteration: "Dawid",
            strongs: "H1732",
            nameMeaningEN: "Beloved",
            nameMeaningES: "Amado",
            authoredBooksEN: "Psalms (73+ attributed Psalms)",
            authoredBooksES: "Salmos (más de 73 salmos atribuidos)",
            keyVerseRef: "1 Samuel 13:14",
            keyVerseTextEN: "The LORD hath sought him a man after his own heart, and the LORD hath commanded him to be captain over his people.",
            keyVerseTextES: "Jehová se ha buscado un varón conforme a su corazón, al cual Jehová ha designado para que sea príncipe sobre su pueblo.",
            walkWithFatherEN: "David was never sinless, yet his heartbeat always turned straight back to the Father. From lonely nights tending sheep in Bethlehem's hills to caves of exile and Jerusalem's throne, David treated God not as a distant monarch to manage, but as his Shepherd, Fortress, Song, and Father. When he soared in victory he danced with abandon before the Ark; when he fell grievously he refused empty excuses and wept Psalm 51 until his heart was washed clean.",
            walkWithFatherES: "David nunca fue perfecto, pero su corazón siempre volvía rendido al Padre. Desde las noches solitarias cuidando ovejas en Belén hasta las cuevas del desierto y el trono de Jerusalén, David trató a Dios no como un monarca lejano, sino como su Pastor, Fortaleza, Cántico y Padre. En la victoria danzó delante del Arca; en su caída más grave no puso excusas y clamó el Salmo 51 hasta ser restaurado.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Hidden in Bethlehem's Fields", titleES: "Escondido en los Campos de Belén", scriptureRef: "1 Samuel 16:7", focusEN: "God anoints the forgotten youngest son because He looks on the heart, not outward stature.", focusES: "Dios unge al hijo menor olvidado porque Él mira el corazón y no la apariencia exterior.", reflectionEN: "Where is God shaping your character in private before trusting you with public stewardship?", reflectionES: "¿Dónde está Dios formando tu carácter en lo secreto antes de confiarte una responsabilidad pública?"),
                CharacterStudyDay(day: 2, titleEN: "Courage in the Valley of Elah", titleES: "Valentía en el Valle de Ela", scriptureRef: "1 Samuel 17:45", focusEN: "David faced Goliath not with Saul's heavy armor, but with remembered faithfulness and the Name of the LORD.", focusES: "David enfrentó a Goliat no con la armadura pesada de Saúl, sino con fidelidad probada y el Nombre de Jehová.", reflectionEN: "What giant loses its power when you measure it against God's covenant rather than your own strength?", reflectionES: "¿Qué gigante pierde su poder cuando lo comparas con el pacto de Dios en vez de tus propias fuerzas?"),
                CharacterStudyDay(day: 3, titleEN: "Covenant Friendship & Caves of Exile", titleES: "Amistad de Pacto y Cuevas del Desierto", scriptureRef: "1 Samuel 24:6", focusEN: "Hunted unfairly by Saul, David refused to seize the throne by vengeance in En Gedi's cave.", focusES: "Perseguido injustamente por Saúl, David se negó a tomar el trono por venganza en la cueva de En-gadi.", reflectionEN: "How does honoring God's timing protect your soul from becoming like the people who wound you?", reflectionES: "¿Cómo protege tu alma el honrar el tiempo de Dios en lugar de responder con venganza?"),
                CharacterStudyDay(day: 4, titleEN: "Undignified Worship Before the Ark", titleES: "Adoración Rendida Delante del Arca", scriptureRef: "2 Samuel 6:14", focusEN: "As king in Jerusalem, David's first priority was restoring God's presence to the center of the nation.", focusES: "Como rey en Jerusalén, la primera prioridad de David fue restaurar la presencia de Dios al centro de la nación.", reflectionEN: "What does wholehearted worship look like when you stop worrying about who is watching?", reflectionES: "¿Cómo se ve la adoración de todo corazón cuando dejas de preocuparte por quién te observa?"),
                CharacterStudyDay(day: 5, titleEN: "The Fall & Broken Repentance", titleES: "La Caída y el Arrepentimiento Genuino", scriptureRef: "Psalms 51:10", focusEN: "Confronted by Nathan over Bathsheba and Uriah, David chose total honesty and cried out for a clean heart.", focusES: "Confrontado por Natán por Betsabé y Urías, David eligió la verdad total y clamó por un corazón limpio.", reflectionEN: "What makes godly repentance different from shame or self-defense?", reflectionES: "¿Qué distingue al arrepentimiento genuino de la culpa paralizante o las excusas?"),
                CharacterStudyDay(day: 6, titleEN: "The Everlasting Davidic Covenant", titleES: "El Pacto Eterno con David", scriptureRef: "2 Samuel 7:16", focusEN: "David wanted to build God a house; God promised to build David an eternal throne fulfilled in Jesus.", focusES: "David quiso edificarle una casa a Dios; Dios prometió edificarle a David un trono eterno cumplido en Jesús.", reflectionEN: "How does Jesus as the Son of David fulfill every longing written into the Psalms?", reflectionES: "¿Cómo cumple Jesús como Hijo de David cada anhelo escrito en los Salmos?"),
                CharacterStudyDay(day: 7, titleEN: "The Shepherd's Legacy", titleES: "El Legado del Pastor Rey", scriptureRef: "Psalms 23:1", focusEN: "At the end of battles and tears, David's deepest identity remained simple: the LORD is my Shepherd.", focusES: "Al final de batallas y lágrimas, la identidad más profunda de David siguió siendo sencilla: Jehová es mi Pastor.", reflectionEN: "Which Psalm best voices your walk with the Heavenly Father in this season?", reflectionES: "¿Qué Salmo expresa mejor tu caminar con el Padre Celestial en esta temporada?")
            ],
            achievements: [
                CharacterMilestone(id: "d_a1", titleEN: "Defeated Goliath in Faith", titleES: "Venció a Goliat por Fe", detailEN: "Stood alone for Israel's honor in the Valley of Elah armed with sling, stones, and covenant trust.", detailES: "Defendió el honor de Israel en el Valle de Ela con una honda, cinco piedras y confianza total en Dios.", scriptureRef: "1 Samuel 17:49"),
                CharacterMilestone(id: "d_a2", titleEN: "United the Twelve Tribes & Established Jerusalem", titleES: "Unificó las Doce Tribus y Estableció Jerusalén", detailEN: "Turned Mount Zion into Israel's spiritual and royal capital and brought the Ark of the Covenant home.", detailES: "Estableció Sion como capital espiritual y real de Israel y trajo el Arca del Pacto con gozo.", scriptureRef: "2 Samuel 5:7"),
                CharacterMilestone(id: "d_a3", titleEN: "Authored the Prayerbook of Scripture", titleES: "Compuso el Libro de Oración de la Escritura", detailEN: "Wrote over 73 Psalms giving believers honest language for praise, lament, repentance, and Messianic hope.", detailES: "Escribió más de 73 salmos dando a los creyentes lenguaje honesto para alabanza, lamento y esperanza mesiánica.", scriptureRef: "Psalms 22:1"),
                CharacterMilestone(id: "d_a4", titleEN: "Received the Messianic Throne Covenant", titleES: "Recibió el Pacto del Trono Mesiánico", detailEN: "God swore that David's royal lineage would culminate in an eternal King—Jesus Christ.", detailES: "Dios juró que el linaje de David culminaría en un Rey eterno: Jesucristo.", scriptureRef: "2 Samuel 7:12")
            ],
            struggles: [
                CharacterMilestone(id: "d_s1", titleEN: "Adultery with Bathsheba & Murder of Uriah", titleES: "Adulterio con Betsabé y Muerte de Urías", detailEN: "Staying behind from duty led to unchecked desire, deception, and devastating family consequences.", detailES: "Quedarse atrás en tiempo de guerra abrió la puerta al deseo desordenado, engaño y dolor familiar.", scriptureRef: "2 Samuel 11:2"),
                CharacterMilestone(id: "d_s2", titleEN: "Years of Betrayal & Absalom's Rebellion", titleES: "Años de Traición y Rebelión de Absalón", detailEN: "Endured passive parenting wounds and heartbreak when his own son seized Jerusalem.", detailES: "Sufrió heridas familiares profundas y la amarga rebelión de su propio hijo Absalón.", scriptureRef: "2 Samuel 15:14"),
                CharacterMilestone(id: "d_s3", titleEN: "Pride in Numbering Israel's Army", titleES: "Orgullo al Censar el Ejército de Israel", detailEN: "Measured security by military strength instead of God's covenant protection, later repenting at Araunah's threshing floor.", detailES: "Midió su seguridad por fuerza militar en lugar de la protección de Dios, arrepintiéndose en la era de Arauna.", scriptureRef: "2 Samuel 24:10")
            ],
            wordStudies: [
                CharacterWordStudy(id: "d_w1", original: "חֶסֶד", transliteration: "Chesed", strongs: "H2617", languageTag: "Hebrew", meaningEN: "Steadfast covenant love, loyal mercy", meaningES: "Misericordia fiel y amor de pacto", insightEN: "Appears over 120 times in Psalms—David anchored his prayers in God's unbreakable covenant loyalty.", insightES: "Aparece más de 120 veces en los Salmos; David ancló sus oraciones en la fidelidad inquebrantable de Dios."),
                CharacterWordStudy(id: "d_w2", original: "לֵבָב", transliteration: "Levav", strongs: "H3824", languageTag: "Hebrew", meaningEN: "Inner heart, mind, will, seat of devotion", meaningES: "Corazón interior, mente, voluntad y devoción", insightEN: "In 1 Samuel 13:14 & Psalm 51:10, 'heart' means David's whole inner orientation toward the Father.", insightES: "En 1 Samuel 13:14 y Salmo 51:10, 'corazón' significa la orientación total del ser hacia el Padre."),
                CharacterWordStudy(id: "d_w3", original: "מָשִׁיחַ", transliteration: "Mashiach", strongs: "H4899", languageTag: "Hebrew", meaningEN: "Anointed One (Messiah)", meaningES: "Ungido (Mesías)", insightEN: "David honored the anointing on Saul and foreshadowed the ultimate Mashiach, Jesus the Son of David.", insightES: "David honró la unción sobre Saúl y prefiguró al Mesías definitivo, Jesús, Hijo de David.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "d_cr1", sourceRef: "2 Samuel 7:16", targetRef: "Luke 1:32", themeEN: "Angel Gabriel announces Jesus inherits David's eternal throne", themeES: "El ángel Gabriel anuncia que Jesús hereda el trono eterno de David"),
                CharacterCrossRef(id: "d_cr2", sourceRef: "Psalms 22:1", targetRef: "Matthew 27:46", themeEN: "David's prophetic lament echoed by Christ on the Cross", themeES: "El lamento profético de David pronunciado por Cristo en la cruz"),
                CharacterCrossRef(id: "d_cr3", sourceRef: "1 Samuel 13:14", targetRef: "Acts 13:22", themeEN: "Paul cites God's testimony over David's heart in Antioch", themeES: "Pablo cita el testimonio de Dios sobre el corazón de David en Antioquía"),
                CharacterCrossRef(id: "d_cr4", sourceRef: "Psalms 110:1", targetRef: "Hebrews 1:13", themeEN: "David sees the Messiah seated at the Father's right hand", themeES: "David contempla al Mesías sentado a la diestra del Padre")
            ],
            mapStops: [
                CharacterMapStop(id: "d_m1", order: 1, nameEN: "Bethlehem", nameES: "Belén", region: "Judea", latitude: 31.7054, longitude: 35.2024, scriptureRef: "1 Samuel 16:13", eventEN: "Shepherd pastures where Samuel anointed young David with oil.", eventES: "Campos de pastoreo donde Samuel ungió al joven David con aceite."),
                CharacterMapStop(id: "d_m2", order: 2, nameEN: "Valley of Elah", nameES: "Valle de Ela", region: "Shephelah", latitude: 31.6908, longitude: 34.9531, scriptureRef: "1 Samuel 17:49", eventEN: "Where David confronted and defeated Goliath before both armies.", eventES: "Lugar donde David enfrentó y venció a Goliat delante de ambos ejércitos."),
                CharacterMapStop(id: "d_m3", order: 3, nameEN: "En Gedi Caves", nameES: "Cuevas de En-gadi", region: "Judean Wilderness", latitude: 31.4619, longitude: 35.3886, scriptureRef: "1 Samuel 24:4", eventEN: "Wilderness stronghold where David spared King Saul's life in mercy.", eventES: "Refugio del desierto donde David perdonó la vida del rey Saúl por misericordia."),
                CharacterMapStop(id: "d_m4", order: 4, nameEN: "Hebron", nameES: "Hebrón", region: "Judean Hills", latitude: 31.5326, longitude: 35.0998, scriptureRef: "2 Samuel 2:4", eventEN: "First royal capital where David reigned 7½ years over Judah.", eventES: "Primera capital real donde David reinó siete años y medio sobre Judá."),
                CharacterMapStop(id: "d_m5", order: 5, nameEN: "City of David (Jerusalem)", nameES: "Ciudad de David (Jerusalén)", region: "Mount Zion", latitude: 31.7734, longitude: 35.2356, scriptureRef: "2 Samuel 6:15", eventEN: "Capital of united Israel where David brought the Ark and composed Psalms.", eventES: "Capital de Israel unido donde David llevó el Arca y compuso los Salmos.")
            ]
        ),

        // 2. MOSES
        BibleCharacterProfile(
            id: "moses",
            nameEN: "Moses",
            nameES: "Moisés",
            titleEN: "Deliverer, Lawgiver & Friend of God",
            titleES: "Libertador, Legislador y Amigo de Dios",
            category: .kingsLeaders,
            testament: "OT",
            eraEN: "c. 1526–1406 BC · The Exodus",
            eraES: "c. 1526–1406 a.C. · El Éxodo",
            photo: "desert",
            icon: "flame.fill",
            originalName: "מֹשֶׁה",
            transliteration: "Mosheh",
            strongs: "H4872",
            nameMeaningEN: "Drawn Out (of water)",
            nameMeaningES: "Sacado de las aguas",
            authoredBooksEN: "Genesis, Exodus, Leviticus, Numbers, Deuteronomy, Psalm 90",
            authoredBooksES: "Génesis, Éxodo, Levítico, Números, Deuteronomio, Salmo 90",
            keyVerseRef: "Exodus 33:11",
            keyVerseTextEN: "And the LORD spake unto Moses face to face, as a man speaketh unto his friend.",
            keyVerseTextES: "Y hablaba Jehová a Moisés cara a cara, como habla cualquiera a su compañero.",
            walkWithFatherEN: "Rescued from the Nile, humbled for forty years in Midian, and summoned at a burning bush, Moses learned that human power cannot deliver God's people—only God's Presence can. In the tent of meeting Moses refused to advance a single mile without the Father's glory going with them, earning the extraordinary testimony of speaking with God face to face.",
            walkWithFatherES: "Rescatado del Nilo, formado durante cuarenta años en Madián y llamado en la zarza ardiente, Moisés aprendió que la fuerza humana no liberta al pueblo de Dios, sino solo Su Presencia. En el tabernáculo de reunión se negó a dar un paso sin la gloria del Padre, caminando con Dios cara a cara.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "The Basket & the Palace", titleES: "La Canasta y el Palacio", scriptureRef: "Exodus 2:10", focusEN: "God preserves His deliverer right under Pharaoh's roof.", focusES: "Dios preserva a Su libertador bajo el mismo techo de Faraón.", reflectionEN: "How has God protected your life long before you recognized His calling?", reflectionES: "¿Cómo protegió Dios tu vida mucho antes de que entendieras Su llamado?"),
                CharacterStudyDay(day: 2, titleEN: "Holy Ground at the Burning Bush", titleES: "Tierra Santa en la Zarza Ardiente", scriptureRef: "Exodus 3:14", focusEN: "Against Moses's 'Who am I?', God answers with His eternal Name: I AM WHO I AM.", focusES: "Ante el '¿Quién soy yo?' de Moisés, Dios responde con Su Nombre eterno: YO SOY EL QUE SOY.", reflectionEN: "Where are your insecurities louder than God's 'I AM with you'?", reflectionES: "¿Dónde suenan tus inseguridades más fuerte que el 'YO ESTOY contigo' de Dios?"),
                CharacterStudyDay(day: 3, titleEN: "Stand Still & See Salvation", titleES: "Estad Firmes y Ved la Salvación", scriptureRef: "Exodus 14:13", focusEN: "Pinned between Pharaoh's chariots and the Red Sea, God opens a highway through the deep.", focusES: "Atrapados entre los carros de Faraón y el Mar Rojo, Dios abre camino en medio de las aguas.", reflectionEN: "What impossible barrier are you entrusting to the Lord today?", reflectionES: "¿Qué barrera imposible estás poniendo hoy en manos del Señor?"),
                CharacterStudyDay(day: 4, titleEN: "Show Me Your Glory", titleES: "Te Ruego que Me Muestres Tu Gloria", scriptureRef: "Exodus 33:18", focusEN: "Moses's boldest prayer wasn't for ease or status—it was to know God's character and presence.", focusES: "La oración más audaz de Moisés no fue por comodidad, sino por conocer el carácter y la gloria de Dios.", reflectionEN: "What shifts when God's presence matters more to you than His gifts?", reflectionES: "¿Qué cambia cuando la presencia de Dios importa más que Sus regalos?"),
                CharacterStudyDay(day: 5, titleEN: "Intercessor & Faithful Servant", titleES: "Intercesor y Siervo Fiel", scriptureRef: "Deuteronomy 34:10", focusEN: "Even barred from Canaan after Meribah, Moses blessed the next generation and met Christ on the Mount of Transfiguration.", focusES: "Aun sin cruzar el Jordán tras Meriba, Moisés bendijo a la nueva generación y se encontró con Cristo en la Transfiguración.", reflectionEN: "How can you faithfully pour into the generation coming after you?", reflectionES: "¿Cómo puedes sembrar fielmente en la generación que viene detrás de ti?")
            ],
            achievements: [
                CharacterMilestone(id: "m_a1", titleEN: "Led Israel Out of Egyptian Bondage", titleES: "Sacó a Israel de la Esclavitud de Egipto", detailEN: "Confronted Pharaoh and guided a redeemed nation through the Red Sea into covenant freedom.", detailES: "Confrontó a Faraón y guió a una nación redimida a través del Mar Rojo hacia la libertad del pacto.", scriptureRef: "Exodus 14:21"),
                CharacterMilestone(id: "m_a2", titleEN: "Authored the Pentateuch (Torah)", titleES: "Escribió el Pentateuco (la Torá)", detailEN: "Recorded Genesis through Deuteronomy—laying the entire theological foundation of Scripture.", detailES: "Registró de Génesis a Deuteronomio, estableciendo todo el fundamento teológico de la Escritura.", scriptureRef: "Deuteronomy 31:9"),
                CharacterMilestone(id: "m_a3", titleEN: "Interceded for a Rebellious Nation", titleES: "Intercedió por un Pueblo Rebelde", detailEN: "Stood in the breach after the golden calf, pleading God's own mercy and covenant promises.", detailES: "Se puso en la brecha tras el becerro de oro, apelando a la misericordia y pacto de Dios.", scriptureRef: "Exodus 32:11")
            ],
            struggles: [
                CharacterMilestone(id: "m_s1", titleEN: "Fear & Reluctance at Sinai", titleES: "Miedo y Excusas en Sinaí", detailEN: "Objected five times at the burning bush, doubting his speech and worthiness.", detailES: "Puso cinco objeciones frente a la zarza dudando de su elocuencia y capacidad.", scriptureRef: "Exodus 4:10"),
                CharacterMilestone(id: "m_s2", titleEN: "Anger at Meribah's Rock", titleES: "Ira al Golpear la Roca en Meriba", detailEN: "Exhausted by grumbling, struck the rock twice instead of speaking to it as God commanded.", detailES: "Agotado por las quejas, golpeó la roca dos veces en lugar de hablarle como Dios ordenó.", scriptureRef: "Numbers 20:11")
            ],
            wordStudies: [
                CharacterWordStudy(id: "m_w1", original: "אֶהְיֶה אֲשֶׁר אֶהְיֶה", transliteration: "Ehyeh Asher Ehyeh", strongs: "H1961", languageTag: "Hebrew", meaningEN: "I AM WHO I AM / Self-Existent Covenant God", meaningES: "YO SOY EL QUE SOY / Dios Eterno y Presente", insightEN: "Revealed to Moses at Horeb—Jesus echoes this exact divine identity in John 8:58.", insightES: "Revelado a Moisés en Horeb; Jesús declara esta misma identidad divina en Juan 8:58."),
                CharacterWordStudy(id: "m_w2", original: "כָּבוֹד", transliteration: "Kavod", strongs: "H3519", languageTag: "Hebrew", meaningEN: "Glory, radiant weightiness of God's presence", meaningES: "Gloria, peso radiante de la presencia de Dios", insightEN: "When Moses asked for God's kavod, God revealed His compassion, grace, and faithfulness.", insightES: "Cuando Moisés pidió ver Su kavod, Dios le reveló Su compasión, gracia y fidelidad.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "m_cr1", sourceRef: "Deuteronomy 18:15", targetRef: "Acts 3:22", themeEN: "Moses prophesies the greater Prophet to come—Jesus Christ", themeES: "Moisés profetiza al Profeta mayor que vendría: Jesucristo"),
                CharacterCrossRef(id: "m_cr2", sourceRef: "Exodus 3:14", targetRef: "John 8:58", themeEN: "Jesus declares 'Before Abraham was, I AM'", themeES: "Jesús declara 'Antes que Abraham fuese, YO SOY'"),
                CharacterCrossRef(id: "m_cr3", sourceRef: "Numbers 21:9", targetRef: "John 3:14", themeEN: "Bronze serpent lifted up foreshadows Christ's saving cross", themeES: "La serpiente levantada prefigura la cruz salvadora de Cristo")
            ],
            mapStops: [
                CharacterMapStop(id: "m_m1", order: 1, nameEN: "Goshen & Nile Delta", nameES: "Gosén y Delta del Nilo", region: "Egypt", latitude: 30.7865, longitude: 31.8312, scriptureRef: "Exodus 2:3", eventEN: "Where baby Moses was rescued from the Nile and later confronted Pharaoh.", eventES: "Donde el bebé Moisés fue rescatado del Nilo y luego confrontó a Faraón."),
                CharacterMapStop(id: "m_m2", order: 2, nameEN: "Mount Sinai (Horeb)", nameES: "Monte Sinaí (Horeb)", region: "Sinai Peninsula", latitude: 28.5392, longitude: 33.9750, scriptureRef: "Exodus 19:20", eventEN: "Mountain of the Burning Bush and the Ten Commandments covenant.", eventES: "Monte de la Zarza Ardiente y del pacto de los Diez Mandamientos."),
                CharacterMapStop(id: "m_m3", order: 3, nameEN: "Mount Nebo", nameES: "Monte Nebo", region: "Moab / Jordan", latitude: 31.7683, longitude: 35.7253, scriptureRef: "Deuteronomy 34:1", eventEN: "Summit where Moses beheld the entire Promised Land before entering God's rest.", eventES: "Cumbre desde donde Moisés contempló la Tierra Prometida antes de partir con Dios.")
            ]
        ),

        // 3. ABRAHAM
        BibleCharacterProfile(
            id: "abraham",
            nameEN: "Abraham",
            nameES: "Abraham",
            titleEN: "Father of Faith & Friend of God",
            titleES: "Padre de la Fe y Amigo de Dios",
            category: .patriarchs,
            testament: "OT",
            eraEN: "c. 2166–1991 BC · Patriarchal Era",
            eraES: "c. 2166–1991 a.C. · Era Patriarcal",
            photo: "starfield",
            icon: "star.fill",
            originalName: "אַבְרָהָם",
            transliteration: "Avraham",
            strongs: "H85",
            nameMeaningEN: "Father of a Multitude",
            nameMeaningES: "Padre de Multitudes",
            authoredBooksEN: nil,
            authoredBooksES: nil,
            keyVerseRef: "Genesis 15:6",
            keyVerseTextEN: "And he believed in the LORD; and he counted it to him for righteousness.",
            keyVerseTextES: "Y creyó a Jehová, y le fue contado por justicia.",
            walkWithFatherEN: "Called at seventy-five to leave everything familiar without a map, Abraham walked by promise rather than sight. Through decades of waiting, detours, and finally Mount Moriah, he discovered the Father as Jehovah Jireh—the God who provides the Lamb Himself.",
            walkWithFatherES: "Llamado a los setenta y cinco años a dejar todo lo conocido sin mapa, Abraham caminó por promesa y no por vista. Tras décadas de espera y la prueba en el monte Moriah, conoció al Padre como Jehová-jireh: el Dios que provee el Cordero.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Leaving Ur by Promise Alone", titleES: "Saliendo de Ur Solo por la Promesa", scriptureRef: "Genesis 12:1", focusEN: "Faith begins with stepping out when God shows the next step rather than the whole route.", focusES: "La fe comienza dando el paso cuando Dios muestra el comienzo y no todo el mapa.", reflectionEN: "What comfort zone is God inviting you to surrender so His blessing can flow through you?", reflectionES: "¿Qué zona de comodidad te invita Dios a soltar para que Su bendición fluya por tu vida?"),
                CharacterStudyDay(day: 2, titleEN: "Counting the Stars", titleES: "Contando las Estrellas", scriptureRef: "Genesis 15:5", focusEN: "God stepped outside with a weary Abraham and turned the night sky into a covenant pledge.", focusES: "Dios sacó afuera a un Abraham cansado y convirtió el cielo nocturno en señal de pacto.", reflectionEN: "What promise of God do you need to lift your eyes back toward tonight?", reflectionES: "¿Hacia qué promesa de Dios necesitas volver a levantar tu mirada hoy?"),
                CharacterStudyDay(day: 3, titleEN: "Is Anything Too Hard for the LORD?", titleES: "¿Hay para Dios Alguna Cosa Difícil?", scriptureRef: "Genesis 18:14", focusEN: "God turns Sarah and Abraham's weary laughter into the miracle of Isaac ('laughter').", focusES: "Dios transforma la risa cansada de Sara y Abraham en el milagro de Isaac ('risa').", reflectionEN: "Where have you quietly stopped believing God can bring life to something barren?", reflectionES: "¿En qué área dejaste de creer en silencio que Dios puede dar vida a lo estéril?"),
                CharacterStudyDay(day: 4, titleEN: "Jehovah Jireh on Mount Moriah", titleES: "Jehová-jireh en el Monte Moriah", scriptureRef: "Genesis 22:8", focusEN: "Surrendering his dearest gift revealed the Father's heart: God Himself provides the substitute Lamb.", focusES: "Entregar su tesoro más amado reveló el corazón del Padre: Dios mismo provee el Cordero sustituto.", reflectionEN: "How does Mount Moriah prepare our hearts to understand Calvary?", reflectionES: "¿Cómo prepara el monte Moriah nuestro corazón para comprender el Calvario?")
            ],
            achievements: [
                CharacterMilestone(id: "ab_a1", titleEN: "Received the Covenant to Bless All Nations", titleES: "Recibió el Pacto para Bendecir a Todas las Naciones", detailEN: "Through his seed all families of the earth are blessed in Christ.", detailES: "En su simiente son benditas todas las familias de la tierra en Cristo.", scriptureRef: "Genesis 12:3"),
                CharacterMilestone(id: "ab_a2", titleEN: "Model of Justification by Faith", titleES: "Modelo de Justificación por la Fe", detailEN: "Paul and James both point to Abraham as the blueprint of living, trusting faith.", detailES: "Tanto Pablo como Santiago señalan a Abraham como modelo de fe viva y obediente.", scriptureRef: "Romans 4:3")
            ],
            struggles: [
                CharacterMilestone(id: "ab_s1", titleEN: "Half-Truths in Egypt & Gerar", titleES: "Medias Verdades en Egipto y Gerar", detailEN: "Out of fear for his life, twice claimed Sarah was only his sister.", detailES: "Por temor a perder su vida, dos veces ocultó que Sara era su esposa.", scriptureRef: "Genesis 12:13"),
                CharacterMilestone(id: "ab_s2", titleEN: "Impatience with Hagar & Ishmael", titleES: "Impaciencia con Agar e Ismael", detailEN: "Tried to manufacture God's promise through human strategy instead of waiting on the Father.", detailES: "Intentó fabricar la promesa de Dios por medios humanos en vez de esperar en el Padre.", scriptureRef: "Genesis 16:2")
            ],
            wordStudies: [
                CharacterWordStudy(id: "ab_w1", original: "אָמַן", transliteration: "Aman", strongs: "H539", languageTag: "Hebrew", meaningEN: "To lean fully upon, trust firmly ('Amen')", meaningES: "Apoyarse con firmeza, creer ('Amén')", insightEN: "The root of 'Amen'—Abraham didn't merely agree intellectually; he rested his whole weight on God.", insightES: "Raíz de 'Amén'; Abraham no solo asintió con la mente, descansó todo su peso en Dios."),
                CharacterWordStudy(id: "ab_w2", original: "יְהוָה יִרְאֶה", transliteration: "YHWH Yireh", strongs: "H3070", languageTag: "Hebrew", meaningEN: "The LORD Sees Ahead and Provides", meaningES: "Jehová Verá / Proveerá", insightEN: "Provision flows from God's foreknowledge—He sees what we need before we climb the mountain.", insightES: "La provisión brota de la omnisciencia del Padre: Él ve nuestra necesidad antes de subir al monte.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "ab_cr1", sourceRef: "Genesis 15:6", targetRef: "Romans 4:3", themeEN: "Righteousness credited through faith alone", themeES: "Justicia acreditada únicamente por la fe"),
                CharacterCrossRef(id: "ab_cr2", sourceRef: "Genesis 22:8", targetRef: "Hebrews 11:17", themeEN: "Abraham trusted God could even raise the dead", themeES: "Abraham confió en que Dios podía incluso levantar a los muertos")
            ],
            mapStops: [
                CharacterMapStop(id: "ab_m1", order: 1, nameEN: "Ur of the Chaldeans", nameES: "Ur de los Caldeos", region: "Mesopotamia", latitude: 30.9625, longitude: 46.1031, scriptureRef: "Genesis 11:31", eventEN: "Ancient city Abraham left behind at God's call.", eventES: "Antigua ciudad que Abraham dejó atrás al llamado de Dios."),
                CharacterMapStop(id: "ab_m2", order: 2, nameEN: "Haran", nameES: "Harán", region: "Upper Mesopotamia", latitude: 36.8654, longitude: 39.0315, scriptureRef: "Genesis 12:4", eventEN: "Staging point where 75-year-old Abram stepped into Canaan.", eventES: "Etapa desde donde Abraham salió a los 75 años rumbo a Canaán."),
                CharacterMapStop(id: "ab_m3", order: 3, nameEN: "Hebron (Oaks of Mamre)", nameES: "Hebrón (Encinar de Mamre)", region: "Canaan", latitude: 31.5476, longitude: 35.1072, scriptureRef: "Genesis 18:1", eventEN: "Home where the LORD visited Abraham's tent and reaffirmed Isaac's birth.", eventES: "Hogar donde el Señor visitó la tienda de Abraham y confirmó el nacimiento de Isaac."),
                CharacterMapStop(id: "ab_m4", order: 4, nameEN: "Mount Moriah (Jerusalem)", nameES: "Monte Moriah (Jerusalén)", region: "Judea", latitude: 31.7780, longitude: 35.2354, scriptureRef: "Genesis 22:2", eventEN: "Altar of surrender where God provided the ram in Isaac's place.", eventES: "Altar de rendición donde Dios proveyó el carnero en lugar de Isaac.")
            ]
        ),

        // 4. JESUS CHRIST
        BibleCharacterProfile(
            id: "jesus",
            nameEN: "Jesus Christ",
            nameES: "Jesucristo",
            titleEN: "The Living Word, Lamb of God & Eternal King",
            titleES: "El Verbo Vivo, Cordero de Dios y Rey Eterno",
            category: .gospels,
            testament: "NT",
            eraEN: "c. 4 BC–AD 30 · Eternal Son",
            eraES: "c. 4 a.C.–30 d.C. · Hijo Eterno",
            photo: "crosslight",
            icon: "cross.fill",
            originalName: "Ἰησοῦς / יֵשׁוּעַ",
            transliteration: "Iēsous / Yeshua",
            strongs: "G2424",
            nameMeaningEN: "The LORD Saves",
            nameMeaningES: "Jehová Salva",
            authoredBooksEN: "Living Center of All 66 Books (Spoken Words in the Gospels & Revelation)",
            authoredBooksES: "Centro Vivo de los 66 Libros (Evangelios y Apocalipsis)",
            keyVerseRef: "John 1:14",
            keyVerseTextEN: "And the Word was made flesh, and dwelt among us, (and we beheld his glory, the glory as of the only begotten of the Father,) full of grace and truth.",
            keyVerseTextES: "Y aquel Verbo fue hecho carne, y habitó entre nosotros (y vimos su gloria, gloria como del unigénito del Padre), lleno de gracia y de verdad.",
            walkWithFatherEN: "Every line of Scripture converges in Jesus. In complete unbroken communion with Abba Father, He slipped away before dawn to pray, did only what He saw the Father doing, welcomed outcasts, healed the broken, bore the full weight of our sin on Calvary, and rose victorious so we could become beloved sons and daughters of the Father forever.",
            walkWithFatherES: "Cada página de la Escritura converge en Jesús. En comunión perfecta con Abba Padre, se apartaba de madrugada a orar, hacía solo lo que veía hacer al Padre, abrazó a los quebrantados, cargó todo nuestro pecado en la cruz y resucitó vencedor para hacernos hijos amados del Padre por la eternidad.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "The Eternal Word Made Flesh", titleES: "El Verbo Eterno Hecho Carne", scriptureRef: "John 1:14", focusEN: "God did not stay distant; He pitched His tent among us full of grace and truth.", focusES: "Dios no se quedó lejos; plantó Su tienda entre nosotros lleno de gracia y verdad.", reflectionEN: "How does knowing Jesus shares our humanity change the way you pray today?", reflectionES: "¿Cómo transforma tu oración el saber que Jesús conoce de cerca nuestra humanidad?"),
                CharacterStudyDay(day: 2, titleEN: "Beloved Son at the Jordan", titleES: "Hijo Amado en el Jordán", scriptureRef: "Matthew 3:17", focusEN: "Before Jesus preached a single sermon, the Father declared His identity and delight over Him.", focusES: "Antes de predicar un solo sermón, el Padre declaró Su identidad y deleite sobre Él.", reflectionEN: "Are you working for God's approval or living from the Father's love in Christ?", reflectionES: "¿Estás trabajando para ganar la aprobación de Dios o viviendo desde Su amor en Cristo?"),
                CharacterStudyDay(day: 3, titleEN: "Compassion on the Shores of Galilee", titleES: "Compasión en las Orillas de Galilea", scriptureRef: "Mark 1:41", focusEN: "Jesus touched the untouchable, calmed storms, and announced a Kingdom built on upside-down grace.", focusES: "Jesús tocó al rechazado, calmó tormentas y anunció un Reino fundado en gracia transformadora.", reflectionEN: "Who around you needs the gentle compassion of Jesus this week?", reflectionES: "¿Quién a tu alrededor necesita recibir la compasión tierna de Jesús esta semana?"),
                CharacterStudyDay(day: 4, titleEN: "Abba, Not My Will — Gethsemane", titleES: "Abba, No Mi Voluntad — Getsemaní", scriptureRef: "Mark 14:36", focusEN: "In agonizing sorrow, Jesus entrusted Himself entirely to the Father's redemptive plan.", focusES: "En profunda angustia, Jesús se entregó completamente al plan redentor del Padre.", reflectionEN: "Where is surrender harder than action in your walk right now?", reflectionES: "¿En qué área te cuesta más la rendición que la acción en este momento?"),
                CharacterStudyDay(day: 5, titleEN: "It Is Finished & the Empty Tomb", titleES: "Consumado Es y la Tumba Vacía", scriptureRef: "John 19:30", focusEN: "Paid in full—death defeated, the veil torn, and eternal life opened to every believer.", focusES: "Deuda pagada por completo: la muerte vencida, el velo rasgado y vida eterna abierta para todos.", reflectionEN: "What guilt or fear is silenced forever by Jesus's words 'It is finished'?", reflectionES: "¿Qué culpa o temor queda silenciado para siempre ante el 'Consumado es' de Jesús?")
            ],
            achievements: [
                CharacterMilestone(id: "j_a1", titleEN: "Sinless Life & Perfect Obedience", titleES: "Vida Sin Pecado y Obediencia Perfecta", detailEN: "Fulfilled every requirement of the Law and Prophets in spotless love.", detailES: "Cumplió cada exigencia de la Ley y los Profetas en amor perfecto.", scriptureRef: "Hebrews 4:15"),
                CharacterMilestone(id: "j_a2", titleEN: "Atonement on the Cross & Bodily Resurrection", titleES: "Expiación en la Cruz y Resurrección Victoriosa", detailEN: "Conquered sin, darkness, and death once and for all.", detailES: "Venció el pecado, las tinieblas y la muerte de una vez y para siempre.", scriptureRef: "1 Corinthians 15:4")
            ],
            struggles: [
                CharacterMilestone(id: "j_s1", titleEN: "Tempted in Every Way Yet Without Sin", titleES: "Tentado en Todo Pero Sin Pecado", detailEN: "Endured forty days of wilderness testing, rejection in Nazareth, betrayal by Judas, and Gethsemane's agony—yet never sinned.", detailES: "Enfrentó cuarenta días de tentación en el desierto, rechazo, traición y la agonía de Getsemaní, permaneciendo sin pecado.", scriptureRef: "Luke 4:2")
            ],
            wordStudies: [
                CharacterWordStudy(id: "j_w1", original: "Λόγος", transliteration: "Logos", strongs: "G3056", languageTag: "Greek", meaningEN: "The Living Word, Divine Expression & Wisdom", meaningES: "El Verbo Vivo, Expresión Divina y Sabiduría", insightEN: "John 1:1 reveals Jesus as the eternal Creator-Word who makes the unseen Father fully known.", insightES: "Juan 1:1 revela a Jesús como el Verbo eterno Creador que nos da a conocer plenamente al Padre."),
                CharacterWordStudy(id: "j_w2", original: "Τετέλεσται", transliteration: "Tetelestai", strongs: "G5055", languageTag: "Greek", meaningEN: "It is finished / Paid in full", meaningES: "Consumado es / Pagado por completo", insightEN: "Used in first-century receipts to stamp a debt permanently settled—our redemption is complete.", insightES: "Se usaba en recibos del siglo I para sellar una deuda saldada para siempre: nuestra redención es completa."),
                CharacterWordStudy(id: "j_w3", original: "Ἀββά", transliteration: "Abba", strongs: "G5", languageTag: "Aramaic", meaningEN: "Dearest Father (intimate sonship)", meaningES: "Padre amado (intimidad filial)", insightEN: "Jesus invited His disciples into the exact same loving intimacy with the Father He enjoyed.", insightES: "Jesús invitó a Sus discípulos a la misma intimidad filial con el Padre que Él disfrutaba.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "j_cr1", sourceRef: "Isaiah 53:5", targetRef: "1 Peter 2:24", themeEN: "By His wounds we are healed", themeES: "Por Sus heridas fuimos sanados"),
                CharacterCrossRef(id: "j_cr2", sourceRef: "Genesis 3:15", targetRef: "Romans 16:20", themeEN: "The Seed who crushes the serpent's head", themeES: "La Simiente que aplasta la cabeza de la serpiente"),
                CharacterCrossRef(id: "j_cr3", sourceRef: "Psalms 23:1", targetRef: "John 10:11", themeEN: "Jesus is the Good Shepherd who lays down His life", themeES: "Jesús es el Buen Pastor que da Su vida por las ovejas")
            ],
            mapStops: [
                CharacterMapStop(id: "j_m1", order: 1, nameEN: "Bethlehem", nameES: "Belén", region: "Judea", latitude: 31.7054, longitude: 35.2024, scriptureRef: "Luke 2:7", eventEN: "Birthplace of the Messiah in David's hometown.", eventES: "Lugar de nacimiento del Mesías en la ciudad de David."),
                CharacterMapStop(id: "j_m2", order: 2, nameEN: "Nazareth", nameES: "Nazaret", region: "Galilee", latitude: 32.7022, longitude: 35.2978, scriptureRef: "Luke 2:51", eventEN: "Humble village where Jesus grew in wisdom and grace.", eventES: "Aldea humilde donde Jesús creció en sabiduría y gracia."),
                CharacterMapStop(id: "j_m3", order: 3, nameEN: "Capernaum & Sea of Galilee", nameES: "Capernaum y Mar de Galilea", region: "Galilee", latitude: 32.8803, longitude: 35.5753, scriptureRef: "Matthew 4:13", eventEN: "Ministry headquarters for miracles, parables, and calling the Twelve.", eventES: "Centro de ministerio para milagros, parábolas y el llamado de los Doce."),
                CharacterMapStop(id: "j_m4", order: 4, nameEN: "Jerusalem (Gethsemane & Calvary)", nameES: "Jerusalén (Getsemaní y Calvario)", region: "Judea", latitude: 31.7785, longitude: 35.2296, scriptureRef: "John 19:17", eventEN: "Cross, Empty Tomb, and Ascension of the risen King.", eventES: "La Cruz, la Tumba Vacía y la Ascensión del Rey resucitado.")
            ]
        ),

        // 5. PAUL OF TARSUS
        BibleCharacterProfile(
            id: "paul",
            nameEN: "Paul of Tarsus",
            nameES: "Pablo de Tarso",
            titleEN: "Apostle to the Nations & Master Theologian",
            titleES: "Apóstol a las Naciones y Teólogo de la Gracia",
            category: .apostlesAuthors,
            testament: "NT",
            eraEN: "c. AD 5–67 · Early Church",
            eraES: "c. 5–67 d.C. · Iglesia Primitiva",
            photo: "olive",
            icon: "scroll.fill",
            originalName: "Παῦλος / שָׁאוּל",
            transliteration: "Paulos / Sha'ul",
            strongs: "G3972",
            nameMeaningEN: "Small / Humble",
            nameMeaningES: "Pequeño / Humilde",
            authoredBooksEN: "Romans, 1–2 Corinthians, Galatians, Ephesians, Philippians, Colossians, 1–2 Thessalonians, 1–2 Timothy, Titus, Philemon",
            authoredBooksES: "Romanos, 1–2 Corintios, Gálatas, Efesios, Filipenses, Colosenses, 1–2 Tesalonicenses, 1–2 Timoteo, Tito, Filemón",
            keyVerseRef: "Galatians 2:20",
            keyVerseTextEN: "I am crucified with Christ: nevertheless I live; yet not I, but Christ liveth in me.",
            keyVerseTextES: "Con Cristo estoy juntamente crucificado, y ya no vivo yo, mas vive Cristo en mí.",
            walkWithFatherEN: "Transformed in a flash of blinding glory on the Damascus road, the church's fiercest persecutor became its most tireless servant. Shipwrecked, stoned, and chained in Roman prisons, Paul wrote joy-filled letters because he counted everything loss compared to the surpassing worth of knowing Christ.",
            walkWithFatherES: "Transformado por un resplandor de gloria camino a Damasco, el perseguidor más feroz de la iglesia se convirtió en su siervo más incansable. Naufragado, apedreado y encadenado en Roma, escribió cartas llenas de gozo porque todo lo tuvo por pérdida frente a conocer a Cristo.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Blinded by Grace on the Damascus Road", titleES: "Cegado por la Gracia Camino a Damasco", scriptureRef: "Acts 9:4", focusEN: "No heart is too hardened for the risen Jesus to intercept and call by name.", focusES: "Ningún corazón es demasiado duro para que Jesús resucitado lo alcance y llame por nombre.", reflectionEN: "Where did God's grace interrupt your plans for something infinitely better?", reflectionES: "¿Dónde interrumpió la gracia de Dios tus planes para algo infinitamente mejor?"),
                CharacterStudyDay(day: 2, titleEN: "The Gospel of Free Grace", titleES: "El Evangelio de la Gracia Gratuita", scriptureRef: "Romans 8:1", focusEN: "Paul dismantled legalism and proclaimed unshakable security in Christ: zero condemnation.", focusES: "Pablo derribó el legalismo y proclamó seguridad inquebrantable en Cristo: ninguna condenación.", reflectionEN: "What condemnation do you need to lay down at the foot of Romans 8:1 today?", reflectionES: "¿Qué condenación necesitas entregar hoy al pie de Romanos 8:1?"),
                CharacterStudyDay(day: 3, titleEN: "Power Perfected in Weakness", titleES: "Poder Perfeccionado en la Debilidad", scriptureRef: "2 Corinthians 12:9", focusEN: "With an unremoved thorn in his flesh, Paul discovered Christ's sufficiency is strongest where we are weakest.", focusES: "Con un aguijón en la carne, Pablo descubrió que la gracia de Cristo brilla más en nuestra debilidad.", reflectionEN: "How can your weakness become a canvas for Christ's strength rather than a source of shame?", reflectionES: "¿Cómo puede tu debilidad convertirse en escenario del poder de Cristo en vez de vergüenza?"),
                CharacterStudyDay(day: 4, titleEN: "Joy From a Roman Prison", titleES: "Gozo Desde una Prisión Romana", scriptureRef: "Philippians 4:4", focusEN: "Chained to imperial guards, Paul penned the New Testament's brightest anthem of peace and contentment.", focusES: "Encadenado a guardias imperiales, Pablo escribió el canto más luminoso de paz y contentamiento.", reflectionEN: "What anchors your peace when your circumstances cannot be quickly fixed?", reflectionES: "¿Qué ancla tu paz cuando tus circunstancias no cambian de inmediato?"),
                CharacterStudyDay(day: 5, titleEN: "Finishing the Race", titleES: "Terminando la Carrera", scriptureRef: "2 Timothy 4:7", focusEN: "Passing the baton to young Timothy, Paul looked toward his crown of righteousness with fearless peace.", focusES: "Pasando la antorcha al joven Timoteo, Pablo miró hacia su corona de justicia con paz valiente.", reflectionEN: "Who are you mentoring so the faith outlives you?", reflectionES: "¿A quién estás formando para que la fe trascienda tu generación?")
            ],
            achievements: [
                CharacterMilestone(id: "p_a1", titleEN: "Authored 13 New Testament Epistles", titleES: "Escribió 13 Epístolas del Nuevo Testamento", detailEN: "Unpacked justification, spiritual gifts, marriage, the armor of God, and union with Christ.", detailES: "Explicó la justificación, los dones espirituales, la familia, la armadura de Dios y la unión con Cristo.", scriptureRef: "Romans 1:16"),
                CharacterMilestone(id: "p_a2", titleEN: "Planted Churches Across the Mediterranean", titleES: "Plantó Iglesias por Todo el Mediterráneo", detailEN: "Carried the Gospel over 10,000 miles across Asia Minor, Greece, and all the way to Rome.", detailES: "Llevó el Evangelio más de 16,000 kilómetros por Asia Menor, Grecia y hasta Roma.", scriptureRef: "Acts 28:31")
            ],
            struggles: [
                CharacterMilestone(id: "p_s1", titleEN: "Past Persecution of Believers", titleES: "Pasado Perseguidor de Creyentes", detailEN: "Never forgot the weight of approving Stephen's stoning, calling himself the chief of sinners rescued by mercy.", detailES: "Nunca olvidó haber aprobado la muerte de Esteban, reconociéndose rescatado solo por misericordia.", scriptureRef: "1 Timothy 1:15"),
                CharacterMilestone(id: "p_s2", titleEN: "Thorn in the Flesh & Relentless Hardship", titleES: "Aguijón en la Carne y Pruebas Constantes", detailEN: "Endured beatings, shipwrecks, loneliness, and physical affliction while caring for every church.", detailES: "Sufrió azotes, naufragios, soledad y aflicción física mientras cuidaba a todas las iglesias.", scriptureRef: "2 Corinthians 11:25")
            ],
            wordStudies: [
                CharacterWordStudy(id: "p_w1", original: "Χάρις", transliteration: "Charis", strongs: "G5485", languageTag: "Greek", meaningEN: "Grace — unearned favor & empowering presence", meaningES: "Gracia — favor inmerecido y presencia que capacita", insightEN: "Paul opens and closes every single letter with charis—grace both pardons and empowers.", insightES: "Pablo abre y cierra cada una de sus cartas con charis: la gracia perdona y fortalece."),
                CharacterWordStudy(id: "p_w2", original: "Δικαιοσύνη", transliteration: "Dikaiosynē", strongs: "G1343", languageTag: "Greek", meaningEN: "Righteousness — right standing with the Father", meaningES: "Justicia — posición justa delante del Padre", insightEN: "Not earned by works, but received as a gift through union with Jesus Christ.", insightES: "No se gana por méritos, sino que se recibe como regalo mediante la unión con Cristo.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "p_cr1", sourceRef: "Habakkuk 2:4", targetRef: "Romans 1:17", themeEN: "The righteous shall live by faith", themeES: "El justo por la fe vivirá"),
                CharacterCrossRef(id: "p_cr2", sourceRef: "Isaiah 49:6", targetRef: "Acts 13:47", themeEN: "Commissioned as a light to the Gentiles", themeES: "Comisionado como luz para las naciones")
            ],
            mapStops: [
                CharacterMapStop(id: "p_m1", order: 1, nameEN: "Damascus Road", nameES: "Camino a Damasco", region: "Syria", latitude: 33.5138, longitude: 36.2765, scriptureRef: "Acts 9:3", eventEN: "Life-altering encounter with the risen Lord Jesus.", eventES: "Encuentro transformador con el Señor Jesús resucitado."),
                CharacterMapStop(id: "p_m2", order: 2, nameEN: "Antioch of Syria", nameES: "Antioquía de Siria", region: "Asia Minor", latitude: 36.2021, longitude: 36.1606, scriptureRef: "Acts 13:2", eventEN: "Sending church for Paul's missionary journeys.", eventES: "Iglesia enviadora para los viajes misioneros de Pablo."),
                CharacterMapStop(id: "p_m3", order: 3, nameEN: "Ephesus", nameES: "Éfeso", region: "Turkey", latitude: 37.9411, longitude: 27.3420, scriptureRef: "Acts 19:10", eventEN: "Three years of teaching that reached all Asia.", eventES: "Tres años de enseñanza que alcanzaron a toda Asia."),
                CharacterMapStop(id: "p_m4", order: 4, nameEN: "Corinth & Athens", nameES: "Corinto y Atenas", region: "Greece", latitude: 37.9056, longitude: 22.8803, scriptureRef: "Acts 18:1", eventEN: "Proclaimed the Unknown God on Mars Hill and planted Corinth.", eventES: "Proclamó al Dios No Conocido en Atenas y plantó la iglesia en Corinto."),
                CharacterMapStop(id: "p_m5", order: 5, nameEN: "Rome", nameES: "Roma", region: "Italy", latitude: 41.9028, longitude: 12.4964, scriptureRef: "Acts 28:30", eventEN: "Wrote Prison Epistles and testified boldly for Christ.", eventES: "Escribió las Epístolas de la Prisión y testificó sin impedimento.")
            ]
        ),

        // 6. ELIJAH
        BibleCharacterProfile(
            id: "elijah",
            nameEN: "Elijah",
            nameES: "Elías",
            titleEN: "Prophet of Fire & the Still Small Voice",
            titleES: "Profeta del Fuego y del Silbo Apacible",
            category: .prophets,
            testament: "OT",
            eraEN: "c. 875–848 BC · Divided Kingdom",
            eraES: "c. 875–848 a.C. · Reino Dividido",
            photo: "alpine",
            icon: "flame.fill",
            originalName: "אֵלִיָּהוּ",
            transliteration: "Eliyahu",
            strongs: "H452",
            nameMeaningEN: "My God is YHWH",
            nameMeaningES: "Mi Dios es Jehová",
            authoredBooksEN: nil,
            authoredBooksES: nil,
            keyVerseRef: "1 Kings 19:12",
            keyVerseTextEN: "And after the earthquake a fire; but the LORD was not in the fire: and after the fire a still small voice.",
            keyVerseTextES: "Y tras el terremoto un fuego; pero Jehová no estaba en el fuego. Y tras el fuego un silbo apacible y delicado.",
            walkWithFatherEN: "Bold enough to call down fire on Mount Carmel and human enough to collapse under a broom tree in despair the next day, Elijah teaches us that God meets exhausted servants not with scolding, but with warm bread, rest, and a gentle whisper.",
            walkWithFatherES: "Tan valiente como para pedir fuego del cielo en el monte Carmelo y tan humano como para desplomarse exhausto bajo un enebro al día siguiente, Elías nos enseña que Dios recibe al siervo agotado no con reproches, sino con pan, descanso y un silbo apacible.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Fed by Ravens at Cherith", titleES: "Sustentado por Cuervos en Querit", scriptureRef: "1 Kings 17:6", focusEN: "God trains His prophets in hidden seasons of daily dependence.", focusES: "Dios entrena a Sus profetas en temporadas escondidas de dependencia diaria.", reflectionEN: "How is God providing for you one day at a time right now?", reflectionES: "¿Cómo está proveyendo Dios para ti un día a la vez hoy?"),
                CharacterStudyDay(day: 2, titleEN: "Fire on Mount Carmel", titleES: "Fuego en el Monte Carmelo", scriptureRef: "1 Kings 18:38", focusEN: "One surrendered prophet praying simply outshines 450 loud idols.", focusES: "Un profeta rendido orando con sencillez supera a 450 ídolos ruidosos.", reflectionEN: "Where is God calling you to stop wavering between two opinions?", reflectionES: "¿Dónde te llama Dios a dejar de claudicar entre dos pensamientos?"),
                CharacterStudyDay(day: 3, titleEN: "Rest & the Whisper at Horeb", titleES: "Descanso y el Susurro en Horeb", scriptureRef: "1 Kings 19:12", focusEN: "Burnout does not disqualify you—God restores Elijah with sleep, food, whisper, and fresh purpose.", focusES: "El agotamiento no te descalifica: Dios restaura a Elías con sueño, alimento, susurro y nuevo propósito.", reflectionEN: "Are you listening for God's quiet voice beneath life's noise?", reflectionES: "¿Estás afinando tu oído a la voz suave de Dios por encima del ruido?"),
                CharacterStudyDay(day: 4, titleEN: "Passing the Mantle to Elisha", titleES: "Entregando el Manto a Eliseo", scriptureRef: "2 Kings 2:11", focusEN: "Carried up in a whirlwind, Elijah left behind a double-portion successor.", focusES: "Llevado en un torbellino, Elías dejó tras de sí un sucesor con doble porción.", reflectionEN: "What spiritual mantle are you stewarding and preparing to pass on?", reflectionES: "¿Qué manto espiritual estás cuidando y preparando para heredar?")
            ],
            achievements: [
                CharacterMilestone(id: "el_a1", titleEN: "Vindicated the True God at Mount Carmel", titleES: "Vindicó al Dios Verdadero en el Monte Carmelo", detailEN: "Repaired the broken altar and prayed fire down from heaven before all Israel.", detailES: "Reparó el altar derribado y oró hasta que descendió fuego del cielo delante de todo Israel.", scriptureRef: "1 Kings 18:37"),
                CharacterMilestone(id: "el_a2", titleEN: "Raised the Widow of Zarephath's Son", titleES: "Resucitó al Hijo de la Viuda de Sarepta", detailEN: "Demonstrated God's compassion extends beyond borders to a Gentile widow.", detailES: "Demostró que la compasión de Dios alcanza también a una viuda gentil.", scriptureRef: "1 Kings 17:22")
            ],
            struggles: [
                CharacterMilestone(id: "el_s1", titleEN: "Fear, Isolation & Exhaustion Under the Broom Tree", titleES: "Temor, Soledad y Agotamiento Bajo el Enebro", detailEN: "Fled Jezebel's threat thinking he was completely alone until God revealed 7,000 faithful believers.", detailES: "Huyó ante la amenaza de Jezabel creyéndose solo, hasta que Dios le reveló 7,000 fieles.", scriptureRef: "1 Kings 19:4")
            ],
            wordStudies: [
                CharacterWordStudy(id: "el_w1", original: "קוֹל דְּמָמָה דַקָּה", transliteration: "Qol Demamah Daqqah", strongs: "H1827", languageTag: "Hebrew", meaningEN: "Voice of a thin, gentle whisper / hush", meaningES: "Voz de un silbo apacible y delicado", insightEN: "Literally 'a sound of sheer stillness'—God's deepest power speaks in intimate quiet.", insightES: "Literalmente 'sonido de quietud fina': el mayor poder de Dios habla en la intimidad serena.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "el_cr1", sourceRef: "1 Kings 17:1", targetRef: "James 5:17", themeEN: "Elijah was a human just like us—yet fervent prayer moves heaven", themeES: "Elías era un ser humano igual que nosotros, pero la oración ferviente mueve el cielo"),
                CharacterCrossRef(id: "el_cr2", sourceRef: "Malachi 4:5", targetRef: "Matthew 17:3", themeEN: "Elijah appears alongside Moses talking with Jesus", themeES: "Elías aparece junto a Moisés conversando con Jesús")
            ],
            mapStops: [
                CharacterMapStop(id: "el_m1", order: 1, nameEN: "Mount Carmel", nameES: "Monte Carmelo", region: "Northern Israel", latitude: 32.7410, longitude: 35.0439, scriptureRef: "1 Kings 18:19", eventEN: "Showdown with Baal's prophets where heavenly fire fell.", eventES: "Desafío contra los profetas de Baal donde descendió fuego del cielo."),
                CharacterMapStop(id: "el_m2", order: 2, nameEN: "Mount Horeb (Sinai)", nameES: "Monte Horeb (Sinaí)", region: "Sinai", latitude: 28.5392, longitude: 33.9750, scriptureRef: "1 Kings 19:8", eventEN: "Cave where God spoke to Elijah in a still small voice.", eventES: "Cueva donde Dios habló a Elías en un silbo apacible."),
                CharacterMapStop(id: "el_m3", order: 3, nameEN: "Jordan River", nameES: "Río Jordán", region: "Jordan Valley", latitude: 31.8371, longitude: 35.5469, scriptureRef: "2 Kings 2:8", eventEN: "Where Elijah parted the waters and passed his mantle to Elisha.", eventES: "Donde Elías dividió las aguas y entregó su manto a Eliseo.")
            ]
        ),

        // 7. JOSEPH
        BibleCharacterProfile(
            id: "joseph",
            nameEN: "Joseph",
            nameES: "José",
            titleEN: "Dreamer Forged Through Betrayal to Deliverance",
            titleES: "Soñador Forjado de la Traición a la Salvación",
            category: .patriarchs,
            testament: "OT",
            eraEN: "c. 1915–1805 BC · Egypt",
            eraES: "c. 1915–1805 a.C. · Egipto",
            photo: "goldenhour",
            icon: "sun.horizon.fill",
            originalName: "יוֹסֵף",
            transliteration: "Yosef",
            strongs: "H3130",
            nameMeaningEN: "May He Add / Increase",
            nameMeaningES: "Dios Añadirá / Multiplicará",
            authoredBooksEN: nil,
            authoredBooksES: nil,
            keyVerseRef: "Genesis 50:20",
            keyVerseTextEN: "But as for you, ye thought evil against me; but God meant it unto good, to bring to pass, as it is this day, to save much people alive.",
            keyVerseTextES: "Vosotros pensasteis mal contra mí, mas Dios lo encaminó a bien, para hacer lo que vemos hoy, para mantener en vida a mucho pueblo.",
            walkWithFatherEN: "Betrayed into a pit by his brothers, falsely accused in Potiphar's house, and forgotten in prison, Joseph never let bitterness define him. Four times Genesis repeats the secret of his life: 'The LORD was with Joseph.' When power finally came, he chose tearful forgiveness over revenge.",
            walkWithFatherES: "Vendido por sus hermanos, acusado falsamente en casa de Potifar y olvidado en la cárcel, José jamás permitió que la amargura lo definiera. Cuatro veces repite Génesis su secreto: 'Jehová estaba con José'. Cuando llegó al trono, eligió el perdón con lágrimas en lugar de la venganza.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "From Pit to Potiphar's House", titleES: "De la Cisterna a Casa de Potifar", scriptureRef: "Genesis 39:2", focusEN: "God's favor is not tied to your location—it walks with you even into slavery.", focusES: "El favor de Dios no depende del lugar: camina contigo aun en la prueba.", reflectionEN: "Where can you serve with excellence even in an unfair season?", reflectionES: "¿Dónde puedes servir con excelencia incluso en una temporada injusta?"),
                CharacterStudyDay(day: 2, titleEN: "Integrity When Nobody Watches", titleES: "Integridad Cuando Nadie Mira", scriptureRef: "Genesis 39:9", focusEN: "Joseph fled temptation because he lived face-to-face before God.", focusES: "José huyó de la tentación porque vivía delante del rostro de Dios.", reflectionEN: "How does honoring God protect your destiny from short-term compromise?", reflectionES: "¿Cómo protege tu destino el honrar a Dios por encima de la tentación pasajera?"),
                CharacterStudyDay(day: 3, titleEN: "God Meant It for Good", titleES: "Dios lo Encaminó para Bien", scriptureRef: "Genesis 50:20", focusEN: "Forgiveness unlocks the redemptive purpose hidden inside your deepest wounds.", focusES: "El perdón desata el propósito redentor escondido en tus heridas más profundas.", reflectionEN: "Who do you need to release into the Father's hands so healing can flow?", reflectionES: "¿A quién necesitas soltar en manos del Padre para que fluya la sanidad?")
            ],
            achievements: [
                CharacterMilestone(id: "jo_a1", titleEN: "Saved Egypt & Israel Through Seven-Year Famine", titleES: "Salvó a Egipto e Israel Durante Siete Años de Hambre", detailEN: "Interpreted Pharaoh's dreams and governed Egypt with unmatched wisdom.", detailES: "Interpretó los sueños de Faraón y gobernó Egipto con sabiduría extraordinaria.", scriptureRef: "Genesis 41:41")
            ],
            struggles: [
                CharacterMilestone(id: "jo_s1", titleEN: "Thirteen Years of Slavery & Wrongful Imprisonment", titleES: "Trece Años de Esclavitud y Cárcel Injusta", detailEN: "Endured family betrayal, false accusation, and two forgotten years in Pharaoh's dungeon.", detailES: "Sufrió traición familiar, falsa acusación y dos años olvidado en el calabozo.", scriptureRef: "Genesis 40:23")
            ],
            wordStudies: [
                CharacterWordStudy(id: "jo_w1", original: "חָשַׁב", transliteration: "Chashav", strongs: "H2803", languageTag: "Hebrew", meaningEN: "To weave, plan, design like a master artisan", meaningES: "Tejer, diseñar con propósito de artesano", insightEN: "In Genesis 50:20, the same verb shows human malice overwritten by the Father's master tapestry.", insightES: "En Génesis 50:20, el mismo verbo muestra cómo el Padre entreteje el mal humano en un tapiz de bien.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "jo_cr1", sourceRef: "Genesis 50:20", targetRef: "Romans 8:28", themeEN: "God weaves all things together for redemptive good", themeES: "Dios obra todas las cosas para bien redentor")
            ],
            mapStops: [
                CharacterMapStop(id: "jo_m1", order: 1, nameEN: "Dothan", nameES: "Dotán", region: "Samaria", latitude: 32.4136, longitude: 35.2397, scriptureRef: "Genesis 37:17", eventEN: "Where Joseph's brothers cast him into the cistern.", eventES: "Donde sus hermanos lo arrojaron a la cisterna."),
                CharacterMapStop(id: "jo_m2", order: 2, nameEN: "Memphis / Goshen", nameES: "Menfis / Gosén", region: "Egypt", latitude: 29.8447, longitude: 31.2508, scriptureRef: "Genesis 41:43", eventEN: "Seat of Egypt where Joseph governed and reunited with his family.", eventES: "Centro de Egipto donde José gobernó y abrazó a su familia.")
            ]
        ),

        // 8. DANIEL
        BibleCharacterProfile(
            id: "daniel",
            nameEN: "Daniel",
            nameES: "Daniel",
            titleEN: "Uncompromising Statesman & Seer of the Kingdom",
            titleES: "Estadista Íntegro y Profeta del Reino Eterno",
            category: .prophets,
            testament: "OT",
            eraEN: "c. 620–535 BC · Babylonian Exile",
            eraES: "c. 620–535 a.C. · Exilio en Babilonia",
            photo: "milkyway",
            icon: "moon.stars.fill",
            originalName: "דָּנִיֵּאל",
            transliteration: "Daniyel",
            strongs: "H1840",
            nameMeaningEN: "God Is My Judge",
            nameMeaningES: "Dios Es Mi Juez",
            authoredBooksEN: "Book of Daniel",
            authoredBooksES: "Libro de Daniel",
            keyVerseRef: "Daniel 6:10",
            keyVerseTextEN: "His windows being open in his chamber toward Jerusalem, he kneeled upon his knees three times a day, and prayed, and gave thanks before his God, as he did aforetime.",
            keyVerseTextES: "Abiertas las ventanas de su cámara que daban hacia Jerusalén, se arrodillaba tres veces al día, y oraba y daba gracias delante de su Dios, como lo solía hacer antes.",
            walkWithFatherEN: "Carried away as a teenager into pagan Babylon, Daniel proved you can serve with excellence in a secular culture without ever bowing your heart to its idols. Three daily appointments of thanksgiving at an open window sustained him through four empires and a night among hungry lions.",
            walkWithFatherES: "Llevado cautivo en su juventud a la Babilonia pagana, Daniel demostró que se puede servir con excelencia en medio de la cultura sin inclinar el corazón ante sus ídolos. Tres citas diarias de oración y gratitud lo sostuvieron a través de cuatro imperios y una noche en el foso de los leones.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Resolved in the Heart", titleES: "Propuesto en su Corazón", scriptureRef: "Daniel 1:8", focusEN: "Small daily convictions forged in youth prepare us for giant public tests.", focusES: "Las pequeñas convicciones diarias en la juventud preparan para las grandes pruebas públicas.", reflectionEN: "What quiet conviction keeps your heart anchored in today's culture?", reflectionES: "¿Qué convicción diaria mantiene tu corazón anclado hoy?"),
                CharacterStudyDay(day: 2, titleEN: "Open Windows Toward Jerusalem", titleES: "Ventanas Abiertas Hacia Jerusalén", scriptureRef: "Daniel 6:10", focusEN: "When prayer became illegal, Daniel didn't panic or stage a protest—he simply kept praying as before.", focusES: "Cuando orar fue prohibido, Daniel no entró en pánico: simplemente siguió orando como siempre.", reflectionEN: "How steady is your rhythm of prayer when pressure rises?", reflectionES: "¿Qué tan firme es tu ritmo de oración cuando sube la presión?"),
                CharacterStudyDay(day: 3, titleEN: "The Son of Man's Unshakable Kingdom", titleES: "El Reino Inconmovible del Hijo del Hombre", scriptureRef: "Daniel 7:13", focusEN: "Empires rise and crumble, but Christ's Kingdom endures forever.", focusES: "Los imperios se levantan y caen, pero el Reino de Cristo permanece para siempre.", reflectionEN: "How does Christ's eternal throne calm your anxiety about world events?", reflectionES: "¿Cómo calma tu ansiedad sobre el mundo el saber que Cristo reina para siempre?")
            ],
            achievements: [
                CharacterMilestone(id: "da_a1", titleEN: "Served Four Kings With Blameless Integrity", titleES: "Sirvió a Cuatro Reyes con Integridad Intachable", detailEN: "Even jealous rivals could find zero corruption in his work or character.", detailES: "Ni siquiera sus rivales celosos pudieron hallar falta alguna en su carácter.", scriptureRef: "Daniel 6:4"),
                CharacterMilestone(id: "da_a2", titleEN: "Authored Key Messianic & End-Times Prophecies", titleES: "Escribió Profecías Clave sobre el Mesías y Su Reino", detailEN: "Received the vision of the Son of Man—Jesus's favorite title for Himself.", detailES: "Recibió la visión del Hijo del Hombre, el título favorito de Jesús para sí mismo.", scriptureRef: "Daniel 7:14")
            ],
            struggles: [
                CharacterMilestone(id: "da_s1", titleEN: "Lifelong Exile & Conspiracy to the Lions' Den", titleES: "Exilio de por Vida y Conspiración al Foso de los Leones", detailEN: "Lived his whole adult life far from Judah, enduring political traps for his faithfulness.", detailES: "Vivió toda su vida adulta lejos de Judá, enfrentando trampas políticas por su fidelidad.", scriptureRef: "Daniel 6:16")
            ],
            wordStudies: [
                CharacterWordStudy(id: "da_w1", original: "בַּר אֱנָשׁ", transliteration: "Bar Enash", strongs: "H606", languageTag: "Aramaic", meaningEN: "Son of Man (Heavenly Messianic King)", meaningES: "Hijo del Hombre (Rey Mesiánico Celestial)", insightEN: "Jesus quoted Daniel 7:13 directly before the Sanhedrin to declare His divine kingship.", insightES: "Jesús citó Daniel 7:13 directamente ante el Sanedrín para declarar Su realeza divina.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "da_cr1", sourceRef: "Daniel 7:13", targetRef: "Matthew 26:64", themeEN: "Jesus claims Daniel's Son of Man prophecy", themeES: "Jesús declara ser el Hijo del Hombre de Daniel")
            ],
            mapStops: [
                CharacterMapStop(id: "da_m1", order: 1, nameEN: "Jerusalem", nameES: "Jerusalén", region: "Judah", latitude: 31.7767, longitude: 35.2345, scriptureRef: "Daniel 1:1", eventEN: "Homeland Daniel prayed toward three times daily.", eventES: "Tierra natal hacia donde Daniel oraba tres veces al día."),
                CharacterMapStop(id: "da_m2", order: 2, nameEN: "Babylon", nameES: "Babilonia", region: "Iraq / Mesopotamia", latitude: 32.5422, longitude: 44.4210, scriptureRef: "Daniel 6:16", eventEN: "Imperial capital of the visions and the lions' den deliverance.", eventES: "Capital imperial de sus visiones y la liberación del foso de los leones.")
            ]
        ),

        // 9. PETER
        BibleCharacterProfile(
            id: "peter",
            nameEN: "Simon Peter",
            nameES: "Simón Pedro",
            titleEN: "Fisherman, Rock of Confession & Restored Shepherd",
            titleES: "Pescador, Roca de Confesión y Pastor Restaurado",
            category: .gospels,
            testament: "NT",
            eraEN: "c. 1 BC–AD 64 · Gospels & Acts",
            eraES: "c. 1 a.C.–64 d.C. · Evangelios y Hechos",
            photo: "sea_boat",
            icon: "water.waves",
            originalName: "Πέτρος / כֵּיפָא",
            transliteration: "Petros / Cephas",
            strongs: "G4074",
            nameMeaningEN: "Rock / Stone",
            nameMeaningES: "Roca / Piedra",
            authoredBooksEN: "1 Peter, 2 Peter (and eyewitness source for Gospel of Mark)",
            authoredBooksES: "1 Pedro, 2 Pedro (y testimonio base del Evangelio de Marcos)",
            keyVerseRef: "John 21:17",
            keyVerseTextEN: "Lord, thou knowest all things; thou knowest that I love thee. Jesus saith unto him, Feed my sheep.",
            keyVerseTextES: "Señor, tú lo sabes todo; tú sabes que te amo. Jesús le dijo: Apacienta mis ovejas.",
            walkWithFatherEN: "Impulsive enough to step onto stormy waves and fragile enough to deny Jesus beside a charcoal fire, Peter is the patron saint of second chances. Jesus met his three denials with three charcoal-fire invitations to love and feed His sheep—turning a trembling fisherman into Pentecost's boldest preacher.",
            walkWithFatherES: "Tan impulsivo como para caminar sobre las olas y tan frágil como para negar a Jesús junto a un fuego de brasas, Pedro es el retrato vivo de las segundas oportunidades. Jesús respondió a sus tres negaciones con tres invitaciones a amar y apacentar Sus ovejas.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Stepping Out of the Boat", titleES: "Saliendo de la Barca", scriptureRef: "Matthew 14:29", focusEN: "Faith walks on water as long as our eyes stay fixed on Jesus rather than the wind.", focusES: "La fe camina sobre el agua mientras nuestros ojos permanecen fijos en Jesús y no en el viento.", reflectionEN: "Where is Jesus inviting you to step out in trust today?", reflectionES: "¿Dónde te invita Jesús hoy a dar un paso de fe fuera de la barca?"),
                CharacterStudyDay(day: 2, titleEN: "Restored by the Charcoal Fire", titleES: "Restaurado Junto a las Brasas", scriptureRef: "John 21:15", focusEN: "Failure is never the final word when you run back into the arms of the risen Christ.", focusES: "El fracaso nunca tiene la última palabra cuando vuelves a los brazos de Cristo resucitado.", reflectionEN: "What past mistake do you need to let Jesus heal and recommission?", reflectionES: "¿Qué error del pasado necesitas dejar que Jesús sane y transforme hoy?"),
                CharacterStudyDay(day: 3, titleEN: "Pentecost Boldness & Living Hope", titleES: "Denuedo en Pentecostés y Esperanza Viva", scriptureRef: "1 Peter 1:3", focusEN: "Filled with the Holy Spirit, the fisherman became a steadfast pillar of hope for suffering believers.", focusES: "Lleno del Espíritu Santo, el pescador se convirtió en columna de esperanza viva para la iglesia.", reflectionEN: "How does the Spirit empower you beyond your natural personality?", reflectionES: "¿Cómo te fortalece el Espíritu más allá de tu temperamento natural?")
            ],
            achievements: [
                CharacterMilestone(id: "pe_a1", titleEN: "Preached at Pentecost (3,000 Saved)", titleES: "Predicó en Pentecostés (3,000 Convertidos)", detailEN: "Opened the Gospel door to Jews at Pentecost and to Gentiles in Cornelius's house.", detailES: "Abrió la puerta del Evangelio en Pentecostés y a los gentiles en casa de Cornelio.", scriptureRef: "Acts 2:41"),
                CharacterMilestone(id: "pe_a2", titleEN: "Authored 1 & 2 Peter", titleES: "Escribió 1 y 2 Pedro", detailEN: "Strengthened persecuted believers with living hope, royal priesthood identity, and sober endurance.", detailES: "Fortaleció a creyentes perseguidos con esperanza viva e identidad de sacerdocio real.", scriptureRef: "1 Peter 2:9")
            ],
            struggles: [
                CharacterMilestone(id: "pe_s1", titleEN: "Threefold Denial Before the Crucifixion", titleES: "Tres Negaciones Antes de la Crucifixión", detailEN: "Boasted he would never fall away, yet panicked under pressure—weeping bitterly until restored.", detailES: "Aseguró que nunca caería, pero cedió al miedo y lloró amargamente hasta ser restaurado.", scriptureRef: "Luke 22:61")
            ],
            wordStudies: [
                CharacterWordStudy(id: "pe_w1", original: "Ἀγαπάω / Φιλέω", transliteration: "Agapaō / Phileō", strongs: "G25", languageTag: "Greek", meaningEN: "Covenant self-giving love & tender affection", meaningES: "Amor de entrega total y afecto entrañable", insightEN: "In John 21, Jesus gently meets Peter right where his humbled heart stands and restores his calling.", insightES: "En Juan 21, Jesús desciende con ternura al nivel del corazón humillado de Pedro para restaurar su llamado.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "pe_cr1", sourceRef: "Exodus 19:6", targetRef: "1 Peter 2:9", themeEN: "Believers called a royal priesthood and holy nation", themeES: "Los creyentes llamados real sacerdocio y nación santa")
            ],
            mapStops: [
                CharacterMapStop(id: "pe_m1", order: 1, nameEN: "Bethsaida & Capernaum", nameES: "Betsaida y Capernaum", region: "Galilee", latitude: 32.9096, longitude: 35.6305, scriptureRef: "Mark 1:16", eventEN: "Where fisherman Simon dropped his nets to follow Jesus.", eventES: "Donde Simón el pescador dejó sus redes para seguir a Jesús."),
                CharacterMapStop(id: "pe_m2", order: 2, nameEN: "Caesarea", nameES: "Cesarea", region: "Coastal Israel", latitude: 32.5000, longitude: 34.8920, scriptureRef: "Acts 10:44", eventEN: "Cornelius's home where the Holy Spirit fell on the Gentiles.", eventES: "Casa de Cornelio donde el Espíritu Santo descendió sobre los gentiles.")
            ]
        ),

        // 10. ESTHER
        BibleCharacterProfile(
            id: "esther",
            nameEN: "Queen Esther",
            nameES: "Reina Ester",
            titleEN: "Courageous Intercessor for Such a Time as This",
            titleES: "Intercesora Valiente para Esta Hora",
            category: .patriarchs,
            testament: "OT",
            eraEN: "c. 483–473 BC · Persian Empire",
            eraES: "c. 483–473 a.C. · Imperio Persa",
            photo: "candle",
            icon: "crown.fill",
            originalName: "אֶסְתֵּר / הֲדַסָּה",
            transliteration: "Ester / Hadassah",
            strongs: "H635",
            nameMeaningEN: "Star / Myrtle",
            nameMeaningES: "Estrella / Mirto",
            authoredBooksEN: nil,
            authoredBooksES: nil,
            keyVerseRef: "Esther 4:14",
            keyVerseTextEN: "And who knoweth whether thou art come to the kingdom for such a time as this?",
            keyVerseTextES: "¿Y quién sabe si para esta hora has llegado al reino?",
            walkWithFatherEN: "Even in a book where God's name is never printed aloud, His unseen providence shines on every page. Raised as an orphan by Mordecai, Esther traded self-preservation for fasting and fearless advocacy—risking her crown and life to rescue an entire people.",
            walkWithFatherES: "Incluso en un libro donde el nombre de Dios no aparece escrito, Su providencia brilla en cada página. Criada como huérfana por Mardoqueo, Ester cambió la comodidad por ayuno e intercesión valiente, arriesgando su vida para salvar a todo su pueblo.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "For Such a Time as This", titleES: "Para Esta Hora Has Llegado al Reino", scriptureRef: "Esther 4:14", focusEN: "God places His sons and daughters strategically where courage is needed most.", focusES: "Dios posiciona estratégicamente a Sus hijos donde más se necesita valentía.", reflectionEN: "Where has God placed you with influence you haven't yet stepped into?", reflectionES: "¿En qué lugar te ha colocado Dios con una influencia que aún temes usar?"),
                CharacterStudyDay(day: 2, titleEN: "Fasting Before Stepping Forward", titleES: "Ayuno Antes de Dar el Paso", scriptureRef: "Esther 4:16", focusEN: "Esther didn't rush into the throne room alone—she mobilized three days of united fasting.", focusES: "Ester no entró sola al salón del trono: convocó tres días de ayuno unido.", reflectionEN: "How does prayerful preparation replace panic with poised wisdom?", reflectionES: "¿Cómo reemplaza la preparación en oración al pánico por sabiduría serena?"),
                CharacterStudyDay(day: 3, titleEN: "Sorrow Turned to Joy", titleES: "Dolor Transformado en Gozo", scriptureRef: "Esther 9:22", focusEN: "The very decree meant to destroy God's people became a memorial of deliverance.", focusES: "El mismo decreto diseñado para destruir al pueblo se convirtió en memoria de salvación.", reflectionEN: "What battle are you trusting God to turn into testimony?", reflectionES: "¿Qué batalla confías que Dios convertirá en testimonio?")
            ],
            achievements: [
                CharacterMilestone(id: "es_a1", titleEN: "Rescued the Jewish Nation From Haman's Plot", titleES: "Rescató a la Nación Judía del Complot de Amán", detailEN: "Approached King Xerxes uninvited with wisdom and overturned a genocidal decree.", detailES: "Se presentó ante el rey Asuero con sabiduría y revirtió el decreto de destrucción.", scriptureRef: "Esther 7:3")
            ],
            struggles: [
                CharacterMilestone(id: "es_s1", titleEN: "Initial Fear of Losing Safety & Position", titleES: "Temor Inicial de Perder su Seguridad", detailEN: "At first hesitated to risk death by entering the king's court before embracing courageous faith.", detailES: "Al inicio dudó ante la pena de muerte por presentarse sin ser llamada, hasta abrazar la fe valiente.", scriptureRef: "Esther 4:11")
            ],
            wordStudies: [
                CharacterWordStudy(id: "es_w1", original: "רֶוַח וְהַצָּלָה", transliteration: "Revach we-Hatzalah", strongs: "H7305", languageTag: "Hebrew", meaningEN: "Breathing room, relief, and deliverance", meaningES: "Respiro, alivio y liberación", insightEN: "Mordecai's faith declared that God's deliverance never depends on human politics—yet invites our yes.", insightES: "La fe de Mardoqueo afirmó que la liberación viene de Dios, pero invita nuestro sí valiente.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "es_cr1", sourceRef: "Esther 4:16", targetRef: "Hebrews 4:16", themeEN: "Unlike Xerxes's fearful court, we approach our Father's throne of grace boldly", themeES: "A diferencia de la corte de Asuero, nos acercamos confiadamente al trono de la gracia")
            ],
            mapStops: [
                CharacterMapStop(id: "es_m1", order: 1, nameEN: "Susa Citadel", nameES: "Ciudadela de Susa", region: "Persia (Iran)", latitude: 32.1892, longitude: 48.2436, scriptureRef: "Esther 1:2", eventEN: "Winter palace of Persia where Queen Esther interceded for her people.", eventES: "Palacio real de Persia donde la reina Ester intercedió por su pueblo.")
            ]
        ),

        // 11. RUTH
        BibleCharacterProfile(
            id: "ruth",
            nameEN: "Ruth",
            nameES: "Rut",
            titleEN: "Loyal Daughter & Ancestor of the Messiah",
            titleES: "Hija Leal y Antepasada del Mesías",
            category: .patriarchs,
            testament: "OT",
            eraEN: "c. 1150 BC · Era of the Judges",
            eraES: "c. 1150 a.C. · Era de los Jueces",
            photo: "wheat",
            icon: "leaf.fill",
            originalName: "רוּת",
            transliteration: "Rut",
            strongs: "H7327",
            nameMeaningEN: "Companion / Loyal Friend",
            nameMeaningES: "Compañera / Amiga Leal",
            authoredBooksEN: nil,
            authoredBooksES: nil,
            keyVerseRef: "Ruth 1:16",
            keyVerseTextEN: "Whither thou goest, I will go; and where thou lodgest, I will lodge: thy people shall be my people, and thy God my God.",
            keyVerseTextES: "A dondequiera que tú fueres, iré yo, y dondequiera que vivieres, viviré. Tu pueblo será mi pueblo, y tu Dios mi Dios.",
            walkWithFatherEN: "A widowed Moabite outsider with zero status, Ruth chose covenant love over convenience. Seeking refuge under the wings of Israel's God, she met Boaz the Kinsman-Redeemer—a living portrait of Jesus redeeming us into David's royal family.",
            walkWithFatherES: "Viuda moabita sin estatus social, Rut eligió el amor de pacto por encima de la comodidad. Al refugiarse bajo las alas del Dios de Israel, conoció a Booz el pariente redentor, retrato vivo de Jesús redimiéndonos hacia el linaje real de David.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Covenant Loyalty in Loss", titleES: "Lealtad de Pacto en Medio de la Pérdida", scriptureRef: "Ruth 1:16", focusEN: "True devotion shines brightest when nothing worldly is left to gain.", focusES: "La devoción verdadera brilla más cuando no queda nada terrenal que ganar.", reflectionEN: "Who in your life needs steady, loyal love in a season of grief?", reflectionES: "¿Quién en tu vida necesita amor leal y constante en medio del dolor?"),
                CharacterStudyDay(day: 2, titleEN: "Under the Wings of Refuge", titleES: "Bajo las Alas del Refugio", scriptureRef: "Ruth 2:12", focusEN: "God notices humble faithfulness in ordinary fields and rewards those who trust Him.", focusES: "Dios nota la fidelidad humilde en los campos cotidianos y recompensa a quienes confían en Él.", reflectionEN: "How is God showing quiet kindness in your daily routine?", reflectionES: "¿Cómo muestra Dios Su bondad silenciosa en tu rutina diaria?"),
                CharacterStudyDay(day: 3, titleEN: "Redeemed Into the Messiah's Line", titleES: "Redimida al Linaje del Mesías", scriptureRef: "Ruth 4:17", focusEN: "The outsider became King David's great-grandmother—proof grace welcomes every nation.", focusES: "La extranjera se convirtió en bisabuela del rey David: prueba de que la gracia abraza a toda nación.", reflectionEN: "How does Ruth's story remind you that God wastes no chapter of your past?", reflectionES: "¿Cómo te recuerda la historia de Rut que Dios no desperdicia ningún capítulo de tu pasado?")
            ],
            achievements: [
                CharacterMilestone(id: "ru_a1", titleEN: "Great-Grandmother of King David & Ancestor of Christ", titleES: "Bisabuela del Rey David y Antepasada de Cristo", detailEN: "Honored by name in Matthew's genealogy of Jesus.", detailES: "Honrada por nombre en la genealogía de Jesús en Mateo.", scriptureRef: "Matthew 1:5")
            ],
            struggles: [
                CharacterMilestone(id: "ru_s1", titleEN: "Widowhood, Poverty & Foreign Status", titleES: "Viudez, Pobreza y Condición de Extranjera", detailEN: "Left homeland and security to glean barley stalks to feed Naomi.", detailES: "Dejó su tierra y seguridad para espigar cebada y sustentar a Noemí.", scriptureRef: "Ruth 2:2")
            ],
            wordStudies: [
                CharacterWordStudy(id: "ru_w1", original: "גֹּאֵל", transliteration: "Go'el", strongs: "H1350", languageTag: "Hebrew", meaningEN: "Kinsman-Redeemer who buys back a relative in need", meaningES: "Pariente Redentor que rescata al necesitado", insightEN: "Boaz as go'el directly foreshadows Jesus paying the price to redeem humanity.", insightES: "Booz como go'el prefigura directamente a Jesús pagando el precio para redimirnos.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "ru_cr1", sourceRef: "Ruth 4:14", targetRef: "Matthew 1:5", themeEN: "Ruth enters the royal Messianic lineage", themeES: "Rut entra en el linaje real mesiánico")
            ],
            mapStops: [
                CharacterMapStop(id: "ru_m1", order: 1, nameEN: "Moab Highlands", nameES: "Campos de Moab", region: "Jordan", latitude: 31.1801, longitude: 35.7048, scriptureRef: "Ruth 1:6", eventEN: "Homeland Ruth left behind to walk with Naomi and God.", eventES: "Tierra que Rut dejó atrás para caminar con Noemí y Dios."),
                CharacterMapStop(id: "ru_m2", order: 2, nameEN: "Bethlehem Harvest Fields", nameES: "Campos de Cosecha de Belén", region: "Judah", latitude: 31.7054, longitude: 35.2024, scriptureRef: "Ruth 2:3", eventEN: "Barley fields of Boaz where redemption began.", eventES: "Campos de cebada de Booz donde comenzó la redención.")
            ]
        ),

        // 12. SOLOMON
        BibleCharacterProfile(
            id: "solomon",
            nameEN: "King Solomon",
            nameES: "Rey Salomón",
            titleEN: "Builder of the Temple & Sage of Proverbs",
            titleES: "Constructor del Templo y Sabio de Proverbios",
            category: .kingsLeaders,
            testament: "OT",
            eraEN: "c. 970–931 BC · Golden Age of Israel",
            eraES: "c. 970–931 a.C. · Edad de Oro de Israel",
            photo: "cathedral",
            icon: "building.columns.fill",
            originalName: "שְׁלֹמֹה",
            transliteration: "Shelomoh",
            strongs: "H8010",
            nameMeaningEN: "Peaceable (from Shalom)",
            nameMeaningES: "Pacífico (de Shalom)",
            authoredBooksEN: "Proverbs, Ecclesiastes, Song of Solomon, Psalms 72 & 127",
            authoredBooksES: "Proverbios, Eclesiastés, Cantar de los Cantares, Salmos 72 y 127",
            keyVerseRef: "1 Kings 3:9",
            keyVerseTextEN: "Give therefore thy servant an understanding heart to judge thy people, that I may discern between good and bad.",
            keyVerseTextES: "Da, pues, a tu siervo corazón entendido para juzgar a tu pueblo, y para discernir entre lo bueno y lo malo.",
            walkWithFatherEN: "Solomon began with the humblest prayer a leader can pray—asking not for wealth or power, but for a listening heart. Yet his later drift into divided loyalties warns us that brilliant wisdom is never enough without a guarded, undivided heart.",
            walkWithFatherES: "Salomón comenzó con la oración más humilde que un líder puede hacer: no pidió riquezas, sino un corazón que escuche. Sin embargo, su desvío posterior nos advierte que la sabiduría brillante no basta sin un corazón guardado y entero para Dios.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Asking for a Listening Heart", titleES: "Pidiendo un Corazón que Escuche", scriptureRef: "1 Kings 3:9", focusEN: "True wisdom begins with humility and the fear of the LORD.", focusES: "La verdadera sabiduría comienza con humildad y temor de Jehová.", reflectionEN: "What decision right now needs God's discernment more than human speed?", reflectionES: "¿Qué decisión necesita hoy discernimiento de Dios más que prisa humana?"),
                CharacterStudyDay(day: 2, titleEN: "Dedicating the House of Prayer", titleES: "Dedicando la Casa de Oración", scriptureRef: "1 Kings 8:27", focusEN: "Even the grandest temple cannot contain God—yet He delights to hear His people pray.", focusES: "Ni el templo más majestuoso contiene a Dios, pero Él se deleita en escuchar a Su pueblo orar.", reflectionEN: "How do you keep your own heart a quiet temple for the Spirit?", reflectionES: "¿Cómo guardas tu propio corazón como templo sereno del Espíritu?"),
                CharacterStudyDay(day: 3, titleEN: "Guarding Against Divided Devotion", titleES: "Guardándose del Corazón Dividido", scriptureRef: "Ecclesiastes 12:13", focusEN: "After testing every pleasure under the sun, Solomon concludes: fear God and keep His commands.", focusES: "Tras probar todo placer bajo el sol, Salomón concluye: teme a Dios y guarda Sus mandamientos.", reflectionEN: "What subtle compromise needs to be pruned before it divides your heart?", reflectionES: "¿Qué pequeño compromiso necesitas cortar antes de que divida tu corazón?")
            ],
            achievements: [
                CharacterMilestone(id: "so_a1", titleEN: "Built Jerusalem's First Temple & Authored Wisdom Literature", titleES: "Edificó el Primer Templo y Escribió la Literatura Sapiencial", detailEN: "Gave humanity Proverbs, Ecclesiastes, and Song of Solomon.", detailES: "Legó a la humanidad Proverbios, Eclesiastés y Cantar de los Cantares.", scriptureRef: "1 Kings 4:32")
            ],
            struggles: [
                CharacterMilestone(id: "so_s1", titleEN: "Political Marriages & Idolatry in Old Age", titleES: "Alianzas Políticas e Idolatría en su Vejez", detailEN: "Allowed divided affections to turn his heart away from wholehearted devotion.", detailES: "Permitió que afectos divididos desviaran su corazón de la devoción entera.", scriptureRef: "1 Kings 11:4")
            ],
            wordStudies: [
                CharacterWordStudy(id: "so_w1", original: "חָכְמָה", transliteration: "Chokmah", strongs: "H2451", languageTag: "Hebrew", meaningEN: "Skillful living aligned with God's design", meaningES: "Sabiduría práctica alineada al diseño de Dios", insightEN: "Biblical wisdom is never merely abstract IQ—it is craftsmanship for walking righteously.", insightES: "La sabiduría bíblica no es solo intelecto abstracto: es destreza para vivir rectamente.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "so_cr1", sourceRef: "1 Kings 10:1", targetRef: "Matthew 12:42", themeEN: "Jesus declares 'One greater than Solomon is here'", themeES: "Jesús declara 'Uno mayor que Salomón está aquí'")
            ],
            mapStops: [
                CharacterMapStop(id: "so_m1", order: 1, nameEN: "Gibeon", nameES: "Gabaón", region: "Benjamin", latitude: 31.8475, longitude: 35.1842, scriptureRef: "1 Kings 3:5", eventEN: "Where God appeared in a dream and granted Solomon wisdom.", eventES: "Donde Dios se apareció en sueños y concedió sabiduría a Salomón."),
                CharacterMapStop(id: "so_m2", order: 2, nameEN: "Temple Mount, Jerusalem", nameES: "Monte del Templo, Jerusalén", region: "Judea", latitude: 31.7780, longitude: 35.2354, scriptureRef: "1 Kings 8:10", eventEN: "Site of Solomon's glorious Temple filled with God's cloud.", eventES: "Lugar del glorioso Templo de Salomón lleno de la nube de Dios.")
            ]
        ),

        // 13. ISAIAH
        BibleCharacterProfile(
            id: "isaiah",
            nameEN: "Isaiah",
            nameES: "Isaías",
            titleEN: "The Messianic Prophet of Glory & Comfort",
            titleES: "El Profeta Mesiánico de la Gloria y Consolación",
            category: .prophets,
            testament: "OT",
            eraEN: "c. 740–681 BC · Kingdom of Judah",
            eraES: "c. 740–681 a.C. · Reino de Judá",
            photo: "sunbeams",
            icon: "sun.max.fill",
            originalName: "יְשַׁעְיָהוּ",
            transliteration: "Yeshayahu",
            strongs: "H3470",
            nameMeaningEN: "YHWH Is Salvation",
            nameMeaningES: "Jehová Es Salvación",
            authoredBooksEN: "Book of Isaiah",
            authoredBooksES: "Libro de Isaías",
            keyVerseRef: "Isaiah 6:8",
            keyVerseTextEN: "Also I heard the voice of the Lord, saying, Whom shall I send, and who will go for us? Then said I, Here am I; send me.",
            keyVerseTextES: "Después oí la voz del Señor, que decía: ¿A quién enviaré, y quién irá por nosotros? Entonces respondí yo: Heme aquí, envíame a mí.",
            walkWithFatherEN: "In the year King Uzziah died, Isaiah saw the true King high and lifted up. Cleansed by a live coal from the altar, he spent sixty years painting the clearest Old Testament portrait of Jesus—Immanuel, Prince of Peace, and Suffering Servant.",
            walkWithFatherES: "En el año que murió el rey Uzías, Isaías vio al Rey verdadero alto y sublime. Purificado por un carbón del altar, pasó sesenta años pintando el retrato más claro del Antiguo Testamento sobre Jesús: Emanuel, Príncipe de Paz y Siervo Sufriente.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Holy, Holy, Holy — Here Am I", titleES: "Santo, Santo, Santo — Heme Aquí", scriptureRef: "Isaiah 6:8", focusEN: "Beholding God's holiness cleanses our shame and ignites willing obedience.", focusES: "Contemplar la santidad de Dios limpia nuestra vergüenza y enciende una obediencia dispuesta.", reflectionEN: "Where are you saying 'Here am I, send me' to the Father today?", reflectionES: "¿En qué área estás respondiendo hoy 'Heme aquí, envíame a mí'?"),
                CharacterStudyDay(day: 2, titleEN: "Wings Like Eagles", titleES: "Alas Como Águilas", scriptureRef: "Isaiah 40:31", focusEN: "Waiting on the Lord isn't passive delay—it is trading human exhaustion for divine endurance.", focusES: "Esperar en Jehová no es pasividad: es cambiar el agotamiento humano por fuerza divina.", reflectionEN: "What burden can you exchange for God's quiet strength today?", reflectionES: "¿Qué carga puedes intercambiar hoy por la fuerza serena de Dios?"),
                CharacterStudyDay(day: 3, titleEN: "The Suffering Servant", titleES: "El Siervo Sufriente", scriptureRef: "Isaiah 53:5", focusEN: "Seven centuries before Calvary, Isaiah saw our peace purchased by Messiah's wounds.", focusES: "Siete siglos antes del Calvario, Isaías vio nuestra paz comprada por las heridas del Mesías.", reflectionEN: "Take a slow moment to thank Jesus for bearing your griefs and peace.", reflectionES: "Toma un momento sereno para agradecer a Jesús por llevar tus dolores y darte paz.")
            ],
            achievements: [
                CharacterMilestone(id: "is_a1", titleEN: "Authored the 'Fifth Gospel' of Messianic Prophecy", titleES: "Escribió el 'Quinto Evangelio' de Profecía Mesiánica", detailEN: "Quoted more often in the New Testament than any other writing prophet.", detailES: "Citado en el Nuevo Testamento más que cualquier otro profeta escritor.", scriptureRef: "Isaiah 9:6")
            ],
            struggles: [
                CharacterMilestone(id: "is_s1", titleEN: "Preaching to Hardened Hearts Across Four Kings", titleES: "Predicar a Corazones Endurecidos Bajo Cuatro Reyes", detailEN: "Faithfully spoke truth to Judah even when kings resisted and Assyrian armies surrounded Jerusalem.", detailES: "Habló la verdad con fidelidad aun cuando los reyes se resistían y Asiria sitiaba Jerusalén.", scriptureRef: "Isaiah 6:9")
            ],
            wordStudies: [
                CharacterWordStudy(id: "is_w1", original: "קָדוֹשׁ", transliteration: "Qadosh", strongs: "H6918", languageTag: "Hebrew", meaningEN: "Holy — utterly set apart in radiant purity", meaningES: "Santo — apartado en pureza radiante", insightEN: "The threefold 'Qadosh, Qadosh, Qadosh' marks God's supreme transcendent beauty.", insightES: "El triple 'Qadosh, Qadosh, Qadosh' expresa la belleza suprema y única de Dios.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "is_cr1", sourceRef: "Isaiah 61:1", targetRef: "Luke 4:18", themeEN: "Jesus opens His public ministry reading Isaiah 61 in Nazareth", themeES: "Jesús inicia Su ministerio público leyendo Isaías 61 en Nazaret")
            ],
            mapStops: [
                CharacterMapStop(id: "is_m1", order: 1, nameEN: "Jerusalem Temple Courts", nameES: "Atrios del Templo de Jerusalén", region: "Judah", latitude: 31.7780, longitude: 35.2354, scriptureRef: "Isaiah 6:1", eventEN: "Where Isaiah beheld the Lord's throne and ministered to Judah's kings.", eventES: "Donde Isaías contempló el trono del Señor y ministró a los reyes de Judá.")
            ]
        ),

        // 14. JOHN THE BELOVED
        BibleCharacterProfile(
            id: "john_apostle",
            nameEN: "John the Beloved",
            nameES: "Juan el Amado",
            titleEN: "Apostle of Love, Gospel Author & Seer of Patmos",
            titleES: "Apóstol del Amor, Evangelista y Vidente de Patmos",
            category: .apostlesAuthors,
            testament: "NT",
            eraEN: "c. AD 6–100 · Jerusalem, Ephesus & Patmos",
            eraES: "c. 6–100 d.C. · Jerusalén, Éfeso y Patmos",
            photo: "aurora",
            icon: "heart.fill",
            originalName: "Ἰωάννης / יוֹחָנָן",
            transliteration: "Iōannēs / Yochanan",
            strongs: "G2491",
            nameMeaningEN: "YHWH Is Gracious",
            nameMeaningES: "Jehová Es Misericordioso",
            authoredBooksEN: "Gospel of John, 1 John, 2 John, 3 John, Revelation",
            authoredBooksES: "Evangelio de Juan, 1 Juan, 2 Juan, 3 Juan, Apocalipsis",
            keyVerseRef: "1 John 4:16",
            keyVerseTextEN: "God is love; and he that dwelleth in love dwelleth in God, and God in him.",
            keyVerseTextES: "Dios es amor; y el que permanece en amor, permanece en Dios, y Dios en él.",
            walkWithFatherEN: "Nicknamed a 'Son of Thunder' who once asked to call fire down on a village, John leaned on Jesus's chest at the Last Supper and was remade into the Apostle of Love. Exiled to rocky Patmos in old age, he received the breathtaking Revelation of the Lamb victorious.",
            walkWithFatherES: "Llamado 'Hijo del Trueno' por querer hacer descender fuego sobre una aldea, Juan se recostó en el pecho de Jesús y fue transformado en el Apóstol del Amor. Exiliado en Patmos en su ancianidad, recibió la gloriosa revelación del Cordero vencedor.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "From Son of Thunder to Disciple of Love", titleES: "De Hijo del Trueno a Discípulo del Amor", scriptureRef: "1 John 4:19", focusEN: "Proximity to Jesus melts harshness into tender, fearless love.", focusES: "La cercanía con Jesús transforma la dureza en amor tierno y valiente.", reflectionEN: "How is abiding near Jesus softening your tone toward others?", reflectionES: "¿Cómo está suavizando el permanecer en Jesús tu trato hacia los demás?"),
                CharacterStudyDay(day: 2, titleEN: "Abiding in the True Vine", titleES: "Permaneciendo en la Vid Verdadera", scriptureRef: "John 15:5", focusEN: "Spiritual fruit flows from remaining connected to Christ, never frantic striving.", focusES: "El fruto espiritual brota de permanecer unido a Cristo, no del esfuerzo ansioso.", reflectionEN: "What helps you stay connected to the Vine throughout a busy day?", reflectionES: "¿Qué te ayuda a permanecer unido a la Vid en medio de un día ocupado?"),
                CharacterStudyDay(day: 3, titleEN: "Patmos & All Things Made New", titleES: "Patmos y Todas las Cosas Hechas Nuevas", scriptureRef: "Revelation 21:5", focusEN: "Even exile becomes a sanctuary when the risen Christ unveils eternity.", focusES: "Incluso el exilio se vuelve santuario cuando Cristo resucitado revela la eternidad.", reflectionEN: "How does knowing the end of the story fill your present with hope?", reflectionES: "¿Cómo llena tu presente de esperanza el conocer el final glorioso de la historia?")
            ],
            achievements: [
                CharacterMilestone(id: "jn_a1", titleEN: "Authored Five New Testament Books", titleES: "Escribió Cinco Libros del Nuevo Testamento", detailEN: "Gave the church the Gospel of John, three epistles of love, and the Book of Revelation.", detailES: "Legó a la iglesia el Evangelio de Juan, tres epístolas de amor y el libro de Apocalipsis.", scriptureRef: "John 20:31")
            ],
            struggles: [
                CharacterMilestone(id: "jn_s1", titleEN: "Early Ambition & Exile on Patmos", titleES: "Ambición Temprana y Exilio en Patmos", detailEN: "Once asked for the highest seat in the Kingdom before learning greatness is loving service.", detailES: "Llegó a pedir los primeros asientos del Reino antes de aprender que la grandeza es servir en amor.", scriptureRef: "Mark 10:37")
            ],
            wordStudies: [
                CharacterWordStudy(id: "jn_w1", original: "Μένω", transliteration: "Menō", strongs: "G3306", languageTag: "Greek", meaningEN: "To abide, dwell, remain at home in", meaningES: "Permanecer, habitar, hacer morada en", insightEN: "John uses menō over 60 times—Christianity is not visiting God occasionally, but living at home in His love.", insightES: "Juan usa menō más de 60 veces: la fe no es visitar a Dios a ratos, sino hacer morada en Su amor.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "jn_cr1", sourceRef: "Genesis 1:1", targetRef: "John 1:1", themeEN: "John echoes Creation's opening to unveil the Eternal Word", themeES: "Juan hace eco de la Creación para revelar al Verbo Eterno")
            ],
            mapStops: [
                CharacterMapStop(id: "jn_m1", order: 1, nameEN: "Ephesus", nameES: "Éfeso", region: "Asia Minor", latitude: 37.9411, longitude: 27.3420, scriptureRef: "Revelation 2:1", eventEN: "Shepherded the churches of Asia and cared for Mary, mother of Jesus.", eventES: "Pastoreó las iglesias de Asia y cuidó a María, madre de Jesús."),
                CharacterMapStop(id: "jn_m2", order: 2, nameEN: "Island of Patmos", nameES: "Isla de Patmos", region: "Aegean Sea, Greece", latitude: 37.3089, longitude: 26.5472, scriptureRef: "Revelation 1:9", eventEN: "Island of exile where John beheld the Revelation of Jesus Christ.", eventES: "Isla del exilio donde Juan recibió el Apocalipsis de Jesucristo.")
            ]
        ),

        // 15. JOSHUA
        BibleCharacterProfile(
            id: "joshua",
            nameEN: "Joshua",
            nameES: "Josué",
            titleEN: "Courageous Commander of the Promised Land",
            titleES: "Valiente Comandante de la Tierra Prometida",
            category: .kingsLeaders,
            testament: "OT",
            eraEN: "c. 1406–1375 BC · Conquest",
            eraES: "c. 1406–1375 a.C. · Conquista",
            photo: "canyon",
            icon: "shield.fill",
            originalName: "יְהוֹשֻׁעַ",
            transliteration: "Yehoshua",
            strongs: "H3091",
            nameMeaningEN: "YHWH Is Salvation (Hebrew form of Jesus)",
            nameMeaningES: "Jehová Es Salvación (forma hebrea de Jesús)",
            authoredBooksEN: "Book of Joshua",
            authoredBooksES: "Libro de Josué",
            keyVerseRef: "Joshua 1:9",
            keyVerseTextEN: "Be strong and of a good courage; be not afraid, neither be thou dismayed: for the LORD thy God is with thee whithersoever thou goest.",
            keyVerseTextES: "Esfuérzate y sé valiente; no temas ni desmayes, porque Jehová tu Dios estará contigo en dondequiera que vayas.",
            walkWithFatherEN: "Long before commanding armies, Joshua lingered quietly inside Moses's Tent of Meeting. Because he first learned to be a faithful servant and worshiper, God entrusted him to lead Israel across the Jordan and declare: 'As for me and my house, we will serve the LORD.'",
            walkWithFatherES: "Mucho antes de liderar ejércitos, Josué permanecía quieto en el tabernáculo de reunión. Por haber sido primero un siervo fiel y adorador, Dios le confió cruzar el Jordán y declarar: 'Yo y mi casa serviremos a Jehová'.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Strong & Courageous in the Word", titleES: "Esforzado y Valiente en la Palabra", scriptureRef: "Joshua 1:8", focusEN: "Courage grows out of meditating day and night on God's Word.", focusES: "La valentía nace de meditar día y noche en la Palabra de Dios.", reflectionEN: "What promise from God replaces fear in your current assignment?", reflectionES: "¿Qué promesa de Dios reemplaza hoy el temor en tu asignación?"),
                CharacterStudyDay(day: 2, titleEN: "Walls Fall to Worship & Obedience", titleES: "Los Muros Caen ante la Obediencia", scriptureRef: "Joshua 6:20", focusEN: "Jericho fell not to siege engines, but to quiet, unconventional obedience.", focusES: "Jericó no cayó por armas humanas, sino por obediencia firme y adoración.", reflectionEN: "Where is God asking you to trust His strategy over human logic?", reflectionES: "¿Dónde te pide Dios confiar en Su estrategia por encima de la lógica humana?"),
                CharacterStudyDay(day: 3, titleEN: "As for Me and My House", titleES: "Yo y Mi Casa Serviremos a Jehová", scriptureRef: "Joshua 24:15", focusEN: "Every generation must consciously choose whom it will serve.", focusES: "Cada generación debe decidir conscientemente a quién servirá.", reflectionEN: "What daily habit marks your home as a house serving the Lord?", reflectionES: "¿Qué hábito diario distingue a tu hogar como una casa que sirve al Señor?")
            ],
            achievements: [
                CharacterMilestone(id: "js_a1", titleEN: "Led Israel Across the Jordan Into Inheritance", titleES: "Guió a Israel Cruzando el Jordán hacia su Herencia", detailEN: "Stood with Caleb as a faithful spy and led Israel to inherit God's promises.", detailES: "Se mantuvo fiel con Caleb como espía y condujo a Israel a recibir la tierra prometida.", scriptureRef: "Joshua 21:45")
            ],
            struggles: [
                CharacterMilestone(id: "js_s1", titleEN: "Defeat at Ai & Deception by the Gibeonites", titleES: "Derrota en Hai y Engaño de los Gabaonitas", detailEN: "Learned painfully never to make treaties or enter battles without inquiring of the LORD first.", detailES: "Aprendió que nunca se debe pactar ni pelear sin consultar primero a Jehová.", scriptureRef: "Joshua 9:14")
            ],
            wordStudies: [
                CharacterWordStudy(id: "js_w1", original: "חָזַק", transliteration: "Chazaq", strongs: "H2388", languageTag: "Hebrew", meaningEN: "Be strong, hold fast with resolute grip", meaningES: "Esforzarse, aferrarse con firmeza", insightEN: "God repeats chazaq four times in Joshua 1—strength is anchored in God's Presence, not self-hype.", insightES: "Dios repite chazaq cuatro veces en Josué 1: la fuerza nace de Su presencia, no de autosuficiencia.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "js_cr1", sourceRef: "Joshua 1:5", targetRef: "Hebrews 13:5", themeEN: "I will never leave you nor forsake you", themeES: "No te desampararé ni te dejaré")
            ],
            mapStops: [
                CharacterMapStop(id: "js_m1", order: 1, nameEN: "Jericho & Gilgal", nameES: "Jericó y Gilgal", region: "Jordan Valley", latitude: 31.8667, longitude: 35.4500, scriptureRef: "Joshua 6:20", eventEN: "First stronghold conquered as Israel stepped into Canaan.", eventES: "Primera fortaleza vencida al entrar Israel en Canaán."),
                CharacterMapStop(id: "js_m2", order: 2, nameEN: "Shechem", nameES: "Siquem", region: "Central Hill Country", latitude: 32.2139, longitude: 35.2819, scriptureRef: "Joshua 24:1", eventEN: "Covenant renewal where Joshua declared 'As for me and my house'.", eventES: "Renovación del pacto donde Josué declaró 'Yo y mi casa serviremos a Jehová'.")
            ]
        ),

        // 16. MARY OF NAZARETH
        BibleCharacterProfile(
            id: "mary",
            nameEN: "Mary of Nazareth",
            nameES: "María de Nazaret",
            titleEN: "Surrendered Vessel & Song of the Magnificat",
            titleES: "Vaso Rendido y Cántico del Magnificat",
            category: .gospels,
            testament: "NT",
            eraEN: "c. 18 BC–AD 50 · Nazareth & Jerusalem",
            eraES: "c. 18 a.C.–50 d.C. · Nazaret y Jerusalén",
            photo: "lily",
            icon: "sparkles",
            originalName: "Μαριάμ / מִרְיָם",
            transliteration: "Mariam / Miryam",
            strongs: "G3137",
            nameMeaningEN: "Beloved / Exalted",
            nameMeaningES: "Amada / Exaltada",
            authoredBooksEN: nil,
            authoredBooksES: nil,
            keyVerseRef: "Luke 1:38",
            keyVerseTextEN: "Behold the handmaid of the Lord; be it unto me according to thy word.",
            keyVerseTextES: "He aquí la sierva del Señor; hágase conmigo conforme a tu palabra.",
            walkWithFatherEN: "A young woman in an overlooked village, Mary responded to an impossible angelic announcement with serene, courageous surrender. Treasuring God's words in her heart, she stood faithfully from Bethlehem's manger all the way to Calvary's cross and the Upper Room at Pentecost.",
            walkWithFatherES: "Joven de una aldea humilde, María respondió a un anuncio imposible con rendición serena y valiente. Guardando las palabras de Dios en su corazón, permaneció fiel desde el pesebre en Belén hasta el pie de la cruz y el Aposento Alto en Pentecostés.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Let It Be According to Your Word", titleES: "Hágase Conmigo Conforme a Tu Palabra", scriptureRef: "Luke 1:38", focusEN: "Surrender opens the door for God to do the impossible through ordinary lives.", focusES: "La rendición abre la puerta para que Dios haga lo imposible en vidas sencillas.", reflectionEN: "Where can you echo Mary's courageous 'yes' today?", reflectionES: "¿En qué área puedes repetir hoy el 'sí' valiente de María?"),
                CharacterStudyDay(day: 2, titleEN: "The Song of the Magnificat", titleES: "El Cántico del Magnificat", scriptureRef: "Luke 1:46", focusEN: "Mary's soul overflowed with Scripture, magnifying the Father's mercy to the humble.", focusES: "El alma de María rebosó de Escritura engrandeciendo la misericordia del Padre hacia los humildes.", reflectionEN: "What mercy of God causes your soul to magnify Him today?", reflectionES: "¿Qué misericordia de Dios hace que tu alma lo engrandezca hoy?"),
                CharacterStudyDay(day: 3, titleEN: "Steadfast at the Cross & Upper Room", titleES: "Firme Junto a la Cruz y el Aposento Alto", scriptureRef: "Acts 1:14", focusEN: "Even when Simeon's sword pierced her heart, Mary remained anchored in worship and prayer.", focusES: "Incluso cuando la espada atravesó su alma, María permaneció firme en adoración y oración.", reflectionEN: "How do you keep trusting when God's path includes mystery and pain?", reflectionES: "¿Cómo sigues confiando cuando el camino de Dios atraviesa misterio y dolor?")
            ],
            achievements: [
                CharacterMilestone(id: "ma_a1", titleEN: "Trusted Vessel of the Incarnation", titleES: "Vaso Fiel de la Encarnación", detailEN: "Raised Jesus with quiet faith and stood with the disciples praying in the Upper Room.", detailES: "Crió a Jesús con fe serena y perseveró en oración junto a los discípulos.", scriptureRef: "Luke 2:19")
            ],
            struggles: [
                CharacterMilestone(id: "ma_s1", titleEN: "Social Misunderstanding & Grief at Calvary", titleES: "Incomprensión Social y Dolor en el Calvario", detailEN: "Risked shame in Nazareth, fled to Egypt as a refugee, and watched her Son suffer for the world.", detailES: "Enfrentó incomprensión, huyó a Egipto como refugiada y contempló el sufrimiento de su Hijo.", scriptureRef: "Luke 2:35")
            ],
            wordStudies: [
                CharacterWordStudy(id: "ma_w1", original: "Κεχαριτωμένη", transliteration: "Kecharitōmenē", strongs: "G5487", languageTag: "Greek", meaningEN: "Endowed with overflowing grace", meaningES: "Muy favorecida / Llena de gracia", insightEN: "Gabriel greeted Mary not by earthly status, but by the grace poured freely over her by the Father.", insightES: "Gabriel saludó a María no por mérito humano, sino por la gracia derramada por el Padre.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "ma_cr1", sourceRef: "1 Samuel 2:1", targetRef: "Luke 1:46", themeEN: "Mary's Magnificat echoes Hannah's song of praise", themeES: "El Magnificat de María hace eco del cántico de Ana")
            ],
            mapStops: [
                CharacterMapStop(id: "ma_m1", order: 1, nameEN: "Nazareth", nameES: "Nazaret", region: "Galilee", latitude: 32.7022, longitude: 35.2978, scriptureRef: "Luke 1:26", eventEN: "Village of the Annunciation where Mary said yes to God.", eventES: "Aldea de la Anunciación donde María dijo sí a Dios."),
                CharacterMapStop(id: "ma_m2", order: 2, nameEN: "Ein Karem (Judean Hills)", nameES: "Montañas de Judea", region: "Judea", latitude: 31.7667, longitude: 35.1617, scriptureRef: "Luke 1:39", eventEN: "Where Mary visited Elizabeth and sang the Magnificat.", eventES: "Donde María visitó a Elisabet y entonó el Magnificat.")
            ]
        ),

        // 17. JEREMIAH
        BibleCharacterProfile(
            id: "jeremiah",
            nameEN: "Jeremiah",
            nameES: "Jeremías",
            titleEN: "The Weeping Prophet of the New Covenant",
            titleES: "El Profeta que Llora y Anuncia el Nuevo Pacto",
            category: .prophets,
            testament: "OT",
            eraEN: "c. 627–580 BC · Fall of Jerusalem",
            eraES: "c. 627–580 a.C. · Caída de Jerusalén",
            photo: "valley",
            icon: "drop.fill",
            originalName: "יִרְמְיָהוּ",
            transliteration: "Yirmeyahu",
            strongs: "H3414",
            nameMeaningEN: "YHWH Exalts / Appoints",
            nameMeaningES: "Jehová Levanta / Establece",
            authoredBooksEN: "Jeremiah, Lamentations",
            authoredBooksES: "Jeremías, Lamentaciones",
            keyVerseRef: "Jeremiah 29:11",
            keyVerseTextEN: "For I know the thoughts that I think toward you, saith the LORD, thoughts of peace, and not of evil, to give you an expected end.",
            keyVerseTextES: "Porque yo sé los pensamientos que tengo acerca de vosotros, dice Jehová, pensamientos de paz, y no de mal, para daros el fin que esperáis.",
            walkWithFatherEN: "Known before he was formed in the womb, Jeremiah carried God's Word like fire shut up in his bones—even when thrown into a muddy cistern. Out of Jerusalem's darkest ruins he sang that the Father's mercies are new every morning and foretold the New Covenant written on human hearts.",
            walkWithFatherES: "Conocido antes de ser formado en el vientre, Jeremías llevó la Palabra como fuego encendido en sus huesos, aun arrojado en una cisterna de lodo. En medio de las ruinas cantó que las misericordias del Padre son nuevas cada mañana y anunció el Nuevo Pacto escrito en el corazón.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Known Before the Womb", titleES: "Conocido Antes del Vientre", scriptureRef: "Jeremiah 1:5", focusEN: "Your calling is older than your fears or youth.", focusES: "Tu llamado es más antiguo que tus temores o tu juventud.", reflectionEN: "What fear dissolves when you remember God formed you intentionally?", reflectionES: "¿Qué temor se disuelve al recordar que Dios te formó con propósito?"),
                CharacterStudyDay(day: 2, titleEN: "Fire in the Bones & New Mercies", titleES: "Fuego en los Huesos y Nuevas Misericordias", scriptureRef: "Lamentations 3:22", focusEN: "Honest lament and radiant hope live side by side in God's presence.", focusES: "El lamento honesto y la esperanza radiante conviven en la presencia de Dios.", reflectionEN: "What new mercy of God can you name this very morning?", reflectionES: "¿Qué nueva misericordia de Dios puedes agradecer hoy mismo?"),
                CharacterStudyDay(day: 3, titleEN: "The New Covenant Written on Hearts", titleES: "El Nuevo Pacto Escrito en el Corazón", scriptureRef: "Jeremiah 31:33", focusEN: "God promised not cold stone tablets, but transformed hearts knowing Him personally.", focusES: "Dios prometió no tablas frías de piedra, sino corazones transformados que lo conocen personalmente.", reflectionEN: "How does the Spirit make God's Word come alive inside you?", reflectionES: "¿Cómo hace el Espíritu que la Palabra cobre vida dentro de ti?")
            ],
            achievements: [
                CharacterMilestone(id: "je_a1", titleEN: "Prophesied the New Covenant & Authored Lamentations", titleES: "Profetizó el Nuevo Pacto y Escribió Lamentaciones", detailEN: "Quoted in Hebrews 8 as the heart of Jesus's New Covenant.", detailES: "Citado en Hebreos 8 como el corazón del Nuevo Pacto en Jesús.", scriptureRef: "Jeremiah 31:31")
            ],
            struggles: [
                CharacterMilestone(id: "je_s1", titleEN: "Deep Loneliness, Mockery & Muddy Cistern", titleES: "Soledad Profunda, Burlas y Cisterna de Lodo", detailEN: "Wept honestly before God over rejection yet refused to abandon truth.", detailES: "Lloró con honestidad delante de Dios por el rechazo, pero jamás abandonó la verdad.", scriptureRef: "Jeremiah 38:6")
            ],
            wordStudies: [
                CharacterWordStudy(id: "je_w1", original: "בְּרִית חֲדָשָׁה", transliteration: "Berit Chadashah", strongs: "H1285", languageTag: "Hebrew", meaningEN: "New Covenant", meaningES: "Nuevo Pacto", insightEN: "The exact phrase Jesus lifted up at the Last Supper when holding the cup.", insightES: "La frase exacta que Jesús levantó en la Última Cena al sostener la copa.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "je_cr1", sourceRef: "Jeremiah 31:31", targetRef: "Hebrews 8:8", themeEN: "Jesus inaugurates the New Covenant Jeremiah foretold", themeES: "Jesús inaugura el Nuevo Pacto anunciado por Jeremías")
            ],
            mapStops: [
                CharacterMapStop(id: "je_m1", order: 1, nameEN: "Anathoth", nameES: "Anatot", region: "Benjamin", latitude: 31.8150, longitude: 35.2630, scriptureRef: "Jeremiah 1:1", eventEN: "Priestly hometown north of Jerusalem where Jeremiah was called.", eventES: "Aldea sacerdotal al norte de Jerusalén donde Jeremías fue llamado."),
                CharacterMapStop(id: "je_m2", order: 2, nameEN: "Jerusalem", nameES: "Jerusalén", region: "Judah", latitude: 31.7767, longitude: 35.2345, scriptureRef: "Jeremiah 38:6", eventEN: "Where he preached faithfully through the Babylonian siege.", eventES: "Donde predicó con fidelidad durante el sitio de Babilonia.")
            ]
        ),

        // 18. NEHEMIAH
        BibleCharacterProfile(
            id: "nehemiah",
            nameEN: "Nehemiah",
            nameES: "Nehemías",
            titleEN: "Cupbearer, Rebuilder & Prayerful Leader",
            titleES: "Copero, Reconstructor y Líder de Oración",
            category: .kingsLeaders,
            testament: "OT",
            eraEN: "c. 445 BC · Post-Exilic Restoration",
            eraES: "c. 445 a.C. · Restauración Post-Exílica",
            photo: "mountains",
            icon: "hammer.fill",
            originalName: "נְחֶמְיָה",
            transliteration: "Nechemyah",
            strongs: "H5166",
            nameMeaningEN: "YHWH Comforts",
            nameMeaningES: "Jehová Consuela",
            authoredBooksEN: "Book of Nehemiah",
            authoredBooksES: "Libro de Nehemías",
            keyVerseRef: "Nehemiah 8:10",
            keyVerseTextEN: "Neither be ye sorry; for the joy of the LORD is your strength.",
            keyVerseTextES: "No os entristezcáis, porque el gozo de Jehová es vuestra fuerza.",
            walkWithFatherEN: "Moved to tears by Jerusalem's broken walls, Nehemiah combined arrow-prayers with strategic action. Refusing distractions from critics ('I am doing a great work and cannot come down'), he led families shoulder-to-shoulder to rebuild the city walls in just fifty-two days.",
            walkWithFatherES: "Conmovido hasta las lágrimas por los muros caídos de Jerusalén, Nehemías unió oración instantánea con acción estratégica. Sin distraerse con críticos ('Hago una gran obra y no puedo descender'), levantó los muros en solo cincuenta y dos días.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Weeping & Praying Before Building", titleES: "Llorar y Orar Antes de Edificar", scriptureRef: "Nehemiah 1:4", focusEN: "Kingdom rebuilding starts with a burdened heart bent in prayer.", focusES: "Toda reconstrucción del Reino comienza con un corazón quebrantado en oración.", reflectionEN: "What broken wall in your family or community is God stirring you to pray over?", reflectionES: "¿Qué muro caído en tu familia o comunidad te mueve Dios a cubrir en oración?"),
                CharacterStudyDay(day: 2, titleEN: "Trowel in One Hand, Sword in the Other", titleES: "Herramienta en Una Mano, Espada en la Otra", scriptureRef: "Nehemiah 6:3", focusEN: "Stay focused on your God-given work when opposition tries to pull you into endless debates.", focusES: "Permanece enfocado en la obra asignada por Dios cuando la oposición busca distraerte.", reflectionEN: "What distraction do you need to tell 'I cannot come down' today?", reflectionES: "¿A qué distracción necesitas decirle hoy 'No puedo descender'?"),
                CharacterStudyDay(day: 3, titleEN: "The Joy of the LORD Is Your Strength", titleES: "El Gozo de Jehová Es Vuestra Fuerza", scriptureRef: "Nehemiah 8:10", focusEN: "True revival restores not just walls, but Scripture, worship, and contagious joy.", focusES: "El verdadero avivamiento no solo levanta muros: restaura la Escritura, la adoración y el gozo.", reflectionEN: "How does God's joy renew your energy for serving others?", reflectionES: "¿Cómo renueva el gozo de Dios tus fuerzas para servir?")
            ],
            achievements: [
                CharacterMilestone(id: "ne_a1", titleEN: "Rebuilt Jerusalem's Walls in 52 Days", titleES: "Reconstruyó los Muros de Jerusalén en 52 Días", detailEN: "Restored civic security, economic justice, and public Scripture renewal.", detailES: "Restauró la seguridad de la ciudad, la justicia social y el avivamiento bíblico.", scriptureRef: "Nehemiah 6:15")
            ],
            struggles: [
                CharacterMilestone(id: "ne_s1", titleEN: "Relentless Mockery & Plots by Sanballat and Tobiah", titleES: "Burlas y Conspiraciones de Sanbalat y Tobías", detailEN: "Faced intimidation, slander, and internal discouragement with prayer and vigilance.", detailES: "Enfrentó intimidación, calumnias y desánimo interno con oración y vigilancia.", scriptureRef: "Nehemiah 4:9")
            ],
            wordStudies: [
                CharacterWordStudy(id: "ne_w1", original: "מָעוֹז", transliteration: "Ma'oz", strongs: "H4581", languageTag: "Hebrew", meaningEN: "Stronghold, mountain fortress", meaningES: "Fortaleza, refugio inexpugnable", insightEN: "The joy of the LORD is literally our fortress—stronger than any stone wall.", insightES: "El gozo de Jehová es literalmente nuestra fortaleza: más firme que cualquier muralla de piedra.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "ne_cr1", sourceRef: "Nehemiah 8:10", targetRef: "Philippians 4:4", themeEN: "Rejoicing in the Lord anchors spiritual strength", themeES: "Regocijarse en el Señor sostiene la fortaleza espiritual")
            ],
            mapStops: [
                CharacterMapStop(id: "ne_m1", order: 1, nameEN: "Susa Palace", nameES: "Palacio de Susa", region: "Persia", latitude: 32.1892, longitude: 48.2436, scriptureRef: "Nehemiah 2:1", eventEN: "Where cupbearer Nehemiah prayed silently before asking the king for permission.", eventES: "Donde el copero Nehemías oró en silencio antes de hablar con el rey."),
                CharacterMapStop(id: "ne_m2", order: 2, nameEN: "Water Gate, Jerusalem", nameES: "Puerta de las Aguas, Jerusalén", region: "Judah", latitude: 31.7734, longitude: 35.2360, scriptureRef: "Nehemiah 8:1", eventEN: "Where Israel gathered to hear Ezra read the Word and celebrate in joy.", eventES: "Donde Israel se reunió a escuchar la Palabra y celebrar con gozo.")
            ]
        ),

        // 19. LUKE THE PHYSICIAN
        BibleCharacterProfile(
            id: "luke",
            nameEN: "Luke the Physician",
            nameES: "Lucas el Médico Amado",
            titleEN: "Historian of Grace & Companion of Paul",
            titleES: "Historiador de la Gracia y Compañero de Pablo",
            category: .apostlesAuthors,
            testament: "NT",
            eraEN: "c. AD 10–84 · Antioch, Greece & Rome",
            eraES: "c. 10–84 d.C. · Antioquía, Grecia y Roma",
            photo: "scripture",
            icon: "book.closed.fill",
            originalName: "Λουκᾶς",
            transliteration: "Loukas",
            strongs: "G3065",
            nameMeaningEN: "Light-Giving",
            nameMeaningES: "Portador de Luz",
            authoredBooksEN: "Gospel of Luke, Acts of the Apostles (over 25% of the NT!)",
            authoredBooksES: "Evangelio de Lucas, Hechos de los Apóstoles (¡más del 25% del NT!)",
            keyVerseRef: "Luke 19:10",
            keyVerseTextEN: "For the Son of man is come to seek and to save that which was lost.",
            keyVerseTextES: "Porque el Hijo del Hombre vino a buscar y a salvar lo que se había perdido.",
            walkWithFatherEN: "The only Gentile author in the New Testament, Luke used a physician's careful eye and compassionate heart to interview eyewitnesses—preserving the Good Samaritan, the Prodigal Son, and the birth of the global Spirit-filled church in Acts.",
            walkWithFatherES: "Único autor gentil del Nuevo Testamento, Lucas unió la precisión de un médico con un corazón compasivo para entrevistar testigos oculares, preservando al Buen Samaritano, al Hijo Pródigo y el nacimiento de la iglesia llena del Espíritu en Hechos.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Careful Research for Certain Faith", titleES: "Investigación Fiel para una Fe Segura", scriptureRef: "Luke 1:4", focusEN: "Christian faith isn't blind myth—it rests on verified historical eyewitness testimony.", focusES: "La fe cristiana no es un mito ciego: descansa en testimonio histórico comprobado.", reflectionEN: "How does Scripture's historical accuracy strengthen your confidence in Jesus?", reflectionES: "¿Cómo fortalece tu confianza en Jesús la exactitud histórica de la Escritura?"),
                CharacterStudyDay(day: 2, titleEN: "The Heart of the Seeking Father", titleES: "El Corazón del Padre que Busca", scriptureRef: "Luke 15:20", focusEN: "Only Luke preserved the running Father welcoming the prodigal home with embrace and feast.", focusES: "Solo Lucas preservó al Padre que corre a abrazar al hijo pródigo con fiesta y gracia.", reflectionEN: "How does knowing the Father runs toward you change your view of prayer?", reflectionES: "¿Cómo cambia tu oración el saber que el Padre corre hacia ti?"),
                CharacterStudyDay(day: 3, titleEN: "Faithful Friend Until the End", titleES: "Amigo Fiel Hasta el Final", scriptureRef: "2 Timothy 4:11", focusEN: "When others deserted imprisoned Paul, 'Only Luke is with me'—quiet loyalty changes history.", focusES: "Cuando otros abandonaron a Pablo en prisión, 'Solo Lucas está conmigo': la lealtad silenciosa transforma la historia.", reflectionEN: "Who can you stand faithfully beside this week?", reflectionES: "¿Al lado de quién puedes permanecer fiel esta semana?")
            ],
            achievements: [
                CharacterMilestone(id: "lu_a1", titleEN: "Authored Luke & Acts — Largest Volume of the NT", titleES: "Escribió Lucas y Hechos — Mayor Volumen del NT", detailEN: "Wrote more words of the New Testament than any other single human author.", detailES: "Escribió más palabras del Nuevo Testamento que cualquier otro autor humano.", scriptureRef: "Acts 1:1")
            ],
            struggles: [
                CharacterMilestone(id: "lu_s1", titleEN: "Shared Paul's Shipwrecks & Roman Imprisonment", titleES: "Compartió los Naufragios y Prisiones de Pablo", detailEN: "Endured perilous sea voyages and stayed beside Paul during his final Roman captivity.", detailES: "Enfrentó peligrosos viajes por mar y acompañó a Pablo hasta su prisión final en Roma.", scriptureRef: "Acts 27:20")
            ],
            wordStudies: [
                CharacterWordStudy(id: "lu_w1", original: "Σπλαγχνίζομαι", transliteration: "Splagchnizomai", strongs: "G4697", languageTag: "Greek", meaningEN: "Deep gut-level compassion moved to action", meaningES: "Compasión entrañable movida a la acción", insightEN: "Luke uses this vivid medical-toned verb for the Father running to the prodigal and the Good Samaritan.", insightES: "Lucas usa este verbo entrañable para el Padre del hijo pródigo y el Buen Samaritano.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "lu_cr1", sourceRef: "Luke 19:10", targetRef: "Ezekiel 34:16", themeEN: "The Shepherd-God Himself seeks the lost sheep", themeES: "El Dios Pastor busca personalmente a la oveja perdida")
            ],
            mapStops: [
                CharacterMapStop(id: "lu_m1", order: 1, nameEN: "Troas & Philippi", nameES: "Troas y Filipos", region: "Greece / Turkey", latitude: 41.0131, longitude: 24.2869, scriptureRef: "Acts 16:10", eventEN: "Where Luke joined Paul's team ('we') carrying the Gospel into Europe.", eventES: "Donde Lucas se unió a Pablo llevando el Evangelio hacia Europa."),
                CharacterMapStop(id: "lu_m2", order: 2, nameEN: "Rome", nameES: "Roma", region: "Italy", latitude: 41.9028, longitude: 12.4964, scriptureRef: "2 Timothy 4:11", eventEN: "Remained loyally with Paul through prison and wrote Acts.", eventES: "Permaneció fiel junto a Pablo en prisión y culminó Hechos.")
            ]
        ),

        // 20. JONAH
        BibleCharacterProfile(
            id: "jonah",
            nameEN: "Jonah",
            nameES: "Jonás",
            titleEN: "The Reluctant Prophet & God's Relentless Mercy",
            titleES: "El Profeta Reluctante y la Misericordia Inagotable",
            category: .prophets,
            testament: "OT",
            eraEN: "c. 785–760 BC · Israel & Nineveh",
            eraES: "c. 785–760 a.C. · Israel y Nínive",
            photo: "ocean",
            icon: "water.waves",
            originalName: "יוֹנָה",
            transliteration: "Yonah",
            strongs: "H3124",
            nameMeaningEN: "Dove",
            nameMeaningES: "Paloma",
            authoredBooksEN: "Book of Jonah",
            authoredBooksES: "Libro de Jonás",
            keyVerseRef: "Jonah 4:2",
            keyVerseTextEN: "For I knew that thou art a gracious God, and merciful, slow to anger, and of great kindness.",
            keyVerseTextES: "Porque sabía yo que tú eres Dios clemente y piadoso, tardo en enojarte, y de grande misericordia.",
            walkWithFatherEN: "Jonah ran the exact opposite direction from God's assignment because he feared God would forgive Israel's enemies. Through a storm, a great fish, and a vine, the Father patiently exposed Jonah's narrow heart—inviting us to love the people God loves.",
            walkWithFatherES: "Jonás huyó en dirección opuesta al llamado porque temía que Dios perdonara a los enemigos de Israel. A través de la tormenta, el gran pez y una calabacera, el Padre expuso con paciencia el corazón estrecho de Jonás, invitándonos a amar como Él ama.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Running From Calling Into the Storm", titleES: "Huyendo del Llamado Hacia la Tormenta", scriptureRef: "Jonah 1:3", focusEN: "Fleeing God's presence always takes us 'down'—yet God's mercy pursues us even in the deep.", focusES: "Huir de la presencia de Dios siempre nos lleva hacia abajo, pero Su misericordia nos persigue hasta lo profundo.", reflectionEN: "What assignment have you been avoiding out of comfort or prejudice?", reflectionES: "¿Qué llamado has evitado por comodidad o prejuicio?"),
                CharacterStudyDay(day: 2, titleEN: "Salvation Belongs to the LORD", titleES: "La Salvación Es de Jehová", scriptureRef: "Jonah 2:9", focusEN: "In the belly of the fish, surrender turns judgment into rescue.", focusES: "En el vientre del pez, la rendición transforma la disciplina en rescate.", reflectionEN: "How has God used a tough detour to bring your heart back to prayer?", reflectionES: "¿Cómo ha usado Dios un desvío difícil para devolverte a la oración?"),
                CharacterStudyDay(day: 3, titleEN: "Sharing the Father's Compassion", titleES: "Compartiendo la Compasión del Padre", scriptureRef: "Jonah 4:11", focusEN: "God's final question invites us to care more about souls than our own comfort.", focusES: "La pregunta final de Dios nos invita a amar a las almas más que nuestra propia comodidad.", reflectionEN: "Who is hard for you to pray for—and how can you bless them today?", reflectionES: "¿Por quién te cuesta orar y cómo puedes bendecirlo hoy?")
            ],
            achievements: [
                CharacterMilestone(id: "jh_a1", titleEN: "Preached Nineveh's Great Revival", titleES: "Predicó el Gran Avivamiento de Nínive", detailEN: "An entire pagan metropolis repented from king to citizen at a five-word Hebrew sermon.", detailES: "Una metrópoli pagana entera se arrepintió desde el rey hasta el pueblo.", scriptureRef: "Jonah 3:5")
            ],
            struggles: [
                CharacterMilestone(id: "jh_s1", titleEN: "Disobedience & Anger Over God's Mercy", titleES: "Desobediencia y Enojo ante la Misericordia de Dios", detailEN: "Resented God's grace toward outsiders until God confronted him under the withered vine.", detailES: "Se molestó por la gracia de Dios hacia extranjeros hasta que Dios lo confrontó bajo la calabacera.", scriptureRef: "Jonah 4:1")
            ],
            wordStudies: [
                CharacterWordStudy(id: "jh_w1", original: "רַחוּם וְחַנּוּן", transliteration: "Rachum we-Channun", strongs: "H7349", languageTag: "Hebrew", meaningEN: "Womb-tender compassion & gracious mercy", meaningES: "Compasión entrañable y gracia clemente", insightEN: "Jonah quoted Exodus 34:6 back to God—proving God's mercy is His unchanging nature.", insightES: "Jonás citó Éxodo 34:6 a Dios mismo: la misericordia es la naturaleza inmutable del Padre.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "jh_cr1", sourceRef: "Jonah 1:17", targetRef: "Matthew 12:40", themeEN: "Jesus points to Jonah's three days as the sign of His Resurrection", themeES: "Jesús señala los tres días de Jonás como señal de Su Resurrección")
            ],
            mapStops: [
                CharacterMapStop(id: "jh_m1", order: 1, nameEN: "Joppa (Jaffa Port)", nameES: "Puerto de Jope", region: "Mediterranean Coast", latitude: 32.0543, longitude: 34.7516, scriptureRef: "Jonah 1:3", eventEN: "Port where Jonah boarded a ship fleeing toward Tarshish.", eventES: "Puerto donde Jonás embarcó huyendo hacia Tarsis."),
                CharacterMapStop(id: "jh_m2", order: 2, nameEN: "Nineveh", nameES: "Nínive", region: "Assyria (Mosul, Iraq)", latitude: 36.3594, longitude: 43.1528, scriptureRef: "Jonah 3:3", eventEN: "Assyrian capital transformed by fasting and repentance.", eventES: "Capital asiria transformada por el ayuno y el arrepentimiento.")
            ]
        ),

        // 21. DEBORAH
        BibleCharacterProfile(
            id: "deborah",
            nameEN: "Deborah",
            nameES: "Débora",
            titleEN: "Prophetess, Judge & Mother in Israel",
            titleES: "Profetisa, Jueza y Madre en Israel",
            category: .kingsLeaders,
            testament: "OT",
            eraEN: "c. 1209–1169 BC · Era of the Judges",
            eraES: "c. 1209–1169 a.C. · Era de los Jueces",
            photo: "sunrise",
            icon: "sun.max.fill",
            originalName: "דְּבוֹרָה",
            transliteration: "Devorah",
            strongs: "H1683",
            nameMeaningEN: "Honeybee (Industrious & Orderly)",
            nameMeaningES: "Abeja (Diligente y Sabia)",
            authoredBooksEN: "Song of Deborah (Judges 5)",
            authoredBooksES: "Cántico de Débora (Jueces 5)",
            keyVerseRef: "Judges 5:7",
            keyVerseTextEN: "The inhabitants of the villages ceased, they ceased in Israel, until that I Deborah arose, that I arose a mother in Israel.",
            keyVerseTextES: "Las aldeas quedaron abandonadas en Israel, habían decaído, hasta que yo Débora me levanté, me levanté como madre en Israel.",
            walkWithFatherEN: "In a chaotic era of fear and compromise, Deborah sat beneath a palm tree listening to God and dispensing wise justice. When Israel's general hesitated, she walked right beside him in fearless faith—and gave every ounce of glory to the Lord in song.",
            walkWithFatherES: "En una época caótica de temor, Débora se sentaba bajo una palmera escuchando a Dios e impartiendo justicia sabia. Cuando el general dudó, ella caminó a su lado con fe valiente y dio toda la gloria al Señor en su cántico.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Wisdom Under the Palm Tree", titleES: "Sabiduría Bajo la Palmera", scriptureRef: "Judges 4:4", focusEN: "Godly leadership combines prophetic clarity with accessible compassion.", focusES: "El liderazgo de Dios une claridad profética con compasión cercana.", reflectionEN: "How can your steady presence bring peace to an anxious room today?", reflectionES: "¿Cómo puede tu presencia serena traer paz a un ambiente ansioso hoy?"),
                CharacterStudyDay(day: 2, titleEN: "Calling Others Into Courage", titleES: "Llamando a Otros a la Valentía", scriptureRef: "Judges 4:14", focusEN: "Great leaders don't hoard the spotlight—they empower fearful people to step into God's victory.", focusES: "Los grandes líderes no acaparan el escenario: levantan a otros para caminar en la victoria de Dios.", reflectionEN: "Who needs your encouraging voice to step out in faith this week?", reflectionES: "¿Quién necesita tu voz de aliento esta semana para dar un paso de fe?")
            ],
            achievements: [
                CharacterMilestone(id: "de_a1", titleEN: "Delivered Israel & Ushered in 40 Years of Peace", titleES: "Libertó a Israel y Trajo 40 Años de Paz", detailEN: "Led Israel to victory over Sisera's 900 iron chariots and composed Judges 5.", detailES: "Condujo a Israel a la victoria sobre los 900 carros de hierro de Sísara y compuso Jueces 5.", scriptureRef: "Judges 5:31")
            ],
            struggles: [
                CharacterMilestone(id: "de_s1", titleEN: "Leading Amid National Fear & Divided Tribes", titleES: "Liderar en Medio de Temor Nacional y Tribus Divididas", detailEN: "Stepped up boldly even when several tribes stayed home on the sidelines.", detailES: "Se levantó con valentía aun cuando varias tribus prefirieron quedarse mirando.", scriptureRef: "Judges 5:16")
            ],
            wordStudies: [
                CharacterWordStudy(id: "de_w1", original: "שָׁפַט", transliteration: "Shaphat", strongs: "H8199", languageTag: "Hebrew", meaningEN: "To judge, govern, vindicate, and restore justice", meaningES: "Juzgar, gobernar y restaurar justicia", insightEN: "Biblical judging wasn't harsh criticism—it was rescuing the oppressed and restoring God's shalom.", insightES: "Juzgar bíblicamente no era criticar: era rescatar al oprimido y restaurar el shalom de Dios.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "de_cr1", sourceRef: "Judges 4:14", targetRef: "Hebrews 11:32", themeEN: "Faith remembered among the heroes who routed foreign armies", themeES: "Fe recordada entre los héroes que vencieron ejércitos extranjeros")
            ],
            mapStops: [
                CharacterMapStop(id: "de_m1", order: 1, nameEN: "Mount Tabor & Kishon Brook", nameES: "Monte Tabor y Arroyo Cisón", region: "Jezreel Valley", latitude: 32.6870, longitude: 35.3905, scriptureRef: "Judges 4:14", eventEN: "Battleground where God sent a storm that immobilized Sisera's chariots.", eventES: "Campo de batalla donde Dios envió tormenta e inmovilizó los carros de Sísara.")
            ]
        ),

        // 22. CAUTIONARY: PHARAOH OF THE EXODUS
        BibleCharacterProfile(
            id: "pharaoh",
            nameEN: "Pharaoh of the Exodus",
            nameES: "Faraón del Éxodo",
            titleEN: "Cautionary Study · The Cost of a Hardened Heart",
            titleES: "Estudio de Advertencia · El Costo de un Corazón Endurecido",
            category: .cautionary,
            testament: "OT",
            eraEN: "c. 1446 BC · Egypt",
            eraES: "c. 1446 a.C. · Egipto",
            photo: "desert",
            icon: "exclamationmark.triangle.fill",
            originalName: "פַּרְעֹה",
            transliteration: "Par'oh",
            strongs: "H6547",
            nameMeaningEN: "Great House (Symbol of Self-Exalting Power)",
            nameMeaningES: "Casa Grande (Símbolo de Orgullo Autosuficiente)",
            authoredBooksEN: nil,
            authoredBooksES: nil,
            keyVerseRef: "Exodus 5:2",
            keyVerseTextEN: "And Pharaoh said, Who is the LORD, that I should obey his voice to let Israel go? I know not the LORD.",
            keyVerseTextES: "Y Faraón respondió: ¿Quién es Jehová, para que yo oiga su voz y deje ir a Israel? Yo no conozco a Jehová.",
            walkWithFatherEN: "Scripture preserves cautionary figures like Pharaoh so we guard our own hearts. Ten unmistakable displays of God's power gave Pharaoh repeated chances to humble himself—yet each time relief arrived, pride snapped his heart shut again. True freedom starts the moment we stop saying 'Who is the LORD?' and whisper 'Speak, Lord.'",
            walkWithFatherES: "La Escritura preserva personajes de advertencia como Faraón para guardar nuestro corazón. Diez señales innegables le ofrecieron oportunidades para humillarse, pero cada vez que llegaba el alivio su orgullo endurecía su corazón otra vez. La verdadera libertad comienza cuando dejamos de decir '¿Quién es Jehová?' y respondemos 'Habla, Señor'.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "The Pride of 'Who Is the LORD?'", titleES: "El Orgullo de '¿Quién Es Jehová?'", scriptureRef: "Exodus 5:2", focusEN: "Pride mistakes temporary power for ultimate control.", focusES: "El orgullo confunde poder temporal con control absoluto.", reflectionEN: "Where do you resist God's gentle correction to protect your ego?", reflectionES: "¿En qué área resistes la corrección suave de Dios por proteger tu ego?"),
                CharacterStudyDay(day: 2, titleEN: "Temporary Remorse vs. True Repentance", titleES: "Remordimiento Temporal vs. Arrepentimiento Real", scriptureRef: "Exodus 9:34", focusEN: "Pharaoh wanted the consequences removed without surrendering his throne.", focusES: "Faraón quería quitar las consecuencias sin entregar su trono.", reflectionEN: "How do you keep a soft, teachable heart when God convicts you?", reflectionES: "¿Cómo mantienes un corazón blando y enseñable cuando Dios te habla?")
            ],
            achievements: [
                CharacterMilestone(id: "ph_a1", titleEN: "Unintended Witness to God's Supremacy", titleES: "Testigo Involuntario de la Supremacía de Dios", detailEN: "Even his stubborn resistance magnified God's delivering power across all nations.", detailES: "Incluso su resistencia magnificó el poder libertador de Dios entre todas las naciones.", scriptureRef: "Exodus 9:16")
            ],
            struggles: [
                CharacterMilestone(id: "ph_s1", titleEN: "Repeated Self-Hardening & Ruin at the Red Sea", titleES: "Endurecimiento Repetido y Ruina en el Mar Rojo", detailEN: "Ignored his own advisors' pleas and chased Israel straight into destruction.", detailES: "Ignoró el consejo de sus propios oficiales y persiguió a Israel hacia su propia ruina.", scriptureRef: "Exodus 14:28")
            ],
            wordStudies: [
                CharacterWordStudy(id: "ph_w1", original: "כָּבֵד", transliteration: "Kaved", strongs: "H3513", languageTag: "Hebrew", meaningEN: "Heavy, dull, unresponsive heart", meaningES: "Corazón pesado, insensible y cerrado", insightEN: "The opposite of a listening heart—repeatedly ignoring God's voice makes the conscience grow heavy.", insightES: "Lo opuesto a un corazón que escucha: ignorar repetidamente la voz de Dios vuelve pesada la conciencia.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "ph_cr1", sourceRef: "Exodus 8:15", targetRef: "Hebrews 3:15", themeEN: "Today, if you hear His voice, do not harden your hearts", themeES: "Si oyereis hoy Su voz, no endurezcáis vuestros corazones")
            ],
            mapStops: [
                CharacterMapStop(id: "ph_m1", order: 1, nameEN: "Pi-Ramesses / Nile Delta", nameES: "Pi-Ramsés / Delta del Nilo", region: "Egypt", latitude: 30.7996, longitude: 31.8325, scriptureRef: "Exodus 7:14", eventEN: "Royal court where Moses confronted Pharaoh across the ten plagues.", eventES: "Corte real donde Moisés confrontó a Faraón durante las diez plagas.")
            ]
        ),

        // 23. CAUTIONARY: KING SAUL
        BibleCharacterProfile(
            id: "saul",
            nameEN: "King Saul",
            nameES: "Rey Saúl",
            titleEN: "Cautionary Study · When Fear of People Replaces Obedience",
            titleES: "Estudio de Advertencia · Cuando el Temor al Hombre Reemplaza la Obediencia",
            category: .cautionary,
            testament: "OT",
            eraEN: "c. 1050–1010 BC · First King of Israel",
            eraES: "c. 1050–1010 a.C. · Primer Rey de Israel",
            photo: "canyon",
            icon: "exclamationmark.shield.fill",
            originalName: "שָׁאוּל",
            transliteration: "Sha'ul",
            strongs: "H7586",
            nameMeaningEN: "Asked For",
            nameMeaningES: "Pedido / Solicitado",
            authoredBooksEN: nil,
            authoredBooksES: nil,
            keyVerseRef: "1 Samuel 15:22",
            keyVerseTextEN: "Behold, to obey is better than sacrifice, and to hearken than the fat of rams.",
            keyVerseTextES: "Ciertamente el obedecer es mejor que los sacrificios, y el prestar atención que la grosura de los carneros.",
            walkWithFatherEN: "Saul started tall, humble, and Spirit-anointed—yet insecurity hollowed him out. More afraid of crowds than attentive to God, he offered impatient sacrifices, blamed others when confronted, and let envy of young David consume his peace. Saul teaches us that starting well isn't enough; we must stay humble and obedient.",
            walkWithFatherES: "Saúl comenzó humilde y ungido por el Espíritu, pero la inseguridad lo fue vaciando por dentro. Más temeroso de la opinión popular que atento a Dios, ofreció sacrificios impacientes, culpó a otros y dejó que los celos hacia David destruyeran su paz.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Obedience Over Performance", titleES: "Obediencia Por Encima de la Apariencia", scriptureRef: "1 Samuel 15:22", focusEN: "Partial obedience wrapped in religious excuses still grieves the Father.", focusES: "La obediencia parcial envuelta en excusas religiosas entristece al Padre.", reflectionEN: "Where are you tempted to care more about people's applause than God's voice?", reflectionES: "¿Dónde te tienta buscar más el aplauso humano que la aprobación de Dios?"),
                CharacterStudyDay(day: 2, titleEN: "Rooting Out Jealousy Early", titleES: "Arrancando los Celos a Tiempo", scriptureRef: "1 Samuel 18:9", focusEN: "Envy turns friends into threats and steals joy from our own calling.", focusES: "La envidia convierte a aliados en amenazas y roba el gozo de nuestro propio llamado.", reflectionEN: "How can celebrating someone else's anointing guard your own peace?", reflectionES: "¿Cómo protege tu paz el celebrar la unción de otra persona?")
            ],
            achievements: [
                CharacterMilestone(id: "sa_a1", titleEN: "Israel's First Anointed King & Rescuer of Jabesh-Gilead", titleES: "Primer Rey Ungido de Israel", detailEN: "Began his reign with humility, mercy toward critics, and decisive early victory.", detailES: "Comenzó su reinado con humildad, misericordia hacia críticos y victoria inicial.", scriptureRef: "1 Samuel 11:13")
            ],
            struggles: [
                CharacterMilestone(id: "sa_s1", titleEN: "Impatience, Blame-Shifting & Consuming Jealousy", titleES: "Impaciencia, Excusas y Celos Destructivos", detailEN: "Hunted innocent David for years and turned to a medium at Endor in despair.", detailES: "Persiguió injustamente a David por años y acudió a la adivina de Endor en su desesperación.", scriptureRef: "1 Samuel 28:7")
            ],
            wordStudies: [
                CharacterWordStudy(id: "sa_w1", original: "שָׁמַע", transliteration: "Shama", strongs: "H8085", languageTag: "Hebrew", meaningEN: "To listen attentively and obey", meaningES: "Escuchar con atención para obedecer", insightEN: "In Hebrew, truly hearing God and obeying Him are the very same word.", insightES: "En hebreo, escuchar de verdad a Dios y obedecerlo son la misma palabra.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "sa_cr1", sourceRef: "1 Samuel 15:22", targetRef: "Mark 12:33", themeEN: "Wholehearted love and obedience surpass ritual sacrifice", themeES: "El amor y la obediencia superan cualquier sacrificio ritual")
            ],
            mapStops: [
                CharacterMapStop(id: "sa_m1", order: 1, nameEN: "Gibeah of Saul", nameES: "Gabaa de Saúl", region: "Benjamin", latitude: 31.8236, longitude: 35.2314, scriptureRef: "1 Samuel 15:34", eventEN: "Saul's royal fortress overlooking the Judean hills.", eventES: "Fortaleza real de Saúl en las colinas de Benjamín."),
                CharacterMapStop(id: "sa_m2", order: 2, nameEN: "Mount Gilboa", nameES: "Monte Gilboa", region: "Jezreel Valley", latitude: 32.4969, longitude: 35.4170, scriptureRef: "1 Samuel 31:1", eventEN: "Final battle where Saul and Jonathan fell.", eventES: "Batalla final donde cayeron Saúl y Jonatán.")
            ]
        ),

        // 24. CAUTIONARY: JUDAS ISCARIOT
        BibleCharacterProfile(
            id: "judas",
            nameEN: "Judas Iscariot",
            nameES: "Judas Iscariote",
            titleEN: "Cautionary Study · Proximity Without Surrender",
            titleES: "Estudio de Advertencia · Cercanía Sin Rendición",
            category: .cautionary,
            testament: "NT",
            eraEN: "c. AD 30 · Judea & Jerusalem",
            eraES: "c. 30 d.C. · Judea y Jerusalén",
            photo: "chapel",
            icon: "exclamationmark.triangle.fill",
            originalName: "Ἰούδας Ἰσκαριώτης",
            transliteration: "Ioudas Iskariōtēs",
            strongs: "G2455",
            nameMeaningEN: "Praised (tragic irony of unguarded greed)",
            nameMeaningES: "Alabado (trágica ironía de un corazón sin rendir)",
            authoredBooksEN: nil,
            authoredBooksES: nil,
            keyVerseRef: "Matthew 26:15",
            keyVerseTextEN: "What will ye give me, and I will deliver him unto you? And they covenanted with him for thirty pieces of silver.",
            keyVerseTextES: "¿Qué me queréis dar, y yo os lo entregaré? Y ellos le asignaron treinta piezas de plata.",
            walkWithFatherEN: "Judas walked beside Jesus for three years, watched miracles firsthand, and even carried the disciples' money bag—proving you can be close to religious activity while nursing a secret idol. Unlike Peter, whose weeping led him back to Jesus's mercy, Judas let guilt isolate him from grace.",
            walkWithFatherES: "Judas caminó tres años junto a Jesús, vio milagros de cerca y llevó la bolsa del dinero, demostrando que se puede estar cerca de lo sagrado mientras se esconde un ídolo secreto. A diferencia de Pedro, cuyo llanto lo llevó de regreso a la gracia de Jesús, Judas dejó que la culpa lo aislara de la misericordia.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Guarding the Heart From Secret Greed", titleES: "Guardando el Corazón de la Codicia Secreta", scriptureRef: "John 12:6", focusEN: "Small unchecked compromises in the dark slowly erode spiritual devotion.", focusES: "Pequeñas concesiones ocultas van erosionando lentamente la devoción espiritual.", reflectionEN: "What hidden area of your life needs to be brought cleanly into God's light?", reflectionES: "¿Qué área oculta de tu vida necesita salir hoy a la luz de Dios?"),
                CharacterStudyDay(day: 2, titleEN: "Peter's Repentance vs. Judas's Despair", titleES: "El Arrepentimiento de Pedro vs. la Desesperación de Judas", scriptureRef: "2 Corinthians 7:10", focusEN: "Worldly grief runs away from Jesus in shame; godly repentance runs straight back to His mercy.", focusES: "La tristeza del mundo huye de Jesús con vergüenza; el arrepentimiento según Dios corre de vuelta a Su misericordia.", reflectionEN: "Remember today: no failure is beyond the reach of Jesus's forgiving cross.", reflectionES: "Recuerda hoy: ningún fracaso está fuera del alcance perdonador de la cruz de Jesús.")
            ],
            achievements: [
                CharacterMilestone(id: "ju_a1", titleEN: "Sobering Warning That Guards Every Disciple", titleES: "Advertencia Sobria que Guarda a Todo Discípulo", detailEN: "Reminds every believer to examine the heart honestly ('Lord, keep me faithful') rather than trusting outward proximity.", detailES: "Recuerda a todo creyente examinar su corazón con sinceridad y no confiar solo en cercanía externa.", scriptureRef: "1 Corinthians 10:12")
            ],
            struggles: [
                CharacterMilestone(id: "ju_s1", titleEN: "Theft, Betrayal With a Kiss & Hopeless Remorse", titleES: "Robo, Traición con un Beso y Remordimiento Sin Gracia", detailEN: "Traded the priceless Son of God for thirty silver coins and despaired instead of seeking Christ's forgiveness.", detailES: "Cambió al Hijo de Dios por treinta piezas de plata y se desesperó en vez de buscar el perdón de Cristo.", scriptureRef: "Luke 22:48")
            ],
            wordStudies: [
                CharacterWordStudy(id: "ju_w1", original: "Μεταμέλομαι vs. Μετανοέω", transliteration: "Metamelomai vs. Metanoeō", strongs: "G3338", languageTag: "Greek", meaningEN: "Regret/remorse vs. heart-turning repentance", meaningES: "Remordimiento vs. arrepentimiento transformador", insightEN: "Matthew 27:3 uses metamelomai (regret) for Judas, not metanoeō (turning back to God in grace).", insightES: "Mateo 27:3 usa metamelomai (remordimiento) para Judas, no metanoeō (volver el corazón a Dios).")
            ],
            crossReferences: [
                CharacterCrossRef(id: "ju_cr1", sourceRef: "Zechariah 11:12", targetRef: "Matthew 27:9", themeEN: "Thirty pieces of silver cast into the temple", themeES: "Treinta piezas de plata arrojadas en el templo")
            ],
            mapStops: [
                CharacterMapStop(id: "ju_m1", order: 1, nameEN: "Garden of Gethsemane", nameES: "Huerto de Getsemaní", region: "Mount of Olives, Jerusalem", latitude: 31.7794, longitude: 35.2396, scriptureRef: "Matthew 26:49", eventEN: "Olive grove where Judas betrayed Jesus with a kiss.", eventES: "Olivar donde Judas entregó a Jesús con un beso.")
            ]
        ),

        // 25. CAUTIONARY: JEZEBEL
        BibleCharacterProfile(
            id: "jezebel",
            nameEN: "Queen Jezebel",
            nameES: "Reina Jezabel",
            titleEN: "Cautionary Study · Manipulation, Idolatry & Abuse of Power",
            titleES: "Estudio de Advertencia · Manipulación, Idolatría y Abuso de Poder",
            category: .cautionary,
            testament: "OT",
            eraEN: "c. 874–841 BC · Northern Kingdom",
            eraES: "c. 874–841 a.C. · Reino del Norte",
            photo: "candle",
            icon: "flame.circle.fill",
            originalName: "אִיזֶבֶל",
            transliteration: "Izevel",
            strongs: "H348",
            nameMeaningEN: "Where Is the Prince? (Baal devotion)",
            nameMeaningES: "¿Dónde Está el Príncipe? (devoción a Baal)",
            authoredBooksEN: nil,
            authoredBooksES: nil,
            keyVerseRef: "1 Kings 21:25",
            keyVerseTextEN: "There was none like unto Ahab, which did sell himself to work wickedness in the sight of the LORD, whom Jezebel his wife stirred up.",
            keyVerseTextES: "Ninguno hubo como Acab, que se vendió para hacer lo malo ante los ojos de Jehová; porque Jezabel su mujer lo incitaba.",
            walkWithFatherEN: "Jezebel illustrates how power divorced from the fear of God turns into intimidation, slander, and spiritual compromise—silencing prophets and framing innocent Naboth for his vineyard. Her story calls believers to fearless integrity and protection of the vulnerable.",
            walkWithFatherES: "Jezabel ilustra cómo el poder separado del temor de Dios se convierte en intimidación, calumnia y compromiso espiritual, persiguiendo profetas y robando la viña de Nabot. Su historia llama a los creyentes a integridad valiente y defensa del vulnerable.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "Refusing Spiritual Compromise", titleES: "Rechazando el Compromiso Espiritual", scriptureRef: "1 Kings 18:21", focusEN: "Trying to blend worship of God with modern idols always erodes truth.", focusES: "Intentar mezclar la adoración a Dios con ídolos modernos siempre erosiona la verdad.", reflectionEN: "Where is God calling you to clean, undivided loyalty?", reflectionES: "¿En qué área te llama Dios a una lealtad limpia y sin mezclas?"),
                CharacterStudyDay(day: 2, titleEN: "God Defends the Vulnerable", titleES: "Dios Defiende al Inocente", scriptureRef: "1 Kings 21:19", focusEN: "No injustice hidden behind power escapes the Father's eyes.", focusES: "Ninguna injusticia escondida tras el poder escapa a los ojos del Padre.", reflectionEN: "How can you use your voice to protect someone treated unfairly?", reflectionES: "¿Cómo puedes usar tu voz para defender a alguien tratado injustamente?")
            ],
            achievements: [
                CharacterMilestone(id: "jz_a1", titleEN: "Stark Biblical Warning Against Spiritual Manipulation", titleES: "Firme Advertencia Bíblica Contra la Manipulación Espiritual", detailEN: "Cited even in Revelation 2:20 to guard churches against compromising truth for power.", detailES: "Citada hasta en Apocalipsis 2:20 para guardar a las iglesias contra el compromiso espiritual.", scriptureRef: "Revelation 2:20")
            ],
            struggles: [
                CharacterMilestone(id: "jz_s1", titleEN: "Persecuted Prophets & Framed Innocent Naboth", titleES: "Persiguió Profetas e Inculpó al Inocente Nabot", detailEN: "Used false witnesses and royal seals to seize a family's God-given inheritance.", detailES: "Usó testigos falsos y sellos reales para arrebatar la heredad familiar de Nabot.", scriptureRef: "1 Kings 21:10")
            ],
            wordStudies: [
                CharacterWordStudy(id: "jz_w1", original: "נַחֲלָה", transliteration: "Nachalah", strongs: "H5159", languageTag: "Hebrew", meaningEN: "Sacred God-given heritage / inheritance", meaningES: "Herencia sagrada dada por Dios", insightEN: "Naboth refused to trade his God-given heritage for royal silver—a blueprint for spiritual steadfastness.", insightES: "Nabot se negó a vender su herencia dada por Dios: modelo de firmeza espiritual.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "jz_cr1", sourceRef: "1 Kings 18:4", targetRef: "Revelation 2:20", themeEN: "Christ warns Thyatira not to tolerate the spirit of compromise", themeES: "Cristo advierte a Tiatira no tolerar el espíritu de compromiso")
            ],
            mapStops: [
                CharacterMapStop(id: "jz_m1", order: 1, nameEN: "Jezreel", nameES: "Jezreel", region: "Jezreel Valley", latitude: 32.5572, longitude: 35.3278, scriptureRef: "1 Kings 21:1", eventEN: "Royal winter palace overlooking Naboth's vineyard.", eventES: "Palacio real junto a la viña de Nabot.")
            ]
        ),

        // 26. JAMES THE JUST
        BibleCharacterProfile(
            id: "james",
            nameEN: "James the Just",
            nameES: "Santiago el Justo",
            titleEN: "Brother of Jesus & Apostle of Living Faith",
            titleES: "Hermano de Jesús y Apóstol de la Fe Viva",
            category: .apostlesAuthors,
            testament: "NT",
            eraEN: "c. AD 30–62 · Jerusalem Church",
            eraES: "c. 30–62 d.C. · Iglesia de Jerusalén",
            photo: "forest",
            icon: "hands.sparkles.fill",
            originalName: "Ἰάκωβος / יַעֲקֹב",
            transliteration: "Iakōbos / Ya'aqov",
            strongs: "G2385",
            nameMeaningEN: "Supplanter / Follower",
            nameMeaningES: "Seguidor (Jacobo)",
            authoredBooksEN: "Epistle of James",
            authoredBooksES: "Epístola de Santiago",
            keyVerseRef: "James 1:5",
            keyVerseTextEN: "If any of you lack wisdom, let him ask of God, that giveth to all men liberally, and upbraideth not; and it shall be given him.",
            keyVerseTextES: "Y si alguno de vosotros tiene falta de sabiduría, pídala a Dios, el cual da a todos abundantemente y sin reproche, y le será dada.",
            walkWithFatherEN: "Skeptical of his older brother Jesus during His earthly ministry, James was forever transformed when the risen Christ appeared to him personally. Calling himself humbly 'a servant of God and of the Lord Jesus Christ', he shepherded Jerusalem and penned the New Testament's most practical manual of living faith.",
            walkWithFatherES: "Escéptico ante su hermano mayor Jesús durante Su ministerio terrenal, Santiago fue transformado para siempre cuando Cristo resucitado se le apareció personalmente. Llamándose con humildad 'siervo de Dios y del Señor Jesucristo', pastoreó Jerusalén y escribió el manual más práctico de fe viva.",
            studyDays: [
                CharacterStudyDay(day: 1, titleEN: "From Skeptic to Servant of Christ", titleES: "De Escéptico a Siervo de Cristo", scriptureRef: "1 Corinthians 15:7", focusEN: "A personal encounter with the risen Jesus turns family familiarity into humble worship.", focusES: "Un encuentro personal con Jesús resucitado convierte la familiaridad en adoración rendida.", reflectionEN: "How does Jesus's resurrection answer your deepest doubts?", reflectionES: "¿Cómo responde la resurrección de Jesús a tus dudas más profundas?"),
                CharacterStudyDay(day: 2, titleEN: "Faith With Hands & Feet", titleES: "Fe con Manos y Pies", scriptureRef: "James 2:17", focusEN: "Living faith expresses itself through gentle speech, generosity, and caring for the vulnerable.", focusES: "La fe viva se expresa en palabras sabias, generosidad y cuidado del necesitado.", reflectionEN: "What single practical act of love can put your faith into motion today?", reflectionES: "¿Qué acto práctico de amor pondrá hoy tu fe en movimiento?")
            ],
            achievements: [
                CharacterMilestone(id: "ja_a1", titleEN: "Pillar of the Jerusalem Church & Author of James", titleES: "Columna de la Iglesia en Jerusalén y Autor de Santiago", detailEN: "Guided the historic Jerusalem Council in Acts 15 welcoming Gentile believers by grace.", detailES: "Guió el histórico Concilio de Jerusalén en Hechos 15 recibiendo a los gentiles por gracia.", scriptureRef: "Acts 15:13")
            ],
            struggles: [
                CharacterMilestone(id: "ja_s1", titleEN: "Early Unbelief Before the Resurrection", titleES: "Incredulidad Inicial Antes de la Resurrección", detailEN: "Did not believe in Jesus until witnessing His resurrection victory.", detailES: "No creyó en Jesús hasta ser testigo de Su victoria resucitada.", scriptureRef: "John 7:5")
            ],
            wordStudies: [
                CharacterWordStudy(id: "ja_w1", original: "Ὑπομονή", transliteration: "Hypomonē", strongs: "G5281", languageTag: "Greek", meaningEN: "Steadfast endurance under pressure", meaningES: "Paciencia firme y perseverancia bajo prueba", insightEN: "Trials aren't wasted—they forge mature, resilient character that lacks nothing.", insightES: "Las pruebas no se desperdician: forjan un carácter maduro y completo.")
            ],
            crossReferences: [
                CharacterCrossRef(id: "ja_cr1", sourceRef: "James 1:5", targetRef: "Proverbs 2:6", themeEN: "The Lord generously gives wisdom to all who ask", themeES: "El Señor da sabiduría generosamente a quien la pide")
            ],
            mapStops: [
                CharacterMapStop(id: "ja_m1", order: 1, nameEN: "Jerusalem Council", nameES: "Concilio de Jerusalén", region: "Judea", latitude: 31.7767, longitude: 35.2345, scriptureRef: "Acts 15:19", eventEN: "Where James led the early church in unity and grace.", eventES: "Donde Santiago guió a la iglesia primitiva en unidad y gracia.")
            ]
        )
    ]

    // MARK: - Complete 66-Book Bible Authorship Index (Old & New Testaments)

    static let all66BookAuthors: [BibleBookAuthorship] = [
        // Pentateuch (5)
        BibleBookAuthorship(id: "gen", bookNameEN: "Genesis", bookNameES: "Génesis", testament: "OT", authorEN: "Moses", authorES: "Moisés", characterId: "moses", originalLanguage: "Hebrew", era: "c. 1445–1406 BC", themeEN: "Creation, Covenant & Beginnings", themeES: "Creación, Pacto y Comienzos"),
        BibleBookAuthorship(id: "exo", bookNameEN: "Exodus", bookNameES: "Éxodo", testament: "OT", authorEN: "Moses", authorES: "Moisés", characterId: "moses", originalLanguage: "Hebrew", era: "c. 1445–1406 BC", themeEN: "Redemption & God's Presence", themeES: "Redención y Presencia de Dios"),
        BibleBookAuthorship(id: "lev", bookNameEN: "Leviticus", bookNameES: "Levítico", testament: "OT", authorEN: "Moses", authorES: "Moisés", characterId: "moses", originalLanguage: "Hebrew", era: "c. 1445–1406 BC", themeEN: "Holiness & Atonement", themeES: "Santidad y Expiación"),
        BibleBookAuthorship(id: "num", bookNameEN: "Numbers", bookNameES: "Números", testament: "OT", authorEN: "Moses", authorES: "Moisés", characterId: "moses", originalLanguage: "Hebrew", era: "c. 1445–1406 BC", themeEN: "Wilderness Faithfulness", themeES: "Fidelidad en el Desierto"),
        BibleBookAuthorship(id: "deu", bookNameEN: "Deuteronomy", bookNameES: "Deuteronomio", testament: "OT", authorEN: "Moses", authorES: "Moisés", characterId: "moses", originalLanguage: "Hebrew", era: "c. 1406 BC", themeEN: "Wholehearted Covenant Love", themeES: "Amor de Pacto de Todo Corazón"),
        // Historical Books (12)
        BibleBookAuthorship(id: "jos", bookNameEN: "Joshua", bookNameES: "Josué", testament: "OT", authorEN: "Joshua", authorES: "Josué", characterId: "joshua", originalLanguage: "Hebrew", era: "c. 1400–1370 BC", themeEN: "Courage & Promised Inheritance", themeES: "Valentía y Herencia Prometida"),
        BibleBookAuthorship(id: "jdg", bookNameEN: "Judges", bookNameES: "Jueces", testament: "OT", authorEN: "Samuel (traditional)", authorES: "Samuel (tradición)", characterId: "deborah", originalLanguage: "Hebrew", era: "c. 1050–1000 BC", themeEN: "Cycles of Rescue & Need for a King", themeES: "Ciclos de Rescate y Necesidad de un Rey"),
        BibleBookAuthorship(id: "rut", bookNameEN: "Ruth", bookNameES: "Rut", testament: "OT", authorEN: "Samuel (traditional)", authorES: "Samuel (tradición)", characterId: "ruth", originalLanguage: "Hebrew", era: "c. 1010 BC", themeEN: "Kinsman-Redeemer & Loyalty", themeES: "Pariente Redentor y Lealtad"),
        BibleBookAuthorship(id: "1sa", bookNameEN: "1 Samuel", bookNameES: "1 Samuel", testament: "OT", authorEN: "Samuel, Nathan & Gad", authorES: "Samuel, Natán y Gad", characterId: "david", originalLanguage: "Hebrew", era: "c. 930 BC", themeEN: "From Saul's Pride to David's Heart", themeES: "Del Orgullo de Saúl al Corazón de David"),
        BibleBookAuthorship(id: "2sa", bookNameEN: "2 Samuel", bookNameES: "2 Samuel", testament: "OT", authorEN: "Nathan & Gad", authorES: "Natán y Gad", characterId: "david", originalLanguage: "Hebrew", era: "c. 930 BC", themeEN: "King David's Reign & Eternal Covenant", themeES: "Reinado de David y Pacto Eterno"),
        BibleBookAuthorship(id: "1ki", bookNameEN: "1 Kings", bookNameES: "1 Reyes", testament: "OT", authorEN: "Jeremiah (traditional)", authorES: "Jeremías (tradición)", characterId: "solomon", originalLanguage: "Hebrew", era: "c. 560 BC", themeEN: "Solomon's Temple & Elijah's Fire", themeES: "Templo de Salomón y Fuego de Elías"),
        BibleBookAuthorship(id: "2ki", bookNameEN: "2 Kings", bookNameES: "2 Reyes", testament: "OT", authorEN: "Jeremiah (traditional)", authorES: "Jeremías (tradición)", characterId: "elijah", originalLanguage: "Hebrew", era: "c. 560 BC", themeEN: "Prophetic Warnings & Exile", themeES: "Advertencias Proféticas y Exilio"),
        BibleBookAuthorship(id: "1ch", bookNameEN: "1 Chronicles", bookNameES: "1 Crónicas", testament: "OT", authorEN: "Ezra", authorES: "Esdras", characterId: "david", originalLanguage: "Hebrew", era: "c. 450 BC", themeEN: "Davidic Worship & Royal Lineage", themeES: "Adoración Davídica y Linaje Real"),
        BibleBookAuthorship(id: "2ch", bookNameEN: "2 Chronicles", bookNameES: "2 Crónicas", testament: "OT", authorEN: "Ezra", authorES: "Esdras", characterId: "solomon", originalLanguage: "Hebrew", era: "c. 450 BC", themeEN: "Temple Revival & Prayerful Kings", themeES: "Avivamiento del Templo y Reyes de Oración"),
        BibleBookAuthorship(id: "ezr", bookNameEN: "Ezra", bookNameES: "Esdras", testament: "OT", authorEN: "Ezra the Scribe", authorES: "Esdras el Escriba", characterId: "nehemiah", originalLanguage: "Hebrew & Aramaic", era: "c. 440 BC", themeEN: "Rebuilding the Temple & Word", themeES: "Reconstrucción del Templo y la Palabra"),
        BibleBookAuthorship(id: "neh", bookNameEN: "Nehemiah", bookNameES: "Nehemías", testament: "OT", authorEN: "Nehemiah", authorES: "Nehemías", characterId: "nehemiah", originalLanguage: "Hebrew", era: "c. 430 BC", themeEN: "Rebuilding Walls & Covenant Joy", themeES: "Reconstruyendo Muros y Gozo del Pacto"),
        BibleBookAuthorship(id: "est", bookNameEN: "Esther", bookNameES: "Ester", testament: "OT", authorEN: "Mordecai (traditional)", authorES: "Mardoqueo (tradición)", characterId: "esther", originalLanguage: "Hebrew", era: "c. 465 BC", themeEN: "Unseen Providence & Bold Advocacy", themeES: "Providencia Invisible y Valentía"),
        // Wisdom & Poetry (5)
        BibleBookAuthorship(id: "job", bookNameEN: "Job", bookNameES: "Job", testament: "OT", authorEN: "Job / Moses (traditional)", authorES: "Job / Moisés (tradición)", characterId: "moses", originalLanguage: "Hebrew", era: "Patriarchal Era", themeEN: "Trusting God Amid Suffering", themeES: "Confiar en Dios en el Sufrimiento"),
        BibleBookAuthorship(id: "psa", bookNameEN: "Psalms", bookNameES: "Salmos", testament: "OT", authorEN: "King David, Asaph, Sons of Korah, Moses, Solomon", authorES: "Rey David, Asaf, Hijos de Coré, Moisés, Salomón", characterId: "david", originalLanguage: "Hebrew", era: "c. 1410–450 BC", themeEN: "Worship, Lament & Messianic Praise", themeES: "Adoración, Lamento y Alabanza Mesiánica"),
        BibleBookAuthorship(id: "pro", bookNameEN: "Proverbs", bookNameES: "Proverbios", testament: "OT", authorEN: "King Solomon, Agur & Lemuel", authorES: "Rey Salomón, Agur y Lemuel", characterId: "solomon", originalLanguage: "Hebrew", era: "c. 950–700 BC", themeEN: "Daily Wisdom & Fear of the LORD", themeES: "Sabiduría Diaria y Temor de Jehová"),
        BibleBookAuthorship(id: "ecc", bookNameEN: "Ecclesiastes", bookNameES: "Eclesiastés", testament: "OT", authorEN: "King Solomon (Qoheleth)", authorES: "Rey Salomón (El Predicador)", characterId: "solomon", originalLanguage: "Hebrew", era: "c. 935 BC", themeEN: "Meaning Found Only in God", themeES: "Propósito Hallado Solo en Dios"),
        BibleBookAuthorship(id: "sng", bookNameEN: "Song of Solomon", bookNameES: "Cantares", testament: "OT", authorEN: "King Solomon", authorES: "Rey Salomón", characterId: "solomon", originalLanguage: "Hebrew", era: "c. 960 BC", themeEN: "Sacred Covenant Love & Beauty", themeES: "Amor de Pacto y Belleza Sagrada"),
        // Major Prophets (5)
        BibleBookAuthorship(id: "isa", bookNameEN: "Isaiah", bookNameES: "Isaías", testament: "OT", authorEN: "Isaiah son of Amoz", authorES: "Isaías hijo de Amoz", characterId: "isaiah", originalLanguage: "Hebrew", era: "c. 740–681 BC", themeEN: "Holy King & Suffering Messiah", themeES: "Rey Santo y Mesías Sufriente"),
        BibleBookAuthorship(id: "jer", bookNameEN: "Jeremiah", bookNameES: "Jeremías", testament: "OT", authorEN: "Jeremiah (scribed by Baruch)", authorES: "Jeremías (con Baruc)", characterId: "jeremiah", originalLanguage: "Hebrew", era: "c. 627–580 BC", themeEN: "Broken Heart & New Covenant", themeES: "Corazón Quebrantado y Nuevo Pacto"),
        BibleBookAuthorship(id: "lam", bookNameEN: "Lamentations", bookNameES: "Lamentaciones", testament: "OT", authorEN: "Jeremiah", authorES: "Jeremías", characterId: "jeremiah", originalLanguage: "Hebrew", era: "c. 586 BC", themeEN: "Grief & Morning Mercies", themeES: "Lamento y Nuevas Misericordias"),
        BibleBookAuthorship(id: "ezk", bookNameEN: "Ezekiel", bookNameES: "Ezequiel", testament: "OT", authorEN: "Ezekiel the Priest-Prophet", authorES: "Ezequiel el Profeta", characterId: "daniel", originalLanguage: "Hebrew", era: "c. 593–571 BC", themeEN: "Dry Bones Living & New Heart", themeES: "Huesos Secos Vivos y Corazón Nuevo"),
        BibleBookAuthorship(id: "dan", bookNameEN: "Daniel", bookNameES: "Daniel", testament: "OT", authorEN: "Daniel", authorES: "Daniel", characterId: "daniel", originalLanguage: "Hebrew & Aramaic", era: "c. 535 BC", themeEN: "Sovereign Kingdom of the Son of Man", themeES: "Reino Soberano del Hijo del Hombre"),
        // Minor Prophets (12)
        BibleBookAuthorship(id: "hos", bookNameEN: "Hosea", bookNameES: "Oseas", testament: "OT", authorEN: "Hosea", authorES: "Oseas", characterId: nil, originalLanguage: "Hebrew", era: "c. 755–715 BC", themeEN: "Relentless Covenant Love", themeES: "Amor de Pacto Inagotable"),
        BibleBookAuthorship(id: "jol", bookNameEN: "Joel", bookNameES: "Joel", testament: "OT", authorEN: "Joel", authorES: "Joel", characterId: nil, originalLanguage: "Hebrew", era: "c. 835–500 BC", themeEN: "Outpouring of the Holy Spirit", themeES: "Derramamiento del Espíritu Santo"),
        BibleBookAuthorship(id: "amo", bookNameEN: "Amos", bookNameES: "Amós", testament: "OT", authorEN: "Amos the Shepherd", authorES: "Amós el Pastor", characterId: nil, originalLanguage: "Hebrew", era: "c. 760 BC", themeEN: "Justice Rolling Like a River", themeES: "Justicia Corriendo Como Río"),
        BibleBookAuthorship(id: "oba", bookNameEN: "Obadiah", bookNameES: "Abdías", testament: "OT", authorEN: "Obadiah", authorES: "Abdías", characterId: nil, originalLanguage: "Hebrew", era: "c. 586 BC", themeEN: "God's Kingdom Over Pride", themeES: "El Reino de Dios sobre la Soberbia"),
        BibleBookAuthorship(id: "jon", bookNameEN: "Jonah", bookNameES: "Jonás", testament: "OT", authorEN: "Jonah son of Amittai", authorES: "Jonás hijo de Amitai", characterId: "jonah", originalLanguage: "Hebrew", era: "c. 760 BC", themeEN: "Mercy Reaching Every Nation", themeES: "Misericordia para Toda Nación"),
        BibleBookAuthorship(id: "mic", bookNameEN: "Micah", bookNameES: "Miqueas", testament: "OT", authorEN: "Micah of Moresheth", authorES: "Miqueas de Moreset", characterId: nil, originalLanguage: "Hebrew", era: "c. 735–700 BC", themeEN: "Bethlehem's Ruler & Humble Walk", themeES: "Gobernante de Belén y Caminar Humilde"),
        BibleBookAuthorship(id: "nah", bookNameEN: "Nahum", bookNameES: "Nahúm", testament: "OT", authorEN: "Nahum", authorES: "Nahúm", characterId: nil, originalLanguage: "Hebrew", era: "c. 650 BC", themeEN: "The LORD Is a Stronghold", themeES: "Jehová Es Fortaleza en la Angustia"),
        BibleBookAuthorship(id: "hab", bookNameEN: "Habakkuk", bookNameES: "Habacuc", testament: "OT", authorEN: "Habakkuk", authorES: "Habacuc", characterId: nil, originalLanguage: "Hebrew", era: "c. 607 BC", themeEN: "The Righteous Live by Faith", themeES: "El Justo por su Fe Vivirá"),
        BibleBookAuthorship(id: "zep", bookNameEN: "Zephaniah", bookNameES: "Sofonías", testament: "OT", authorEN: "Zephaniah", authorES: "Sofonías", characterId: nil, originalLanguage: "Hebrew", era: "c. 630 BC", themeEN: "God Sings Over His People", themeES: "Dios Canta de Gozo sobre Su Pueblo"),
        BibleBookAuthorship(id: "hag", bookNameEN: "Haggai", bookNameES: "Hageo", testament: "OT", authorEN: "Haggai", authorES: "Hageo", characterId: nil, originalLanguage: "Hebrew", era: "520 BC", themeEN: "Greater Glory of the House", themeES: "La Gloria Postrera de la Casa"),
        BibleBookAuthorship(id: "zec", bookNameEN: "Zechariah", bookNameES: "Zacarías", testament: "OT", authorEN: "Zechariah", authorES: "Zacarías", characterId: nil, originalLanguage: "Hebrew", era: "520–480 BC", themeEN: "Not by Might, But by My Spirit", themeES: "No con Fuerza, Sino con Mi Espíritu"),
        BibleBookAuthorship(id: "mal", bookNameEN: "Malachi", bookNameES: "Malaquías", testament: "OT", authorEN: "Malachi", authorES: "Malaquías", characterId: nil, originalLanguage: "Hebrew", era: "c. 430 BC", themeEN: "Sun of Righteousness Rising", themeES: "El Sol de Justicia Nacerá"),
        // Gospels & Acts (5)
        BibleBookAuthorship(id: "mat", bookNameEN: "Matthew", bookNameES: "Mateo", testament: "NT", authorEN: "Matthew (Levi the Tax Collector)", authorES: "Mateo (Leví el Recaudador)", characterId: "jesus", originalLanguage: "Koine Greek", era: "c. AD 55–65", themeEN: "Jesus the Promised Messiah-King", themeES: "Jesús el Mesías y Rey Prometido"),
        BibleBookAuthorship(id: "mrk", bookNameEN: "Mark", bookNameES: "Marcos", testament: "NT", authorEN: "John Mark (with Peter's witness)", authorES: "Juan Marcos (con testimonio de Pedro)", characterId: "peter", originalLanguage: "Koine Greek", era: "c. AD 55–65", themeEN: "Jesus the Active Servant-Savior", themeES: "Jesús el Siervo Salvador en Acción"),
        BibleBookAuthorship(id: "luk", bookNameEN: "Luke", bookNameES: "Lucas", testament: "NT", authorEN: "Luke the Physician", authorES: "Lucas el Médico Amado", characterId: "luke", originalLanguage: "Koine Greek", era: "c. AD 60–62", themeEN: "Savior of the Lost & Outcast", themeES: "Salvador de los Perdidos y Humildes"),
        BibleBookAuthorship(id: "jhn", bookNameEN: "John", bookNameES: "Juan", testament: "NT", authorEN: "John the Beloved", authorES: "Juan el Amado", characterId: "john_apostle", originalLanguage: "Koine Greek", era: "c. AD 85–90", themeEN: "Eternal Word, Light & Life", themeES: "Verbo Eterno, Luz y Vida"),
        BibleBookAuthorship(id: "act", bookNameEN: "Acts", bookNameES: "Hechos", testament: "NT", authorEN: "Luke the Physician", authorES: "Lucas el Médico Amado", characterId: "luke", originalLanguage: "Koine Greek", era: "c. AD 62–64", themeEN: "Holy Spirit Unleashing the Church", themeES: "El Espíritu Santo Impulsando la Iglesia"),
        // Pauline Epistles (13)
        BibleBookAuthorship(id: "rom", bookNameEN: "Romans", bookNameES: "Romanos", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 57", themeEN: "Righteousness by Faith & Grace", themeES: "Justicia por la Fe y Gracia"),
        BibleBookAuthorship(id: "1co", bookNameEN: "1 Corinthians", bookNameES: "1 Corintios", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 55", themeEN: "Cross-Shaped Unity & Love", themeES: "Unidad, Dones y Amor Supremo"),
        BibleBookAuthorship(id: "2co", bookNameEN: "2 Corinthians", bookNameES: "2 Corintios", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 56", themeEN: "Strength Perfected in Weakness", themeES: "Poder Perfeccionado en Debilidad"),
        BibleBookAuthorship(id: "gal", bookNameEN: "Galatians", bookNameES: "Gálatas", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 49", themeEN: "Freedom in Christ & Fruit of the Spirit", themeES: "Libertad en Cristo y Fruto del Espíritu"),
        BibleBookAuthorship(id: "eph", bookNameEN: "Ephesians", bookNameES: "Efesios", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 61", themeEN: "Seated With Christ & Spiritual Armor", themeES: "Sentados con Cristo y Armadura de Dios"),
        BibleBookAuthorship(id: "php", bookNameEN: "Philippians", bookNameES: "Filipenses", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 61", themeEN: "Unshakable Joy & Peace in Christ", themeES: "Gozo Inconmovible y Paz en Cristo"),
        BibleBookAuthorship(id: "col", bookNameEN: "Colossians", bookNameES: "Colosenses", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 61", themeEN: "Christ Supreme Over All Creation", themeES: "Cristo Supremo sobre Toda Creación"),
        BibleBookAuthorship(id: "1th", bookNameEN: "1 Thessalonians", bookNameES: "1 Tesalonicenses", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 51", themeEN: "Hope in Christ's Return", themeES: "Esperanza en el Regreso de Cristo"),
        BibleBookAuthorship(id: "2th", bookNameEN: "2 Thessalonians", bookNameES: "2 Tesalonicenses", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 51", themeEN: "Steadfastness Under Trial", themeES: "Firmeza en Medio de la Prueba"),
        BibleBookAuthorship(id: "1ti", bookNameEN: "1 Timothy", bookNameES: "1 Timoteo", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 64", themeEN: "Healthy Church & Godly Leadership", themeES: "Iglesia Sana y Liderazgo Íntegro"),
        BibleBookAuthorship(id: "2ti", bookNameEN: "2 Timothy", bookNameES: "2 Timoteo", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 67", themeEN: "Fanning the Gift & Finishing Well", themeES: "Avivando el Don y Terminando Bien"),
        BibleBookAuthorship(id: "tit", bookNameEN: "Titus", bookNameES: "Tito", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 64", themeEN: "Grace Training Us for Good Works", themeES: "La Gracia Enseñándonos Buenas Obras"),
        BibleBookAuthorship(id: "phm", bookNameEN: "Philemon", bookNameES: "Filemón", testament: "NT", authorEN: "Paul of Tarsus", authorES: "Pablo de Tarso", characterId: "paul", originalLanguage: "Koine Greek", era: "c. AD 61", themeEN: "Gospel Reconciliation & Brotherhood", themeES: "Reconciliación y Hermandad en Cristo"),
        // General Epistles & Revelation (9)
        BibleBookAuthorship(id: "heb", bookNameEN: "Hebrews", bookNameES: "Hebreos", testament: "NT", authorEN: "Apostolic Circle (Anonymous — Apollos / Paul / Barnabas)", authorES: "Círculo Apostólico (Anónimo — Apolos / Pablo / Bernabé)", characterId: "jesus", originalLanguage: "Koine Greek", era: "c. AD 65–68", themeEN: "Jesus Our Better High Priest", themeES: "Jesús Nuestro Sumo Sacerdote Superior"),
        BibleBookAuthorship(id: "jas", bookNameEN: "James", bookNameES: "Santiago", testament: "NT", authorEN: "James the Just (Brother of Jesus)", authorES: "Santiago el Justo (Hermano de Jesús)", characterId: "james", originalLanguage: "Koine Greek", era: "c. AD 46–49", themeEN: "Practical Wisdom & Living Faith", themeES: "Sabiduría Práctica y Fe Viva"),
        BibleBookAuthorship(id: "1pe", bookNameEN: "1 Peter", bookNameES: "1 Pedro", testament: "NT", authorEN: "Simon Peter", authorES: "Simón Pedro", characterId: "peter", originalLanguage: "Koine Greek", era: "c. AD 63", themeEN: "Living Hope & Royal Priesthood", themeES: "Esperanza Viva y Sacerdocio Real"),
        BibleBookAuthorship(id: "2pe", bookNameEN: "2 Peter", bookNameES: "2 Pedro", testament: "NT", authorEN: "Simon Peter", authorES: "Simón Pedro", characterId: "peter", originalLanguage: "Koine Greek", era: "c. AD 64", themeEN: "Growing in Grace & Knowledge", themeES: "Creciendo en Gracia y Conocimiento"),
        BibleBookAuthorship(id: "1jn", bookNameEN: "1 John", bookNameES: "1 Juan", testament: "NT", authorEN: "John the Beloved", authorES: "Juan el Amado", characterId: "john_apostle", originalLanguage: "Koine Greek", era: "c. AD 85–95", themeEN: "Walking in Light & Assurance of Love", themeES: "Caminar en Luz y Seguridad de Amor"),
        BibleBookAuthorship(id: "2jn", bookNameEN: "2 John", bookNameES: "2 Juan", testament: "NT", authorEN: "John the Beloved", authorES: "Juan el Amado", characterId: "john_apostle", originalLanguage: "Koine Greek", era: "c. AD 90", themeEN: "Truth & Love Walking Together", themeES: "Verdad y Amor Caminando Juntos"),
        BibleBookAuthorship(id: "3jn", bookNameEN: "3 John", bookNameES: "3 Juan", testament: "NT", authorEN: "John the Beloved", authorES: "Juan el Amado", characterId: "john_apostle", originalLanguage: "Koine Greek", era: "c. AD 90", themeEN: "Hospitality for Gospel Workers", themeES: "Hospitalidad para Obreros del Evangelio"),
        BibleBookAuthorship(id: "jud", bookNameEN: "Jude", bookNameES: "Judas", testament: "NT", authorEN: "Jude (Brother of Jesus & James)", authorES: "Judas (Hermano de Jesús y Santiago)", characterId: "james", originalLanguage: "Koine Greek", era: "c. AD 65–80", themeEN: "Contending Earnestly for the Faith", themeES: "Contendiendo Ardientemente por la Fe"),
        BibleBookAuthorship(id: "rev", bookNameEN: "Revelation", bookNameES: "Apocalipsis", testament: "NT", authorEN: "John the Beloved", authorES: "Juan el Amado", characterId: "john_apostle", originalLanguage: "Koine Greek", era: "c. AD 95", themeEN: "The Lamb Victorious & New Creation", themeES: "El Cordero Vencedor y Nueva Creación")
    ]
}
