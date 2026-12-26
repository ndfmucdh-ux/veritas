import SwiftUI

struct AssistantAgentOption: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let icon: String
    let isBase44Agent: Bool
}

struct AssistantView: View {
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var profileSync = UserProfileSyncManager.shared
    @Environment(\.dismiss) private var dismiss

    @State var selectedAgentId: String = "veritas_guide"
    @State private var messages: [ChatMessageItem] = []
    @State private var inputText: String = ""
    @State private var isSending: Bool = false
    @State private var savedConversations: [VeritasAIConversationItem] = []
    @State private var activeConversationId: String? = nil
    @State private var activeAgentConvId: String? = nil
    @State private var showHistory: Bool = false
    @State private var userContextBlock: String = ""

    private var lang: AppLanguage { loc.language }
    private var es: Bool { lang == .es }

    /// Fully localized AI agents reacting in real time to the user's selected app language!
    private var agents: [AssistantAgentOption] {
        switch lang {
        case .es:
            return [
                AssistantAgentOption(id: "veritas_guide", name: "Guía Veritas", subtitle: "Mentor espiritual personal", icon: "sparkles", isBase44Agent: false),
                AssistantAgentOption(id: "library_organizer", name: "Biblioteca IA", subtitle: "Organiza notas y subrayados", icon: "books.vertical", isBase44Agent: true),
                AssistantAgentOption(id: "theological_guide", name: "Guía Teológico", subtitle: "Exégesis profunda y contexto", icon: "graduationcap", isBase44Agent: true),
                AssistantAgentOption(id: "prayer_reflector", name: "Oración Guiada", subtitle: "Reflexión y oración personal", icon: "heart.text.square", isBase44Agent: true),
                AssistantAgentOption(id: "reading_planner", name: "Planificador", subtitle: "Planes bíblicos a tu medida", icon: "map", isBase44Agent: true),
                AssistantAgentOption(id: "verse_companion", name: "Compañero Diario", subtitle: "Ánimo y promesas cada día", icon: "sun.max", isBase44Agent: true)
            ]
        case .pt:
            return [
                AssistantAgentOption(id: "veritas_guide", name: "Guia Veritas", subtitle: "Mentor espiritual pessoal", icon: "sparkles", isBase44Agent: false),
                AssistantAgentOption(id: "library_organizer", name: "Biblioteca IA", subtitle: "Organize notas e destaques", icon: "books.vertical", isBase44Agent: true),
                AssistantAgentOption(id: "theological_guide", name: "Guia Teológico", subtitle: "Exegese bíblica profunda", icon: "graduationcap", isBase44Agent: true),
                AssistantAgentOption(id: "prayer_reflector", name: "Oração Guiada", subtitle: "Reflexão e oração pessoal", icon: "heart.text.square", isBase44Agent: true),
                AssistantAgentOption(id: "reading_planner", name: "Planejador", subtitle: "Planos bíblicos personalizados", icon: "map", isBase44Agent: true),
                AssistantAgentOption(id: "verse_companion", name: "Companheiro", subtitle: "Encorajamento diário", icon: "sun.max", isBase44Agent: true)
            ]
        case .fr:
            return [
                AssistantAgentOption(id: "veritas_guide", name: "Guide Veritas", subtitle: "Mentor spirituel personnel", icon: "sparkles", isBase44Agent: false),
                AssistantAgentOption(id: "library_organizer", name: "Bibliothèque IA", subtitle: "Organise notes et surlignages", icon: "books.vertical", isBase44Agent: true),
                AssistantAgentOption(id: "theological_guide", name: "Guide Théologique", subtitle: "Exégèse biblique approfondie", icon: "graduationcap", isBase44Agent: true),
                AssistantAgentOption(id: "prayer_reflector", name: "Prière Guidée", subtitle: "Prière et méditation", icon: "heart.text.square", isBase44Agent: true),
                AssistantAgentOption(id: "reading_planner", name: "Planificateur", subtitle: "Plans d'étude sur mesure", icon: "map", isBase44Agent: true),
                AssistantAgentOption(id: "verse_companion", name: "Compagnon", subtitle: "Encouragement quotidien", icon: "sun.max", isBase44Agent: true)
            ]
        case .de:
            return [
                AssistantAgentOption(id: "veritas_guide", name: "Veritas Begleiter", subtitle: "Persönlicher geistlicher Mentor", icon: "sparkles", isBase44Agent: false),
                AssistantAgentOption(id: "library_organizer", name: "Bibliothek KI", subtitle: "Notizen & Markierungen ordnen", icon: "books.vertical", isBase44Agent: true),
                AssistantAgentOption(id: "theological_guide", name: "Theologie-Guide", subtitle: "Tiefgehende Bibelauslegung", icon: "graduationcap", isBase44Agent: true),
                AssistantAgentOption(id: "prayer_reflector", name: "Gebetsbegleiter", subtitle: "Geleitetes Gebet & Besinnung", icon: "heart.text.square", isBase44Agent: true),
                AssistantAgentOption(id: "reading_planner", name: "Leseplaner", subtitle: "Eigene Bibelpläne erstellen", icon: "map", isBase44Agent: true),
                AssistantAgentOption(id: "verse_companion", name: "Tagesbegleiter", subtitle: "Tägliche Ermutigung", icon: "sun.max", isBase44Agent: true)
            ]
        case .en:
            return [
                AssistantAgentOption(id: "veritas_guide", name: "Veritas Guide", subtitle: "Personal spiritual mentor", icon: "sparkles", isBase44Agent: false),
                AssistantAgentOption(id: "library_organizer", name: "Library AI", subtitle: "Organize highlights & notes", icon: "books.vertical", isBase44Agent: true),
                AssistantAgentOption(id: "theological_guide", name: "Theological Guide", subtitle: "Deep Scripture exegesis", icon: "graduationcap", isBase44Agent: true),
                AssistantAgentOption(id: "prayer_reflector", name: "Prayer Reflector", subtitle: "Guided prayer & reflection", icon: "heart.text.square", isBase44Agent: true),
                AssistantAgentOption(id: "reading_planner", name: "Reading Planner", subtitle: "Custom Bible study plans", icon: "map", isBase44Agent: true),
                AssistantAgentOption(id: "verse_companion", name: "Verse Companion", subtitle: "Daily encouragement", icon: "sun.max", isBase44Agent: true)
            ]
        }
    }

