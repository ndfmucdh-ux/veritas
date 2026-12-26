import Combine
import SwiftUI

struct PrayerJournalView: View {
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var loc = LocalizationManager.shared

    private var es: Bool { loc.language == .es }

    @State private var prayers: [PrayerEntry] = []
    @State private var isLoading: Bool = false
    @State private var selectedTab: String = "active" // active | answered
    @State private var selectedMood: String = "all"
    @State private var showNewPrayer: Bool = false
    @State private var showFocusTimer: Bool = false

    // New prayer form
    @State private var newText: String = ""
    @State private var newVerseRef: String = ""
    @State private var newMood: String = "grateful"

    // Answer note & action dialogs
    @State private var answeringPrayer: PrayerEntry? = nil
    @State private var answerNote: String = ""
    @State private var actionPrayer: PrayerEntry? = nil

    private var moods: [(id: String, label: String, icon: String)] {
        if es {
            return [
                ("all", "Todas", "sparkles"),
                ("grateful", "Gratitud", "sun.max"),
                ("interceding", "Intercesión", "hands.sparkles"),
                ("confessing", "Confesión", "drop"),
                ("celebrating", "Alabanza", "star")
            ]
        }
        return [
            ("all", "All", "sparkles"),
            ("grateful", "Grateful", "sun.max"),
            ("interceding", "Interceding", "hands.sparkles"),
            ("confessing", "Confessing", "drop"),
            ("celebrating", "Celebrating", "star")
        ]
    }

    private var filteredPrayers: [PrayerEntry] {
        prayers.filter { p in
            let isAns = p.answered == true
            let tabOK = (selectedTab == "active" && !isAns) || (selectedTab == "answered" && isAns)
            let moodOK = selectedMood == "all" || (p.mood ?? "grateful") == selectedMood
            return tabOK && moodOK
        }
    }

