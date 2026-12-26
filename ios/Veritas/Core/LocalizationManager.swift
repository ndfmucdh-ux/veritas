import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case en, es, pt, fr, de
    var id: String { rawValue }

    var label: String {
        switch self {
        case .en: return "English"
        case .es: return "Español"
        case .pt: return "Português"
        case .fr: return "Français"
        case .de: return "Deutsch"
        }
    }

    var defaultTranslation: String {
        switch self {
        case .en: return "KJV"
        case .es: return "BTX3"
        case .pt: return "ARA"
        case .fr: return "FRLSG"
        case .de: return "LUT"
        }
    }

    var speechLocale: String {
        switch self {
        case .en: return "en-US"
        case .es: return "es-MX"
        case .pt: return "pt-BR"
        case .fr: return "fr-FR"
        case .de: return "de-DE"
        }
    }
}

/// Complete, zero-overhead native Swift localization table across all 5 languages (EN, ES, PT, FR, DE).
/// Every screen reads from `loc.s(...)` so toggling language updates the entire app + Scripture in 1 frame.
@MainActor
final class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()

    private static let fallbackTable: [String: String] = tables[.en] ?? [:]
    private static let sortedBookNames: [String] = BibleCatalog.books.map(\.name).sorted { $0.count > $1.count }

    private var activeTable: [String: String] = tables[.en] ?? [:]
    private var suppressTranslationOverride: Bool = false

    @Published var language: AppLanguage {
        didSet {
            activeTable = Self.tables[language] ?? Self.fallbackTable
            UserDefaults.standard.set(language.rawValue, forKey: "veritas_lang")
            if !suppressTranslationOverride && AppRouter.shared.readerTranslation != language.defaultTranslation {
                AppRouter.shared.readerTranslation = language.defaultTranslation
            }
            UserProfileSyncManager.shared.persistCurrentState(syncToCloud: true)
        }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: "veritas_lang") ?? "en"
        let resolved = AppLanguage(rawValue: saved) ?? .en
        self.activeTable = Self.tables[resolved] ?? Self.fallbackTable
        self.language = resolved
    }

    func setLanguageWithoutOverridingTranslation(_ newLanguage: AppLanguage) {
        guard language != newLanguage else { return }
        suppressTranslationOverride = true
        language = newLanguage
        suppressTranslationOverride = false
    }

    var isSpanish: Bool { language == .es }

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch language {
        case .es: return hour < 12 ? "Buenos días," : (hour < 18 ? "Buenas tardes," : "Buenas noches,")
        case .pt: return hour < 12 ? "Bom dia," : (hour < 18 ? "Boa tarde," : "Boa noite,")
        case .fr: return hour < 12 ? "Bonjour," : (hour < 18 ? "Bon après-midi," : "Bonsoir,")
        case .de: return hour < 12 ? "Guten Morgen," : (hour < 18 ? "Guten Tag," : "Guten Abend,")
        case .en: return hour < 12 ? "Good morning," : (hour < 18 ? "Good afternoon," : "Good evening,")
        }
    }

    var subtitleGreeting: String {
        s("subtitleGreeting")
    }

    func tabTitle(_ key: String) -> String { s("tab_\(key)") }

    @inline(__always)
    func s(_ key: String) -> String {
        activeTable[key] ?? Self.fallbackTable[key] ?? key
    }

    func localizedBookRef(_ ref: String) -> String {
        guard language != .en else { return ref }
        for bookName in Self.sortedBookNames {
            if ref == bookName || ref.hasPrefix("\(bookName) ") {
                let localized = BibleCatalog.book(named: bookName).localizedName(language)
                return ref.replacingOccurrences(of: bookName, with: localized)
            }
        }
        if ref.hasPrefix("Psalm ") {
            let localized = BibleCatalog.book(named: "Psalms").localizedName(language)
            return ref.replacingOccurrences(of: "Psalm ", with: "\(localized) ")
        }
        return ref
    }

    var featuredVerses: [CuratedVerse] {
        switch language {
        case .es:
            return [
                CuratedVerse(ref: "Juan 3:16", book: "John", chapter: 3, verse: 16, text: "Porque de tal manera amó Dios al mundo, que ha dado a su Hijo unigénito, para que todo aquel que en él cree, no se pierda, mas tenga vida eterna.", theme: "Amor"),
                CuratedVerse(ref: "Salmo 23:1", book: "Psalms", chapter: 23, verse: 1, text: "El Señor es mi pastor; nada me faltará.", theme: "Confianza"),
                CuratedVerse(ref: "Filipenses 4:13", book: "Philippians", chapter: 4, verse: 13, text: "Todo lo puedo en Cristo que me fortalece.", theme: "Fortaleza"),
                CuratedVerse(ref: "Proverbios 3:5-6", book: "Proverbs", chapter: 3, verse: 5, text: "Confía en el Señor con todo tu corazón, y no te apoyes en tu propia prudencia.", theme: "Sabiduría"),
                CuratedVerse(ref: "Romanos 8:28", book: "Romans", chapter: 8, verse: 28, text: "Y sabemos que a los que aman a Dios, todas las cosas les ayudan a bien.", theme: "Esperanza"),
                CuratedVerse(ref: "Isaías 40:31", book: "Isaiah", chapter: 40, verse: 31, text: "Pero los que esperan en el Señor tendrán nuevas fuerzas; levantarán alas como las águilas.", theme: "Renovación")
            ]
        case .pt:
            return [
                CuratedVerse(ref: "João 3:16", book: "John", chapter: 3, verse: 16, text: "Porque Deus amou o mundo de tal maneira que deu o seu Filho unigênito, para que todo aquele que nele crê não pereça, mas tenha a vida eterna.", theme: "Amor"),
                CuratedVerse(ref: "Salmos 23:1", book: "Psalms", chapter: 23, verse: 1, text: "O Senhor é o meu pastor; nada me faltará.", theme: "Confiança"),
                CuratedVerse(ref: "Filipenses 4:13", book: "Philippians", chapter: 4, verse: 13, text: "Tudo posso naquele que me fortalece.", theme: "Força"),
                CuratedVerse(ref: "Provérbios 3:5", book: "Proverbs", chapter: 3, verse: 5, text: "Confia no Senhor de todo o teu coração e não te estribes no teu próprio entendimento.", theme: "Sabedoria"),
                CuratedVerse(ref: "Romanos 8:28", book: "Romans", chapter: 8, verse: 28, text: "Sabemos que todas as coisas cooperam para o bem daqueles que amam a Deus.", theme: "Esperança")
            ]
        case .fr:
            return [
                CuratedVerse(ref: "Jean 3:16", book: "John", chapter: 3, verse: 16, text: "Car Dieu a tant aimé le monde qu'il a donné son Fils unique, afin que quiconque croit en lui ne périsse point, mais qu'il ait la vie éternelle.", theme: "Amour"),
                CuratedVerse(ref: "Psaumes 23:1", book: "Psalms", chapter: 23, verse: 1, text: "L'Éternel est mon berger : je ne manquerai de rien.", theme: "Paix"),
                CuratedVerse(ref: "Philippiens 4:13", book: "Philippians", chapter: 4, verse: 13, text: "Je puis tout par celui qui me fortifie.", theme: "Force"),
                CuratedVerse(ref: "Proverbes 3:5", book: "Proverbs", chapter: 3, verse: 5, text: "Confie-toi en l'Éternel de tout ton cœur, et ne t'appuie pas sur ta sagesse.", theme: "Sagesse"),
                CuratedVerse(ref: "Romains 8:28", book: "Romans", chapter: 8, verse: 28, text: "Nous savons, du reste, que toutes choses concourent au bien de ceux qui aiment Dieu.", theme: "Espérance")
            ]
        case .de:
            return [
                CuratedVerse(ref: "Johannes 3:16", book: "John", chapter: 3, verse: 16, text: "Denn also hat Gott die Welt geliebt, dass er seinen eingeborenen Sohn gab, auf dass alle, die an ihn glauben, nicht verloren werden, sondern das ewige Leben haben.", theme: "Liebe"),
                CuratedVerse(ref: "Psalm 23:1", book: "Psalms", chapter: 23, verse: 1, text: "Der HERR ist mein Hirte, mir wird nichts mangeln.", theme: "Frieden"),
                CuratedVerse(ref: "Philipper 4:13", book: "Philippians", chapter: 4, verse: 13, text: "Ich vermag alles durch den, der mich mächtig macht.", theme: "Stärke"),
                CuratedVerse(ref: "Sprüche 3:5", book: "Proverbs", chapter: 3, verse: 5, text: "Verlass dich auf den HERRN von ganzem Herzen und verlass dich nicht auf deinen Verstand.", theme: "Weisheit"),
                CuratedVerse(ref: "Römer 8:28", book: "Romans", chapter: 8, verse: 28, text: "Wir wissen aber, dass denen, die Gott lieben, alle Dinge zum Besten dienen.", theme: "Hoffnung")
            ]
        case .en:
            return BibleCatalog.featuredVerses
        }
    }

    private static let tables: [AppLanguage: [String: String]] = [
        .en: [
            "tab_home": "Home", "tab_read": "Bible", "tab_plans": "Plans", "tab_discover": "Discover", "tab_you": "You", "tab_notes": "Notes", "tab_more": "More",
            "today": "Today", "myPlans": "My Plans", "findPlans": "Find Plans", "saved": "Saved", "completedPlans": "Completed",
            "searchPlans": "Search plans, topics, or books...", "startPlan": "Start Plan", "continuePlan": "Continue Plan",
            "savePlan": "Save", "savedPlan": "Saved", "featuredPlans": "FEATURED PLANS", "browsePlans": "BROWSE PLANS",
            "recommendedForYou": "RECOMMENDED TO START", "dayOf": "Day", "ofWord": "of",
            "noSavedPlansTitle": "No Saved Plans Yet", "noSavedPlansSub": "Tap the bookmark on any plan in Find Plans to save it for later.",
            "noCompletedPlansTitle": "Your Completed Plans", "noCompletedPlansSub": "Plans you finish will appear here as a peaceful record of your journey.",
            "noActivePlansTitle": "Begin a Reading Plan", "noActivePlansSub": "Start one of the curated plans below to walk through Scripture day by day.",
            "yourSanctuary": "YOUR SANCTUARY", "shareAction": "Share", "saveAction": "Save", "artAction": "Art",
            "sowSeed": "Sow a Seed", "sowSeedTitle": "Sow a Seed into the Kingdom", "sowSeedSub": "Partner with our nonprofit ministry so Veritas and our Kingdom projects keep growing freely for everyone.", "giveNow": "Sow a Seed Now", "giveInApp": "Give In-App", "visionImpact": "Vision & Impact",
            "bibleCharacters": "Bible Characters", "bibleCharactersSub": "Study Scripture through lives, struggles, victories, Hebrew/Greek & biblical maps.", "exploreCharacters": "Explore Character Studies",
            "beloved": "Beloved", "subtitleGreeting": "Grace and peace to you.",
            "votd": "BIBLE VERSE OF THE DAY", "readMore": "Read more", "reflect": "Reflect", "hide": "Hide",
            "todaysReading": "Today's Reading", "todaysReadingSub": "Continue your plan with purpose.",
            "plans": "Plans", "plansSub": "Grow deeper in His Word.",
            "prayer": "Prayer", "prayerSub": "Talk to God about anything.",
            "recentReading": "Recent Reading", "viewAll": "View all",
            "morningDevotion": "Morning Devotion", "morningDevotionSub": "Begin your day anchored in Scripture—five quiet minutes with the Father transforms the hours ahead.",
            "openMyPlan": "Open My Plan", "dailyReflection": "Daily Reflection",
            "dailyReflectionPrompt": "Where is the Father inviting you to trade worry for trust today?",
            "dailyReflectionBody": "Every step of quiet faithfulness matters. Pause before your next task and rest in His presence.",
            "forYou": "FOR YOU", "men": "Men", "women": "Women", "youth": "Youth", "kids": "Kids", "marriage": "Marriage", "newBeliever": "New Believer",
            "quickAccess": "QUICK ACCESS", "studyCenter": "Study Center", "readingPlans": "Reading Plans", "discover": "Discover", "verseArt": "Verse Art",
            "belovedVerses": "BELOVED VERSES", "search": "Search", "startReading": "START READING", "allBooks": "All Books",
            "morningInspiration": "DAILY INSPIRATION", "readChapter": "Read chapter",
            "dailyGoal": "DAILY GOAL", "chapters": "chapters", "verses": "verses",
            "dayStreak": "Day Streak", "totalXP": "Total XP", "level": "Level",
            "listen": "Listen", "pause": "Pause", "previous": "Previous", "nextChapter": "Next Chapter",
            "prayerJournal": "Prayer Journal", "community": "Kingdom Family", "profileSettings": "Profile & Settings",
            "exploreMore": "Explore", "verseSavedToast": "Saved", "storiesTeachings": "BIBLE STORIES & TEACHINGS", "encouragingVerses": "VERSES FOR THIS SEASON", "tailoredPlans": "RECOMMENDED PLANS", "dailyPrayer": "GUIDED PRAYER",
            "signIn": "Sign In / Create Account", "signOut": "Sign Out",
            "theme": "Theme", "language": "Language", "all": "All", "aiDevotional": "AI Devotional",
            "notesLibrary": "Notes & Library", "highlights": "Highlights", "bookmarks": "Bookmarks", "notes": "Notes",
            "searchPlaceholder": "Search verses, topics, or John 3:16...", "verseArtStudio": "Verse Art Studio",
            "myActivePlans": "MY ACTIVE PLANS", "devotionalPlans": "DEVOTIONAL READING PLANS", "days": "days",
            "day": "DAY", "completed": "Completed", "markComplete": "Mark Complete", "newCustomPlan": "New Custom Plan",
            "cancel": "Cancel", "save": "Save", "done": "Done", "prayerLabel": "Prayer", "generateAIDevo": "Fresh AI Devotional",
            "general": "General", "focusReading": "Focus Mode", "exitFocus": "Exit Focus",
            "studySub": "Book outlines, commentary, cross-references, templates & memorization",
            "tabAnalysis": "Analysis", "tabCommentary": "Commentary", "tabSideBySide": "Split View",
            "tabTemplates": "Templates", "tabMemorize": "Memorize", "tabFlashcards": "Flashcards", "tabMyNotes": "Notes",
            "explainPassage": "Explain This Passage", "explainBtn": "Explain", "overview": "Overview", "inDepth": "In-Depth", "scholarly": "Scholarly",
            "booksOfBible": "BOOKS OF THE BIBLE", "generateOutline": "Analyze Book & Chapter",
            "offlineBiblesAudio": "Offline Bibles & Audio", "offlineSub": "Download books, chapters & studio narration"
        ],
        .es: [
            "tab_home": "Inicio", "tab_read": "Biblia", "tab_plans": "Planes", "tab_discover": "Descubrir", "tab_you": "Tú", "tab_notes": "Notas", "tab_more": "Más",
            "today": "Hoy", "myPlans": "Mis Planes", "findPlans": "Explorar", "saved": "Guardados", "completedPlans": "Completados",
            "searchPlans": "Buscar planes, temas o libros...", "startPlan": "Iniciar Plan", "continuePlan": "Continuar Plan",
            "savePlan": "Guardar", "savedPlan": "Guardado", "featuredPlans": "PLANES DESTACADOS", "browsePlans": "EXPLORAR PLANES",
            "recommendedForYou": "RECOMENDADOS PARA COMENZAR", "dayOf": "Día", "ofWord": "de",
            "noSavedPlansTitle": "Aún No Hay Planes Guardados", "noSavedPlansSub": "Toca el marcador en cualquier plan en Explorar para guardarlo.",
            "noCompletedPlansTitle": "Tus Planes Completados", "noCompletedPlansSub": "Los planes que completes aparecerán aquí como memoria de tu caminar.",
            "noActivePlansTitle": "Comienza un Plan de Lectura", "noActivePlansSub": "Elige un plan devocional abajo para recorrer la Escritura día a día.",
            "yourSanctuary": "TU SANTUARIO", "shareAction": "Compartir", "saveAction": "Guardar", "artAction": "Arte",
            "sowSeed": "Sembrar", "sowSeedTitle": "Siembra una Semilla en el Reino", "sowSeedSub": "Acompaña nuestro ministerio sin fines de lucro para que Veritas y nuestros proyectos sigan creciendo gratis para todos.", "giveNow": "Sembrar Ahora", "giveInApp": "Sembrar Aquí", "visionImpact": "Visión e Impacto",
            "bibleCharacters": "Personajes Bíblicos", "bibleCharactersSub": "Estudia la Biblia por vidas, luchas, victorias, Hebreo/Griego y mapas bíblicos.", "exploreCharacters": "Explorar Personajes",
            "beloved": "Amado", "subtitleGreeting": "Gracia y paz para ti.",
            "votd": "VERSÍCULO DEL DÍA", "readMore": "Leer más", "reflect": "Reflexionar", "hide": "Ocultar",
            "todaysReading": "Lectura de hoy", "todaysReadingSub": "Continúa tu plan con propósito.",
            "plans": "Planes", "plansSub": "Crece más en Su Palabra.",
            "prayer": "Oración", "prayerSub": "Habla con Dios de lo que sea.",
            "recentReading": "Leído recientemente", "viewAll": "Ver todo",
            "morningDevotion": "Devoción Matutina", "morningDevotionSub": "Comienza tu día anclado en las Escrituras: cinco minutos en silencio con el Padre transforman tu jornada.",
            "openMyPlan": "Abrir mi plan", "dailyReflection": "Reflexión Diaria",
            "dailyReflectionPrompt": "¿Qué nuevo comienzo está gestando Dios en tu vida y cómo puedes caminar hoy confiando en su luz?",
            "dailyReflectionBody": "Cada paso de fidelidad importa. Haz una pausa y descansa en la presencia fiel del Padre.",
            "forYou": "PARA TI", "men": "Hombres", "women": "Mujeres", "youth": "Jóvenes", "kids": "Niños", "marriage": "Matrimonio", "newBeliever": "Nuevo creyente",
            "quickAccess": "ACCESO RÁPIDO", "studyCenter": "Centro de estudio", "readingPlans": "Planes de lectura", "discover": "Descubrir", "verseArt": "Arte del versículo",
            "belovedVerses": "VERSÍCULOS AMADOS", "search": "Buscar", "startReading": "COMENZAR A LEER", "allBooks": "Todos los libros",
            "morningInspiration": "INSPIRACIÓN DEL DÍA", "readChapter": "Leer capítulo",
            "dailyGoal": "META DIARIA", "chapters": "cap", "verses": "vers",
            "dayStreak": "Racha", "totalXP": "XP Total", "level": "Nivel",
            "listen": "Escuchar", "pause": "Pausar", "previous": "Anterior", "nextChapter": "Siguiente",
            "prayerJournal": "Diario de Oración", "community": "Familia del Reino", "profileSettings": "Perfil y Ajustes",
            "exploreMore": "Explorar", "verseSavedToast": "Guardado", "storiesTeachings": "HISTORIAS Y ENSEÑANZAS BÍBLICAS", "encouragingVerses": "VERSÍCULOS PARA TI", "tailoredPlans": "PLANES RECOMENDADOS", "dailyPrayer": "ORACIÓN GUIADA",
            "signIn": "Iniciar sesión / Crear cuenta", "signOut": "Cerrar sesión",
            "theme": "Tema", "language": "Idioma", "all": "Todo", "aiDevotional": "Devocional IA",
            "notesLibrary": "Notas y Biblioteca", "highlights": "Subrayados", "bookmarks": "Marcadores", "notes": "Notas",
            "searchPlaceholder": "Buscar versículos, temas o Juan 3:16...", "verseArtStudio": "Arte del Versículo",
            "myActivePlans": "MIS PLANES ACTIVOS", "devotionalPlans": "PLANES DE LECTURA DEVOCIONAL", "days": "días",
            "day": "DÍA", "completed": "Completado", "markComplete": "Marcar completo", "newCustomPlan": "Nuevo Plan Personalizado",
            "cancel": "Cancelar", "save": "Guardar", "done": "Listo", "prayerLabel": "Oración", "generateAIDevo": "Devocional IA del Día",
            "general": "General", "focusReading": "Modo Enfoque", "exitFocus": "Salir",
            "studySub": "Bosquejos bíblicos, comentarios, referencias cruzadas, plantillas y memorización",
            "tabAnalysis": "Análisis", "tabCommentary": "Comentario", "tabSideBySide": "Paralelo",
            "tabTemplates": "Plantillas", "tabMemorize": "Memorizar", "tabFlashcards": "Tarjetas", "tabMyNotes": "Notas",
            "explainPassage": "Explicar este pasaje", "explainBtn": "Explicar", "overview": "Resumen", "inDepth": "Profundo", "scholarly": "Académico",
            "booksOfBible": "LIBROS DE LA BIBLIA", "generateOutline": "Analizar libro y capítulo",
            "offlineBiblesAudio": "Biblias y Audio Sin Conexión", "offlineSub": "Descarga libros, capítulos y narración de estudio"
        ],
        .pt: [
            "tab_home": "Início", "tab_read": "Bíblia", "tab_plans": "Planos", "tab_discover": "Descobrir", "tab_you": "Você", "tab_notes": "Notas", "tab_more": "Mais",
            "today": "Hoje", "myPlans": "Meus Planos", "findPlans": "Explorar", "saved": "Salvos", "completedPlans": "Concluídos",
            "searchPlans": "Buscar planos ou temas...", "startPlan": "Iniciar Plano", "continuePlan": "Continuar Plano",
            "savePlan": "Salvar", "savedPlan": "Salvo", "featuredPlans": "PLANOS EM DESTAQUE", "browsePlans": "EXPLORAR PLANOS",
            "recommendedForYou": "RECOMENDADOS", "dayOf": "Dia", "ofWord": "de",
            "yourSanctuary": "SEU SANTUÁRIO", "shareAction": "Compartilhar", "saveAction": "Salvar", "artAction": "Arte",
            "sowSeed": "Semear", "sowSeedTitle": "Semeie no Reino", "sowSeedSub": "Apoie nosso ministério sem fins lucrativos para que nossos projetos continuem crescendo.", "giveNow": "Semear Agora", "giveInApp": "Doar no App", "visionImpact": "Visão e Impacto",
            "bibleCharacters": "Personagens Bíblicos", "bibleCharactersSub": "Estude as Escrituras através de vidas, vitórias, Hebraico/Grego e mapas bíblicos.", "exploreCharacters": "Explorar Personagens",
            "beloved": "Amado", "subtitleGreeting": "Graça e paz sejam contigo.",
            "votd": "VERSÍCULO DO DIA", "readMore": "Ler mais", "reflect": "Refletir", "hide": "Ocultar",
            "todaysReading": "Leitura de hoje", "todaysReadingSub": "Continue seu plano com propósito.",
            "plans": "Planos", "plansSub": "Cresça mais na Sua Palavra.",
            "prayer": "Oração", "prayerSub": "Fale com Deus sobre tudo.",
            "recentReading": "Lido recentemente", "viewAll": "Ver tudo",
            "morningDevotion": "Devoção Matinal", "morningDevotionSub": "Comece seu dia ancorado nas Escrituras com o Pai.",
            "openMyPlan": "Abrir meu plano", "dailyReflection": "Reflexão Diária",
            "dailyReflectionPrompt": "Onde o Pai está te convidando a trocar a preocupação pela confiança hoje?",
            "dailyReflectionBody": "Cada passo de fidelidade silenciosa importa. Descanse na presença d'Ele.",
            "forYou": "PARA VOCÊ", "men": "Homens", "women": "Mulheres", "youth": "Jovens", "kids": "Crianças", "marriage": "Casamento", "newBeliever": "Novo convertido",
            "quickAccess": "ACESSO RÁPIDO", "studyCenter": "Centro de Estudo", "readingPlans": "Planos de Leitura", "discover": "Descobrir", "verseArt": "Arte do Versículo",
            "belovedVerses": "VERSÍCULOS AMADOS", "search": "Buscar", "startReading": "COMEÇAR A LER", "allBooks": "Todos os livros",
            "morningInspiration": "INSPIRAÇÃO DO DIA", "readChapter": "Ler capítulo",
            "dailyGoal": "META DIÁRIA", "chapters": "cap", "verses": "vers",
            "dayStreak": "Sequência", "totalXP": "XP Total", "level": "Nível",
            "listen": "Ouvir", "pause": "Pausar", "previous": "Anterior", "nextChapter": "Próximo",
            "prayerJournal": "Diário de Oração", "community": "Família do Reino", "profileSettings": "Perfil e Configurações",
            "exploreMore": "Explorar", "verseSavedToast": "Salvo", "storiesTeachings": "HISTÓRIAS E ENSINOS BÍBLICOS", "encouragingVerses": "VERSÍCULOS PARA VOCÊ", "tailoredPlans": "PLANOS RECOMENDADOS", "dailyPrayer": "ORAÇÃO GUIADA",
            "signIn": "Entrar / Criar conta", "signOut": "Sair",
            "theme": "Tema", "language": "Idioma", "all": "Tudo", "aiDevotional": "Devocional IA",
            "notesLibrary": "Notas e Biblioteca", "highlights": "Destaques", "bookmarks": "Favoritos", "notes": "Notas",
            "searchPlaceholder": "Buscar versículos ou João 3:16...", "verseArtStudio": "Arte do Versículo",
            "myActivePlans": "MEUS PLANOS ATIVOS", "devotionalPlans": "PLANOS DE LEITURA DEVOCIONAL", "days": "dias",
            "day": "DIA", "completed": "Concluído", "markComplete": "Marcar concluído", "newCustomPlan": "Novo Plano",
            "cancel": "Cancelar", "save": "Salvar", "done": "Pronto", "prayerLabel": "Oração", "generateAIDevo": "Devocional IA",
            "general": "Geral", "focusReading": "Modo Foco", "exitFocus": "Sair",
            "studySub": "Esboços bíblicos, comentários, referências, modelos e memorização",
            "tabAnalysis": "Análise", "tabCommentary": "Comentário", "tabSideBySide": "Paralelo",
            "tabTemplates": "Modelos", "tabMemorize": "Memorizar", "tabFlashcards": "Cartões", "tabMyNotes": "Notas",
            "explainPassage": "Explicar passagem", "explainBtn": "Explicar", "overview": "Visão Geral", "inDepth": "Profundo", "scholarly": "Acadêmico",
            "booksOfBible": "LIVROS DA BÍBLIA", "generateOutline": "Analisar livro e capítulo",
            "offlineBiblesAudio": "Bíblias e Áudio Offline", "offlineSub": "Baixe livros, capítulos e narração"
        ],
        .fr: [
            "tab_home": "Accueil", "tab_read": "Bible", "tab_plans": "Plans", "tab_discover": "Découvrir", "tab_you": "Vous", "tab_notes": "Notes", "tab_more": "Plus",
            "today": "Aujourd'hui", "myPlans": "Mes Plans", "findPlans": "Explorer", "saved": "Enregistrés", "completedPlans": "Terminés",
            "searchPlans": "Rechercher des plans...", "startPlan": "Commencer", "continuePlan": "Continuer",
            "savePlan": "Enregistrer", "savedPlan": "Enregistré", "featuredPlans": "PLANS À LA UNE", "browsePlans": "EXPLORER LES PLANS",
            "recommendedForYou": "RECOMMANDÉS", "dayOf": "Jour", "ofWord": "sur",
            "yourSanctuary": "VOTRE SANCTUAIRE", "shareAction": "Partager", "saveAction": "Sauver", "artAction": "Art",
            "sowSeed": "Semer", "sowSeedTitle": "Semer dans le Royaume", "sowSeedSub": "Soutenez notre ministère à but non lucratif afin que nos projets continuent de grandir.", "giveNow": "Donner Maintenant", "giveInApp": "Donner Ici", "visionImpact": "Vision & Impact",
            "bibleCharacters": "Figures Bibliques", "bibleCharactersSub": "Étudiez la Bible à travers des vies, combats, victoires, hébreu/grec et cartes.", "exploreCharacters": "Explorer les Figures",
            "beloved": "Bien-aimé", "subtitleGreeting": "Que la grâce et la paix soient avec vous.",
            "votd": "VERSET DU JOUR", "readMore": "Lire plus", "reflect": "Méditer", "hide": "Masquer",
            "todaysReading": "Lecture du jour", "todaysReadingSub": "Poursuivez votre plan avec sens.",
            "plans": "Plans", "plansSub": "Grandissez dans Sa Parole.",
            "prayer": "Prière", "prayerSub": "Parlez à Dieu en toute confiance.",
            "recentReading": "Lu récemment", "viewAll": "Voir tout",
            "morningDevotion": "Dévotion Matinale", "morningDevotionSub": "Commencez votre journée ancré dans les Écritures.",
            "openMyPlan": "Ouvrir mon plan", "dailyReflection": "Réflexion du Jour",
            "dailyReflectionPrompt": "Où le Père vous invite-t-il à choisir la confiance aujourd'hui ?",
            "dailyReflectionBody": "Chaque pas de fidélité compte. Reposez-vous dans Sa présence.",
            "forYou": "POUR VOUS", "men": "Hommes", "women": "Femmes", "youth": "Jeunes", "kids": "Enfants", "marriage": "Mariage", "newBeliever": "Nouveau croyant",
            "quickAccess": "ACCÈS RAPIDE", "studyCenter": "Centre d'étude", "readingPlans": "Plans de lecture", "discover": "Découvrir", "verseArt": "Art du verset",
            "belovedVerses": "VERSETS AIMÉS", "search": "Rechercher", "startReading": "COMMENCER À LIRE", "allBooks": "Tous les livres",
            "morningInspiration": "INSPIRATION DU JOUR", "readChapter": "Lire le chapitre",
            "dailyGoal": "OBJECTIF QUOTIDIEN", "chapters": "chap", "verses": "vers",
            "dayStreak": "Série", "totalXP": "XP Total", "level": "Niveau",
            "listen": "Écouter", "pause": "Pause", "previous": "Précédent", "nextChapter": "Suivant",
            "prayerJournal": "Journal de Prière", "community": "Famille du Royaume", "profileSettings": "Profil et Réglages",
            "exploreMore": "Explorer", "verseSavedToast": "Sauvé", "storiesTeachings": "HISTOIRES ET ENSEIGNEMENTS", "encouragingVerses": "VERSETS POUR VOUS", "tailoredPlans": "PLANS RECOMMANDÉS", "dailyPrayer": "PRIÈRE GUIDÉE",
            "signIn": "Connexion / Inscription", "signOut": "Déconnexion",
            "theme": "Thème", "language": "Langue", "all": "Tout", "aiDevotional": "Méditation IA",
            "notesLibrary": "Notes et Bibliothèque", "highlights": "Surlignages", "bookmarks": "Signets", "notes": "Notes",
            "searchPlaceholder": "Rechercher versets ou Jean 3:16...", "verseArtStudio": "Art du Verset",
            "myActivePlans": "MES PLANS ACTIFS", "devotionalPlans": "PLANS DE LECTURE DÉVOTIONNELS", "days": "jours",
            "day": "JOUR", "completed": "Terminé", "markComplete": "Marquer terminé", "newCustomPlan": "Nouveau Plan",
            "cancel": "Annuler", "save": "Enregistrer", "done": "Terminé", "prayerLabel": "Prière", "generateAIDevo": "Méditation IA",
            "general": "Général", "focusReading": "Mode Lecture", "exitFocus": "Quitter",
            "studySub": "Plans de livres, commentaires, références croisées, modèles et mémorisation",
            "tabAnalysis": "Analyse", "tabCommentary": "Commentaire", "tabSideBySide": "Parallèle",
            "tabTemplates": "Modèles", "tabMemorize": "Mémoriser", "tabFlashcards": "Cartes", "tabMyNotes": "Notes",
            "explainPassage": "Expliquer ce passage", "explainBtn": "Expliquer", "overview": "Aperçu", "inDepth": "Approfondi", "scholarly": "Académique",
            "booksOfBible": "LIVRES DE LA BIBLE", "generateOutline": "Analyser le livre et chapitre",
            "offlineBiblesAudio": "Bibles et Audio Hors Ligne", "offlineSub": "Téléchargez livres, chapitres et audio"
        ],
        .de: [
            "tab_home": "Start", "tab_read": "Bibel", "tab_plans": "Pläne", "tab_discover": "Entdecken", "tab_you": "Du", "tab_notes": "Notizen", "tab_more": "Mehr",
            "today": "Heute", "myPlans": "Meine Pläne", "findPlans": "Entdecken", "saved": "Gespeichert", "completedPlans": "Abgeschlossen",
            "searchPlans": "Pläne suchen...", "startPlan": "Plan starten", "continuePlan": "Fortsetzen",
            "savePlan": "Speichern", "savedPlan": "Gespeichert", "featuredPlans": "EMPFOHLENE PLÄNE", "browsePlans": "PLÄNE ENTDECKEN",
            "recommendedForYou": "EMPFOHLEN", "dayOf": "Tag", "ofWord": "von",
            "yourSanctuary": "DEIN BEREICH", "shareAction": "Teilen", "saveAction": "Speichern", "artAction": "Kunst",
            "sowSeed": "Säen & Geben", "sowSeedTitle": "Säe einen Samen ins Reich Gottes", "sowSeedSub": "Unterstütze unseren gemeinnützigen Dienst, damit unsere Projekte weiter wachsen.", "giveNow": "Jetzt Säen", "giveInApp": "In der App geben", "visionImpact": "Vision & Wirkung",
            "bibleCharacters": "Biblische Personen", "bibleCharactersSub": "Studiere die Schrift durch Lebenswege, Kämpfe, Hebräisch/Griechisch & Karten.", "exploreCharacters": "Personen Entdecken",
            "beloved": "Geliebter", "subtitleGreeting": "Gnade und Friede sei mit dir.",
            "votd": "TAGESVERS", "readMore": "Mehr lesen", "reflect": "Nachdenken", "hide": "Ausblenden",
            "todaysReading": "Heutige Lesung", "todaysReadingSub": "Folge deinem Leseplan.",
            "plans": "Pläne", "plansSub": "Wachse in Seinem Wort.",
            "prayer": "Gebet", "prayerSub": "Sprich mit Gott über alles.",
            "recentReading": "Zuletzt gelesen", "viewAll": "Alle anzeigen",
            "morningDevotion": "Morgenandacht", "morningDevotionSub": "Starte den Tag im Wort des Vaters.",
            "openMyPlan": "Plan öffnen", "dailyReflection": "Tägliche Besinnung",
            "dailyReflectionPrompt": "Wo lädt der Vater dich heute ein, Sorge gegen Vertrauen zu tauschen?",
            "dailyReflectionBody": "Jeder Schritt der Treue zählt. Ruhe heute in Seiner Gegenwart.",
            "forYou": "FÜR DICH", "men": "Männer", "women": "Frauen", "youth": "Jugend", "kids": "Kinder", "marriage": "Ehe", "newBeliever": "Neubekehrte",
            "quickAccess": "SCHNELLZUGRIFF", "studyCenter": "Studienzentrum", "readingPlans": "Lesepläne", "discover": "Entdecken", "verseArt": "Verskunst",
            "belovedVerses": "BELIEBTE VERSE", "search": "Suchen", "startReading": "LESEN STARTEN", "allBooks": "Alle Bücher",
            "morningInspiration": "TAGESINSPIRATION", "readChapter": "Kapitel lesen",
            "dailyGoal": "TAGESZIEL", "chapters": "Kap", "verses": "Verse",
            "dayStreak": "Serie", "totalXP": "Gesamt-XP", "level": "Stufe",
            "listen": "Hören", "pause": "Pause", "previous": "Zurück", "nextChapter": "Weiter",
            "prayerJournal": "Gebetstagebuch", "community": "Königreichsfamilie", "profileSettings": "Profil & Einstellungen",
            "exploreMore": "Mehr", "verseSavedToast": "Gespeichert", "storiesTeachings": "BIBELGESCHICHTEN & LEHREN", "encouragingVerses": "VERSE FÜR DICH", "tailoredPlans": "EMPFOHLENE PLÄNE", "dailyPrayer": "GELEITETES GEBET",
            "signIn": "Anmelden / Registrieren", "signOut": "Abmelden",
            "theme": "Design", "language": "Sprache", "all": "Alle", "aiDevotional": "KI-Andacht",
            "notesLibrary": "Notizen & Bibliothek", "highlights": "Markierungen", "bookmarks": "Lesezeichen", "notes": "Notizen",
            "searchPlaceholder": "Verse suchen oder Johannes 3:16...", "verseArtStudio": "Verskunst Studio",
            "myActivePlans": "MEINE AKTIVEN PLÄNE", "devotionalPlans": "BIBELLESEPLÄNE", "days": "Tage",
            "day": "TAG", "completed": "Abgeschlossen", "markComplete": "Abschließen", "newCustomPlan": "Neuer Plan",
            "cancel": "Abbrechen", "save": "Speichern", "done": "Fertig", "prayerLabel": "Gebet", "generateAIDevo": "KI-Andacht",
            "general": "Allgemein", "focusReading": "Fokusmodus", "exitFocus": "Beenden",
            "studySub": "Buchanalysen, Kommentare, Querverweise, Vorlagen und Auswendiglernen",
            "tabAnalysis": "Analyse", "tabCommentary": "Kommentar", "tabSideBySide": "Parallel",
            "tabTemplates": "Vorlagen", "tabMemorize": "Merken", "tabFlashcards": "Karten", "tabMyNotes": "Notizen",
            "explainPassage": "Bibelstelle erklären", "explainBtn": "Erklären", "overview": "Überblick", "inDepth": "Vertieft", "scholarly": "Wissenschaftlich",
            "booksOfBible": "BÜCHER DER BIBEL", "generateOutline": "Buch & Kapitel analysieren",
            "offlineBiblesAudio": "Offline-Bibeln & Audio", "offlineSub": "Bücher, Kapitel & Studio-Audio laden"
        ]
    ]
}