    private var quickPrompts: [(icon: String, label: String, prompt: String)] {
        switch lang {
        case .es:
            return [
                ("📖", "¿Dónde leo hoy?", "Mira mi progreso de lectura y sugiéreme qué libro de la Biblia debería enfocar esta semana con una meta práctica."),
                ("🙏", "Reflexiona sobre mis oraciones", "Reflexiona sobre mis peticiones recientes del Diario de Oración, anímame y compárteme un versículo para hoy."),
                ("📝", "Pasajes para mis estudios", "Mira mis notas de estudio y versículos subrayados, y sugiere pasajes bíblicos para profundizar en esos temas."),
                ("✨", "Devocional personal de hoy", "Escríbeme un devocional personal breve para hoy con una reflexión, una oración corta y una aplicación práctica."),
                ("💪", "Fortaleza para hoy", "Necesito ánimo y una palabra bíblica sobre fortaleza, paz y perseverancia para hoy.")
            ]
        case .pt:
            return [
                ("📖", "Onde devo ler hoje?", "Sugira qual livro da Bíblia devo ler hoje com uma meta simples para esta semana."),
                ("🙏", "Resuma minhas orações", "Reflita sobre minhas orações recentes e compartilhe um versículo de encorajamento."),
                ("✨", "Devocional de hoje", "Escreva um breve devocional pessoal com reflexão, oração e aplicação prática."),
                ("💪", "Força para hoje", "Preciso de encorajamento e um versículo sobre força e paz para hoje.")
            ]
        case .fr:
            return [
                ("📖", "Que lire aujourd'hui ?", "Suggère-moi quel livre de la Bible lire aujourd'hui avec un objectif simple pour cette semaine."),
                ("🙏", "Méditer mes prières", "Réfléchis à mes prières récentes et partage un verset encourageant pour aujourd'hui."),
                ("✨", "Méditation du jour", "Écris-moi une courte méditation personnelle avec une prière et une application pratique."),
                ("💪", "Force pour aujourd'hui", "J'ai besoin d'encouragement et d'un verset biblique sur la force et la paix.")
            ]
        case .de:
            return [
                ("📖", "Was soll ich heute lesen?", "Schlage vor, welches Bibelbuch ich heute mit einem einfachen Wochenziel lesen kann."),
                ("🙏", "Über meine Gebete nachdenken", "Reflektiere meine aktuellen Gebete und teile einen ermutigenden Bibelvers."),
                ("✨", "Heutige Andacht", "Schreibe mir eine kurze persönliche Andacht mit Gebet und praktischer Anwendung."),
                ("💪", "Kraft für heute", "Ich brauche Ermutigung und einen Bibelvers über Stärke und Frieden für heute.")
            ]
        case .en:
            return [
                ("📖", "Where do I read today?", "Look at my reading progress and suggest which Bible book I should focus on next with a simple goal for this week."),
                ("🙏", "Summarize my prayers", "Please reflect on my recent Prayer Journal entries, offer encouragement, and share a scripture that speaks to what I've been praying about."),
                ("📝", "Passages for my studies", "Look at my study notes and highlighted verses, then suggest Bible passages that go deeper into those themes."),
                ("✨", "Daily devotional", "Write me a short personal daily devotional with a reflection, a short prayer, and one practical way to live it today."),
                ("💪", "Strength for today", "I need encouragement and a Bible verse about strength and perseverance for today.")
            ]
        }
    }