    var body: some View {
        VeritasPullToRefreshScrollView(showsIndicators: false) {
            await loadPrayers()
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                if !auth.isAuthenticated {
                    signInPromptCard
                } else {
                    // Full-bleed New Prayer Action + Contemporary Stats & Prayer Focus Timer Strip
                    Button {
                        showNewPrayer = true
                    } label: {
                        Label(es ? "Escribir Nueva Oración" : "Write a New Prayer", systemImage: "plus")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .veritasCleanPill(prominent: true, horizontalPadding: 18, verticalPadding: 13)
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 10) {
                        statPill(title: es ? "Activas" : "Active", count: prayers.filter { $0.answered != true }.count, color: VeritasPalette.gold)
                        statPill(title: es ? "Respondidas" : "Answered", count: prayers.filter { $0.answered == true }.count, color: VeritasPalette.sage)
                        Button {
                            showFocusTimer = true
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: "timer").font(.title3).foregroundStyle(VeritasPalette.terracotta)
                                Text(es ? "Tiempo" : "Timer")
                                    .font(.caption2.weight(.semibold))
                                    .underline(false)
                                    .foregroundStyle(VeritasPalette.foreground)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(VeritasPalette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    // Contemporary Pill Switcher (Matches Plans & Kingdom Family)
                    HStack(spacing: 8) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) { selectedTab = "active" }
                        } label: {
                            Text(es ? "Oraciones Activas" : "Active Prayers")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .veritasCleanPill(prominent: selectedTab == "active", horizontalPadding: 14, verticalPadding: 10)
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) { selectedTab = "answered" }
                        } label: {
                            Text(es ? "Respondidas" : "Answered")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .veritasCleanPill(prominent: selectedTab == "answered", horizontalPadding: 14, verticalPadding: 10)
                        }
                        .buttonStyle(.plain)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(moods, id: \.id) { m in
                                let active = selectedMood == m.id
                                Button {
                                    withAnimation(.easeInOut(duration: 0.16)) { selectedMood = m.id }
                                } label: {
                                    Label(m.label, systemImage: m.icon)
                                        .font(.caption.weight(.semibold))
                                        .veritasCleanPill(
                                            prominent: active,
                                            fill: active ? VeritasPalette.gold : VeritasPalette.card,
                                            foreground: active ? Color.black : VeritasPalette.foreground,
                                            horizontalPadding: 13,
                                            verticalPadding: 8
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if isLoading && prayers.isEmpty {
                        ProgressView().tint(VeritasPalette.gold).frame(maxWidth: .infinity).padding(.vertical, 40)
                    } else if filteredPrayers.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "hands.sparkles.fill")
                                .font(.title2)
                                .foregroundStyle(VeritasPalette.gold)
                                .frame(width: 58, height: 58)
                                .background(VeritasPalette.gold.opacity(0.14))
                                .clipShape(Circle())
                            Text(selectedTab == "active"
                                 ? (es ? "Aún no tienes oraciones activas." : "No active prayers yet.")
                                 : (es ? "Aún no hay oraciones respondidas." : "No answered prayers recorded yet."))
                                .font(.subheadline)
                                .foregroundStyle(VeritasPalette.muted)
                            Button {
                                showNewPrayer = true
                            } label: {
                                Text(es ? "Escribir una Oración" : "Write a Prayer")
                                    .font(.subheadline.weight(.semibold))
                                    .veritasCleanPill(prominent: true, horizontalPadding: 20, verticalPadding: 11)
                            }
                            .buttonStyle(.plain)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(28)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredPrayers) { p in
                                prayerCard(p)
                            }
                        }
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 134)
        }
        .veritasHideScrollEdgeEffects()
        .background(VeritasPalette.background.ignoresSafeArea())
        .navigationTitle(loc.s("prayerJournal"))
        .navigationBarTitleDisplayMode(.large)
        .task(id: auth.user?.id ?? "guest") {
            prayers = []
            await loadPrayers()
        }
        .sheet(isPresented: $showNewPrayer) { newPrayerSheet }
        .sheet(isPresented: $showFocusTimer) { PrayerTimerSheet() }
        .sheet(item: $answeringPrayer) { p in markAnsweredSheet(p) }
        .confirmationDialog(
            es ? "Opciones de Oración" : "Prayer Options",
            isPresented: Binding(get: { actionPrayer != nil }, set: { if !$0 { actionPrayer = nil } }),
            titleVisibility: .visible
        ) {
            if let p = actionPrayer {
                if p.answered != true {
                    Button(es ? "Marcar como respondida" : "Mark Answered") {
                        answerNote = ""
                        answeringPrayer = p
                        actionPrayer = nil
                    }
                }
                Button(es ? "Eliminar oración" : "Delete Prayer", role: .destructive) {
                    Task { await deletePrayer(p) }
                    actionPrayer = nil
                }
            }
            Button(loc.s("cancel"), role: .cancel) { actionPrayer = nil }
        }
    }

    private var signInPromptCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "heart.circle.fill").font(.system(size: 48)).foregroundStyle(VeritasPalette.gold)
            Text(es ? "Sincroniza tu Diario de Oración" : "Keep Your Prayer Journal Synced")
                .font(.system(size: 22, weight: .semibold, design: .serif))
                .foregroundStyle(VeritasPalette.foreground)
                .multilineTextAlignment(.center)
            Text(es ? "Inicia sesión para registrar oraciones, testimonios respondidos y sincronizarlos en tus dispositivos." : "Sign in to record prayers, track answered testimonies, and sync seamlessly with Veritas.")
                .font(.subheadline)
                .foregroundStyle(VeritasPalette.muted)
                .multilineTextAlignment(.center)
            Button {
                auth.showAuthSheet = true
            } label: {
                Text(loc.s("signIn"))
                    .font(.subheadline.weight(.bold))
                    .veritasCleanPill(prominent: true, horizontalPadding: 24, verticalPadding: 12)
            }
            .buttonStyle(.plain)
        }
        .padding(26)
        .frame(maxWidth: .infinity)
        .background(VeritasPalette.card)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
    }

    private func statPill(title: String, count: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(count)").font(.title3.weight(.bold)).foregroundStyle(color)
            Text(title).font(.caption2.weight(.semibold)).foregroundStyle(VeritasPalette.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 13)
        .background(VeritasPalette.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
    }

    private func prayerCard(_ prayer: PrayerEntry) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                Text((prayer.mood ?? "grateful").capitalized)
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(VeritasPalette.gold.opacity(0.16))
                    .foregroundStyle(VeritasPalette.gold)
                    .clipShape(Capsule())

                if let ref = prayer.verse_ref, !ref.isEmpty {
                    Button {
                        router.openVerseRef(ref)
                    } label: {
                        Label(loc.localizedBookRef(ref), systemImage: "book.open")
                            .font(.caption.weight(.semibold))
                            .underline(false)
                            .foregroundStyle(VeritasPalette.sage)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                Button {
                    actionPrayer = prayer
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(VeritasPalette.muted)
                        .frame(width: 32, height: 32)
                        .background(VeritasPalette.surface)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            Text(prayer.prayer_text)
                .font(.body)
                .foregroundStyle(VeritasPalette.foreground)
                .lineSpacing(4)

            if prayer.answered == true, let note = prayer.answered_note, !note.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(VeritasPalette.sage)
                    Text(note).font(.footnote).foregroundStyle(VeritasPalette.foreground)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(VeritasPalette.sage.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(16)
        .background(VeritasPalette.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
    }

    private var newPrayerSheet: some View {
        NavigationStack {
            Form {
                Section("Heart Posture") {
                    Picker("Mood", selection: $newMood) {
                        Text("Grateful").tag("grateful")
                        Text("Interceding").tag("interceding")
                        Text("Confessing").tag("confessing")
                        Text("Celebrating").tag("celebrating")
                    }
                    .pickerStyle(.segmented)
                }
                Section("Linked Verse (optional)") {
                    TextField("e.g. Philippians 4:6-7", text: $newVerseRef)
                }
                Section("Your Prayer") {
                    TextEditor(text: $newText)
                        .frame(minHeight: 140)
                }
            }
            .navigationTitle("New Prayer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showNewPrayer = false
                    } label: {
                        Text(loc.s("cancel"))
                            .font(.subheadline.weight(.medium))
                            .veritasCleanPill(prominent: false, horizontalPadding: 13, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await createPrayer() }
                    } label: {
                        Text(loc.s("save"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                    .disabled(newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func markAnsweredSheet(_ prayer: PrayerEntry) -> some View {
        NavigationStack {
            Form {
                Section("How did the Father answer?") {
                    TextEditor(text: $answerNote)
                        .frame(minHeight: 120)
                }
            }
            .navigationTitle("Record Testimony")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        answeringPrayer = nil
                    } label: {
                        Text(loc.s("cancel"))
                            .font(.subheadline.weight(.medium))
                            .veritasCleanPill(prominent: false, horizontalPadding: 13, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await confirmAnswered(prayer) }
                    } label: {
                        Text(loc.s("save"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private static let isoFormatter = ISO8601DateFormatter()

    private func loadPrayers() async {
        guard auth.isAuthenticated, let userId = auth.user?.id else {
            prayers = []
            return
        }
        if let cached: [PrayerEntry] = await UserPersistenceActor.shared.loadEntityCache(name: "prayers", userId: userId) {
            prayers = cached
        }
        isLoading = true
        defer { isLoading = false }
        if let list: [PrayerEntry] = try? await Base44Client.shared.listEntities("PrayerJournal", sort: "-created_date", limit: 200) {
            guard auth.user?.id == userId else { return }
            prayers = list
            await UserPersistenceActor.shared.saveEntityCache(list, name: "prayers", userId: userId)
        }
    }

    private func createPrayer() async {
        let trimmed = newText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var payload: [String: Any] = ["prayer_text": trimmed, "mood": newMood, "answered": false]
        if !newVerseRef.trimmingCharacters(in: .whitespaces).isEmpty {
            payload["verse_ref"] = newVerseRef.trimmingCharacters(in: .whitespaces)
        }
        do {
            let created: PrayerEntry = try await Base44Client.shared.createEntity("PrayerJournal", data: payload)
            prayers.insert(created, at: 0)
            if let uid = auth.user?.id {
                await UserPersistenceActor.shared.saveEntityCache(prayers, name: "prayers", userId: uid)
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            newText = ""
            newVerseRef = ""
            showNewPrayer = false
        } catch {
            // Keep the user's draft intact so prayer text is never lost on transient network failure!
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }

    private func confirmAnswered(_ prayer: PrayerEntry) async {
        let note = answerNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Answered by God's grace." : answerNote
        let now = Self.isoFormatter.string(from: Date())
        do {
            let updated: PrayerEntry = try await Base44Client.shared.updateEntity("PrayerJournal", id: prayer.id, data: [
                "answered": true, "answered_note": note, "answered_date": now
            ])
            if let idx = prayers.firstIndex(where: { $0.id == prayer.id }) {
                prayers[idx] = updated
            }
            if let uid = auth.user?.id {
                await UserPersistenceActor.shared.saveEntityCache(prayers, name: "prayers", userId: uid)
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            answeringPrayer = nil
        } catch {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }

    private func deletePrayer(_ prayer: PrayerEntry) async {
        let backup = prayers
        prayers.removeAll { $0.id == prayer.id }
        do {
            try await Base44Client.shared.deleteEntity("PrayerJournal", id: prayer.id)
            if let uid = auth.user?.id {
                await UserPersistenceActor.shared.saveEntityCache(prayers, name: "prayers", userId: uid)
            }
        } catch {
            prayers = backup
        }
    }
}

private struct PrayerTimerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var loc = LocalizationManager.shared
    @State private var durationMinutes: Int = 5
    @State private var remainingSeconds: Int = 300
    @State private var running: Bool = false

    private var es: Bool { loc.language == .es }

    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {
                Text(es ? "Estad quietos, y conoced que yo soy Dios." : "Be still, and know that I am God.")
                    .font(.system(size: 20, design: .serif).italic())
                    .foregroundStyle(VeritasPalette.muted)
                    .padding(.top, 20)

                Text(String(format: "%02d:%02d", remainingSeconds / 60, remainingSeconds % 60))
                    .font(.system(size: 64, weight: .thin, design: .monospaced))
                    .foregroundStyle(VeritasPalette.gold)

                if !running {
                    Picker("Minutes", selection: $durationMinutes) {
                        Text("3 min").tag(3)
                        Text("5 min").tag(5)
                        Text("10 min").tag(10)
                        Text("15 min").tag(15)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .onChange(of: durationMinutes) { _, mins in remainingSeconds = mins * 60 }
                }

                Button {
                    running.toggle()
                } label: {
                    Text(running ? loc.s("pause") : (es ? "Comenzar Tiempo de Oración" : "Begin Prayer Time"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(VeritasPalette.gold)
                        .foregroundStyle(Color.black)
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 32)
                Spacer()
            }
            .background(VeritasPalette.background.ignoresSafeArea())
            .navigationTitle(es ? "Temporizador de Oración" : "Prayer Focus Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Text(loc.s("done"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .task(id: running) {
                while running && remainingSeconds > 0 {
                    try? await Task.sleep(for: .seconds(1))
                    guard !Task.isCancelled, running else { break }
                    remainingSeconds -= 1
                    if remainingSeconds == 0 {
                        running = false
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