    private var activeAgent: AssistantAgentOption {
        agents.first { $0.id == selectedAgentId } ?? agents[0]
    }

    var body: some View {
        VStack(spacing: 0) {
            VeritasSheetHeader(
                title: activeAgent.name,
                leadingTitle: (auth.isAuthenticated && !activeAgent.isBase44Agent) ? (es ? "Historial" : "History") : nil,
                onLeading: (auth.isAuthenticated && !activeAgent.isBase44Agent) ? { showHistory = true } : nil,
                trailingTitle: loc.s("done"),
                trailingProminent: true
            ) {
                dismiss()
            }

            // Agent Switcher Ribbon
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(agents) { ag in
                        let selected = ag.id == selectedAgentId
                        Button {
                            switchAgent(to: ag.id)
                        } label: {
                            Label(ag.name, systemImage: ag.icon)
                                .font(.caption.weight(.semibold))
                                .veritasCleanPill(
                                    prominent: selected,
                                    fill: selected ? VeritasPalette.gold : VeritasPalette.card,
                                    foreground: selected ? Color.black : VeritasPalette.foreground,
                                    horizontalPadding: 13,
                                    verticalPadding: 8
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
            }
            .background(VeritasPalette.background)

            Divider().overlay(VeritasPalette.hairline)

            if !auth.isAuthenticated {
                VStack(spacing: 16) {
                    Spacer()
                    Image("BrandIcon")
                        .resizable().scaledToFit()
                        .frame(width: 68, height: 68)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    Text(es ? "Inicia sesión para conversar con \(activeAgent.name)" : "Sign In to Chat with \(activeAgent.name)")
                        .font(.system(size: 22, weight: .semibold, design: .serif))
                        .foregroundStyle(VeritasPalette.foreground)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                    Text(es ? "Tu Guía IA lee tus oraciones, subrayados y lecturas para acompañarte de forma personal en la Palabra." : "Your AI Guide reads your prayers, highlights, and reading progress to give deeply personal guidance.")
                        .font(.subheadline)
                        .foregroundStyle(VeritasPalette.muted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            auth.showAuthSheet = true
                        }
                    } label: {
                        Text(loc.s("signIn"))
                            .font(.subheadline.weight(.bold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 24, verticalPadding: 12)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
                .background(VeritasPalette.background)
            } else {
                // Chat Messages
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(messages) { msg in
                                messageBubble(msg)
                                    .id(msg.id)
                            }

                            if messages.count <= 1 && !isSending {
                                quickPromptsSection
                            }

                            if isSending {
                                HStack(spacing: 8) {
                                    ProgressView().tint(VeritasPalette.gold)
                                    Text(es ? "\(activeAgent.name) está reflexionando..." : "\(activeAgent.name) is reflecting...")
                                        .font(.caption)
                                        .foregroundStyle(VeritasPalette.muted)
                                    Spacer()
                                }
                                .padding(.horizontal, 4)
                                .id("loading_indicator")
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: messages.count) { _, _ in
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }

                Divider().overlay(VeritasPalette.hairline)

                // Input Bar
                HStack(spacing: 10) {
                    TextField(es ? "Pregúntale a \(activeAgent.name)..." : "Ask \(activeAgent.name)...", text: $inputText, axis: .vertical)
                        .lineLimit(1...4)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

                    Button {
                        let text = inputText
                        inputText = ""
                        Task { await sendMessage(text) }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending ? VeritasPalette.muted : VeritasPalette.gold)
                    }
                    .buttonStyle(.plain)
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(VeritasPalette.background)
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .sheet(isPresented: $showHistory) { historySheet }
        .task {
            if auth.isAuthenticated {
                await bootstrapContext()
            }
        }
        .onChange(of: loc.language) { _, _ in
            // React immediately when the user switches app language!
            if messages.count <= 1 {
                messages = [defaultGreeting()]
            }
        }
    }

    private func messageBubble(_ msg: ChatMessageItem) -> some View {
        let isUser = msg.role == "user"
        return HStack {
            if isUser { Spacer(minLength: 42) }
            Text(.init(msg.content))
                .font(.subheadline)
                .lineSpacing(4)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(isUser ? VeritasPalette.gold : VeritasPalette.card)
                .foregroundStyle(isUser ? Color.black : VeritasPalette.foreground)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(isUser ? Color.clear : VeritasPalette.hairline, lineWidth: 1)
                )
            if !isUser { Spacer(minLength: 32) }
        }
    }

    private var quickPromptsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(es ? "SUGERENCIAS RÁPIDAS" : "QUICK PROMPTS")
                .font(.caption2.weight(.bold))
                .tracking(1.1)
                .foregroundStyle(VeritasPalette.muted)
                .padding(.top, 8)
            ForEach(quickPrompts, id: \.label) { qp in
                Button {
                    Task { await sendMessage(qp.prompt) }
                } label: {
                    HStack(spacing: 10) {
                        Text(qp.icon)
                        Text(qp.label)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(VeritasPalette.foreground)
                            .underline(false)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                            .foregroundStyle(VeritasPalette.gold)
                    }
                    .padding(13)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var historySheet: some View {
        VStack(spacing: 0) {
            VeritasSheetHeader(
                title: es ? "Conversaciones Anteriores" : "Past Conversations",
                trailingTitle: loc.s("done"),
                trailingProminent: true
            ) {
                showHistory = false
            }
            Divider().overlay(VeritasPalette.hairline)
            List {
                Button {
                    activeConversationId = nil
                    messages = [defaultGreeting()]
                    showHistory = false
                } label: {
                    Label(es ? "Nueva Conversación" : "New Conversation", systemImage: "plus.bubble")
                        .foregroundStyle(VeritasPalette.gold)
                }

                ForEach(savedConversations) { conv in
                    Button {
                        activeConversationId = conv.id
                        messages = conv.messages ?? [defaultGreeting()]
                        showHistory = false
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(conv.title ?? (es ? "Conversación" : "Conversation"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(VeritasPalette.foreground)
                            if let summary = conv.summary {
                                Text(summary).font(.caption).foregroundStyle(VeritasPalette.muted).lineLimit(2)
                            }
                        }
                    }
                }
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
    }

    private func defaultGreeting() -> ChatMessageItem {
        let name = profileSync.resolvedFirstName(fallback: loc.s("beloved"))
        let text: String
        switch lang {
        case .es:
            text = activeAgent.isBase44Agent
                ? "Paz contigo, **\(name)**. Soy tu **\(activeAgent.name)** — \(activeAgent.subtitle.lowercased()). ¿Cómo puedo servirte hoy?"
                : "Paz contigo, **\(name)**. Soy tu **Guía Veritas**, tu compañero fiel en la Palabra del Padre. ¿Qué hay hoy en tu corazón?"
        case .pt:
            text = "A paz esteja contigo, **\(name)**. Sou seu **\(activeAgent.name)**. Como posso servir você na Palavra hoje?"
        case .fr:
            text = "Que la paix soit avec vous, **\(name)**. Je suis votre **\(activeAgent.name)**. Comment puis-je vous accompagner aujourd'hui ?"
        case .de:
            text = "Friede sei mit dir, **\(name)**. Ich bin dein **\(activeAgent.name)**. Wie darf ich dich heute im Wort begleiten?"
        case .en:
            text = activeAgent.isBase44Agent
                ? "Peace be with you, **\(name)**. I am your **\(activeAgent.name)** — \(activeAgent.subtitle.lowercased()). How can I serve you today?"
                : "Peace be with you, **\(name)**. I am your **Veritas Guide** — your faithful spiritual companion in God's Word. What is on your heart today?"
        }
        return ChatMessageItem(role: "assistant", content: text, created_at: ISO8601DateFormatter().string(from: Date()))
    }

    private func switchAgent(to id: String) {
        selectedAgentId = id
        activeAgentConvId = nil
        activeConversationId = nil
        messages = [defaultGreeting()]
    }

    private func bootstrapContext() async {
        messages = [defaultGreeting()]
        async let pTask: [PrayerEntry] = (try? Base44Client.shared.listEntities("PrayerJournal", sort: "-created_date", limit: 5)) ?? []
        async let nTask: [StudyNote] = (try? Base44Client.shared.listEntities("StudyNote", sort: "-created_date", limit: 6)) ?? []
        async let hTask: [UserHighlight] = (try? Base44Client.shared.listEntities("UserHighlight", sort: "-created_date", limit: 10)) ?? []
        async let rTask: [ReadingProgressItem] = (try? Base44Client.shared.listEntities("ReadingProgress", sort: "-completed_at", limit: 20)) ?? []
        async let cTask: [VeritasAIConversationItem] = (try? Base44Client.shared.listEntities("VeritasAIConversation", sort: "-last_message_at", limit: 30)) ?? []

        let (prayers, notes, highlights, reading, convs) = await (pTask, nTask, hTask, rTask, cTask)
        savedConversations = convs

        var parts: [String] = []
        parts.append("User: \(profileSync.resolvedDisplayName(fallback: loc.s("beloved"))) | Preferred Language: \(loc.language.label)")
        if !prayers.isEmpty {
            parts.append("Recent Prayers: " + prayers.map { "[\($0.mood ?? "grateful")] \($0.prayer_text.prefix(120))" }.joined(separator: " | "))
        }
        if !notes.isEmpty {
            parts.append("Recent Study Notes: " + notes.map { "\"\($0.title)\": \($0.content.prefix(120))" }.joined(separator: " | "))
        }
        if !highlights.isEmpty {
            parts.append("Recent Highlights: " + highlights.map(\.verse_ref).joined(separator: ", "))
        }
        if !reading.isEmpty {
            parts.append("Recent Reading: " + reading.prefix(10).map { "\($0.book) \($0.chapter)" }.joined(separator: ", "))
        }
        userContextBlock = parts.joined(separator: "\n")
    }

    private func sendMessage(_ rawText: String) async {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isSending else { return }

        let now = ISO8601DateFormatter().string(from: Date())
        let userMsg = ChatMessageItem(role: "user", content: trimmed, created_at: now)
        messages.append(userMsg)
        isSending = true
        defer { isSending = false }

        // If a specialized Base44 Agent is selected, send explicit language instruction along with user's message
        if activeAgent.isBase44Agent {
            do {
                let convId: String
                if let existing = activeAgentConvId {
                    convId = existing
                } else {
                    let created = try await Base44Client.shared.createAgentConversation(agentName: activeAgent.id, title: "\(activeAgent.name) iOS Session")
                    activeAgentConvId = created.id
                    convId = created.id
                }
                let priorCount = messages.count
                let langScopedInput = "[Language: \(loc.language.label) — please respond strictly in \(loc.language.label)]\n\(trimmed)"
                try await Base44Client.shared.sendAgentMessage(conversationId: convId, content: langScopedInput)

                for _ in 0..<20 {
                    try? await Task.sleep(nanoseconds: 900_000_000)
                    let state = try await Base44Client.shared.getAgentConversation(conversationId: convId)
                    if let agentMsgs = state.messages,
                       let lastAssistant = agentMsgs.last(where: { $0.role == "assistant" && !($0.content ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
                       let replyText = lastAssistant.content,
                       agentMsgs.count >= 2 {
                        let reply = ChatMessageItem(role: "assistant", content: replyText, created_at: ISO8601DateFormatter().string(from: Date()))
                        if messages.count == priorCount {
                            messages.append(reply)
                            return
                        }
                    }
                }
            } catch {
                // Fall back to InvokeLLM with strict localized persona
            }
        }

        let historyText = messages.suffix(10).map { "\($0.role == "user" ? "User" : activeAgent.name): \($0.content)" }.joined(separator: "\n\n")
        let prompt = """
        CRITICAL: You MUST respond 100% in \(loc.language.label). Never reply in English if the active language is \(loc.language.label).
        You are \(activeAgent.name) (\(activeAgent.subtitle)) inside the Lux Veritas Bible app.
        Speak with warmth, wisdom, and fatherly gentleness. Always refer to God as Father ("Padre" in Spanish). Use natural scripture references in \(loc.language.label). Keep responses concise (under 220 words) unless depth is needed.

        User Spiritual Context:
        \(userContextBlock)

        Conversation:
        \(historyText)

        \(activeAgent.name) (\(loc.language.label)):
        """

        do {
            let replyText = try await Base44Client.shared.invokeLLM(prompt: prompt)
            let cleaned = replyText.trimmingCharacters(in: .whitespacesAndNewlines)
            let fallbackMsg = es
                ? "Paz contigo, amado. Intenta hacer tu pregunta de nuevo en un momento."
                : "Peace be with you, beloved. Please try asking again in a moment."
            let assistantMsg = ChatMessageItem(
                role: "assistant",
                content: cleaned.isEmpty ? fallbackMsg : cleaned,
                created_at: ISO8601DateFormatter().string(from: Date())
            )
            messages.append(assistantMsg)
            await persistGuideConversation()
        } catch {
            let errMsg = es
                ? "Amado, hubo una breve pausa en la conexión. Por favor intenta nuevamente."
                : "Beloved, a brief connection hiccup occurred. Please try once more."
            messages.append(ChatMessageItem(
                role: "assistant",
                content: errMsg,
                created_at: ISO8601DateFormatter().string(from: Date())
            ))
        }
    }

    private func persistGuideConversation() async {
        guard !activeAgent.isBase44Agent else { return }
        let now = ISO8601DateFormatter().string(from: Date())
        let firstUser = messages.first(where: { $0.role == "user" })?.content ?? (es ? "Guía Espiritual" : "Spiritual Guidance")
        let title = String(firstUser.prefix(48))
        let msgDicts: [[String: Any]] = messages.map { [
            "role": $0.role,
            "content": $0.content,
            "created_at": $0.created_at ?? now
        ] }
        let payload: [String: Any] = [
            "title": title,
            "messages": msgDicts,
            "last_message_at": now
        ]
        if let id = activeConversationId {
            let _: VeritasAIConversationItem? = try? await Base44Client.shared.updateEntity("VeritasAIConversation", id: id, data: payload)
        } else if let created: VeritasAIConversationItem = try? await Base44Client.shared.createEntity("VeritasAIConversation", data: payload) {
            activeConversationId = created.id
            savedConversations.insert(created, at: 0)
        }
    }
}
