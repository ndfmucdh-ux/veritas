import SwiftUI

/// World-Class Contemporary Plans Experience:
/// - Clean editorial `Plans` header + frosted glass Search & New Plan buttons
/// - Horizontal pill tabs: `My Plans | Find Plans | Saved | Completed`
/// - Vibrant 1:1 subject-matched cover artwork rows with sleek slim progress bars
/// - Full-bleed edge-to-edge subject-matched Hero Header inside Plan Detail with Day Strip & AI Devotional
struct PlansView: View {
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var loc = LocalizationManager.shared

    enum PlansSegment: String, CaseIterable, Identifiable {
        case myPlans
        case findPlans
        case saved
        case completed

        var id: String { rawValue }
    }

    @State private var activeSegment: PlansSegment = .myPlans
    @State private var myPlans: [DevotionalPlanItem] = []
    @State private var startedPlanTitles: Set<String> = []
    @State private var savedPlanTitles: Set<String> = []
    @State private var completedDaysByPlan: [String: Set<Int>] = [:]
    @State private var creatingPlanTitles: Set<String> = []

    // Inline Search
    @State private var showSearchBar: Bool = false
    @State private var searchQuery: String = ""

    // Filters inside Find Plans
    @State private var langFilter: String = ""
    @State private var categoryFilter: String = "all"

    // Navigation & Sheets
    @State private var pushedPlan: PresetPlan? = nil
    @State private var showCreateCustom: Bool = false
    @State private var customTitle: String = ""
    @State private var customDesc: String = ""
    @State private var customDays: Int = 21
    @State private var customCategory: String = "general"
    @State private var customPhotoId: String = "scripture"
    @State private var customVisibility: String = "private" // private | friends
    @State private var planVisibilityByTitle: [String: String] = [:]
    @State private var isCreatingCustom: Bool = false

    // AI Devotional cache
    @State private var generatingDayId: Int? = nil
    @State private var aiDevosByDay: [String: GeneratedDevotional] = [:]

    private var es: Bool { loc.language == .es }

    private var effectiveLangFilter: String {
        if !langFilter.isEmpty { return langFilter }
        return loc.language == .es ? "es" : "en"
    }

    private var languageMatchedPlans: [PresetPlan] {
        let code = loc.language == .es ? "es" : "en"
        return BibleCatalog.presetPlans.filter { $0.lang == code }
    }

    private var categories: [(id: String, label: String, icon: String)] {
        [
            ("all", loc.s("all"), "square.grid.2x2"),
            ("new_believer", loc.s("newBeliever"), "leaf"),
            ("general", loc.s("general"), "book.closed"),
            ("men", loc.s("men"), "shield"),
            ("women", loc.s("women"), "heart"),
            ("youth", loc.s("youth"), "bolt"),
            ("marriage", loc.s("marriage"), "sparkles"),
            ("kids", loc.s("kids"), "star")
        ]
    }

    /// Converts any user-created Base44 DevotionalPlanItem into a full, tappable PresetPlan with subject-matched artwork.
    private func resolveCustomPlan(_ custom: DevotionalPlanItem) -> PresetPlan {
        if let matched = BibleCatalog.presetPlans.first(where: { $0.title.caseInsensitiveCompare(custom.title) == .orderedSame }) {
            return matched
        }
        let cat = custom.category ?? "general"
        let photo = Self.defaultPhoto(forCategory: cat, title: custom.title)
        let accent = Self.defaultAccent(forCategory: cat)
        let totalDays = max(custom.duration_days ?? 7, 1)
        let previewCount = min(totalDays, 7)
        let starterVerses = ["John 1:1-14", "Psalms 23:1-6", "Romans 8:28-39", "Philippians 4:6-9", "Proverbs 3:5-6", "Isaiah 40:28-31", "Matthew 11:28-30"]
        let generatedDays: [PresetPlanDay] = (1...previewCount).map { d in
            let vRef = starterVerses[(d - 1) % starterVerses.count]
            return PresetPlanDay(
                day: d,
                title: es ? "Día \(d): \(custom.title)" : "Day \(d): \(custom.title)",
                verses: [vRef],
                devotional: (custom.description?.isEmpty == false)
                    ? custom.description!
                    : (es ? "Medita hoy en la Escritura propuesta, anota lo que Dios habla a tu corazón y ora con gratitud." : "Meditate on today's passage, journal what God highlights to your heart, and respond in unhurried prayer."),
                prayer: es
                    ? "Padre, abre mis ojos a las maravillas de Tu Palabra hoy y guía mis pasos en Tu paz. Amén."
                    : "Father, open my eyes to the wonder of Your Word today and guide every step in Your peace. Amen."
            )
        }
        let words = custom.title.split(separator: " ")
        let cover = words.count >= 2 ? "\(words[0].uppercased())\n\(words[1].uppercased())" : custom.title.uppercased()
        return PresetPlan(
            title: custom.title,
            description: custom.description?.isEmpty == false ? custom.description! : (es ? "Plan devocional personalizado" : "Personal devotional reading plan"),
            durationDays: totalDays,
            category: cat,
            lang: es ? "es" : "en",
            icon: "book.pages.fill",
            photo: photo,
            accentHex: accent,
            coverLabel: cover,
            days: generatedDays
        )
    }

    private static func defaultPhoto(forCategory cat: String, title: String) -> String {
        switch cat {
        case "men": return "mountains"
        case "women": return "lily"
        case "youth": return "sunrise"
        case "marriage": return "marriage_warm"
        case "kids": return "wheat"
        case "new_believer": return "forest"
        default: return VeritasPhotoCatalog.photoId(for: title)
        }
    }

    private static func defaultAccent(forCategory cat: String) -> String {
        switch cat {
        case "men": return "#B58D43"
        case "women": return "#C97A7E"
        case "youth": return "#D97F3E"
        case "marriage": return "#B86E58"
        case "kids": return "#D49B35"
        case "new_believer": return "#4E7A56"
        default: return "#3C7EA6"
        }
    }

    /// Truly custom (non-preset) user plans, deduplicated so every row in My Plans is tappable & revamped!
    private var uniqueCustomPlans: [PresetPlan] {
        let presetTitles = Set(BibleCatalog.presetPlans.map { $0.title.lowercased() })
        var seen = Set<String>()
        var result: [PresetPlan] = []
        for item in myPlans {
            let key = item.title.lowercased()
            if !presetTitles.contains(key) && !seen.contains(key) {
                seen.insert(key)
                result.append(resolveCustomPlan(item))
            }
        }
        return filterBySearch(result)
    }

    /// Active plans in My Plans: combines custom plans + started preset plans (always tappable & subject-matched!).
    private var activePresetPlans: [PresetPlan] {
        let langPlans = languageMatchedPlans
        let started = BibleCatalog.presetPlans.filter { plan in
            let done = completedDaysByPlan[plan.title]?.count ?? 0
            let isCompleted = !plan.days.isEmpty && done >= plan.days.count
            return (startedPlanTitles.contains(plan.title) || done > 0) && !isCompleted
        }
        let combined = uniqueCustomPlans + started
        let baseList = combined.isEmpty ? Array(langPlans.prefix(6)) : combined
        return filterBySearch(baseList)
    }

    private var isShowingDefaultStarters: Bool {
        let started = BibleCatalog.presetPlans.filter { plan in
            let done = completedDaysByPlan[plan.title]?.count ?? 0
            let isCompleted = !plan.days.isEmpty && done >= plan.days.count
            return (startedPlanTitles.contains(plan.title) || done > 0) && !isCompleted
        }
        return started.isEmpty && uniqueCustomPlans.isEmpty
    }

    private var findPlansList: [PresetPlan] {
        let base = BibleCatalog.presetPlans.filter { plan in
            let langMatch = (effectiveLangFilter == "all") || (plan.lang == effectiveLangFilter)
            let catMatch = (categoryFilter == "all") || (plan.category == categoryFilter)
            return langMatch && catMatch
        }
        return filterBySearch(base)
    }

    private var savedPlansList: [PresetPlan] {
        let base = BibleCatalog.presetPlans.filter { savedPlanTitles.contains($0.title) }
        return filterBySearch(base)
    }

    private var completedPlansList: [PresetPlan] {
        let base = BibleCatalog.presetPlans.filter { plan in
            let done = completedDaysByPlan[plan.title]?.count ?? 0
            return !plan.days.isEmpty && done >= plan.days.count
        }
        return filterBySearch(base)
    }

    private func filterBySearch(_ plans: [PresetPlan]) -> [PresetPlan] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return plans }
        return plans.filter {
            $0.title.localizedCaseInsensitiveContains(q) ||
            $0.description.localizedCaseInsensitiveContains(q) ||
            localizedCategoryLabel($0.category).localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                headerRow

                if showSearchBar {
                    searchBarField
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                segmentPillBar

                switch activeSegment {
                case .myPlans:
                    myPlansContent
                case .findPlans:
                    findPlansContent
                case .saved:
                    savedPlansContent
                case .completed:
                    completedPlansContent
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 130)
        }
        .veritasHideScrollEdgeEffects()
        .background(VeritasPalette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(item: $pushedPlan) { plan in
            PlanDetailScreen(
                plan: plan,
                completedDays: completedDaysByPlan[plan.title] ?? [],
                isStarted: startedPlanTitles.contains(plan.title) || !(completedDaysByPlan[plan.title]?.isEmpty ?? true),
                isSaved: savedPlanTitles.contains(plan.title),
                isSharedWithFriends: planVisibilityByTitle[plan.title] == "friends",
                generatingDayId: generatingDayId,
                aiDevosByDay: aiDevosByDay,
                onStartPlan: { startPlan(plan) },
                onToggleSave: { toggleSavePlan(plan) },
                onToggleVisibility: { togglePlanVisibility(plan) },
                onToggleDay: { day in toggleDayComplete(plan: plan, day: day) },
                onGenerateAI: { day in
                    Task { await generateAIDevotional(plan: plan, day: day) }
                },
                onOpenVerse: { ref in
                    pushedPlan = nil
                    router.openVerseRef(ref)
                }
            )
        }
        .sheet(isPresented: $showCreateCustom) {
            createCustomPlanSheet
        }
        .onAppear {
            if langFilter.isEmpty {
                langFilter = loc.language == .es ? "es" : "en"
            }
            consumePendingPlanOpen()
        }
        .onChange(of: loc.language) { _, newLang in
            langFilter = newLang == .es ? "es" : "en"
        }
        .onChange(of: router.pendingOpenPlanTitle) { _, _ in
            consumePendingPlanOpen()
        }
        .task(id: auth.user?.id ?? "guest") {
            await loadMyPlans()
        }
    }

    // MARK: - Editorial Header + Search + New Plan

    private var headerRow: some View {
        HStack(alignment: .center, spacing: 10) {
            Text(loc.tabTitle("plans"))
                .font(.system(size: 34, weight: .bold, design: .serif))
                .foregroundStyle(VeritasPalette.foreground)

            Spacer()

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showSearchBar.toggle()
                    if !showSearchBar { searchQuery = "" }
                }
            } label: {
                Image(systemName: showSearchBar ? "xmark" : "magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(VeritasPalette.foreground)
                    .frame(width: 42, height: 42)
                    .background(VeritasPalette.surface)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(VeritasPalette.hairline, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("plans_search_btn")

            Button {
                if auth.isAuthenticated { showCreateCustom = true } else { auth.showAuthSheet = true }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(VeritasPalette.gold)
                    .frame(width: 42, height: 42)
                    .background(VeritasPalette.surface)
                    .clipShape(Circle())
                    .overlay(VeritasGoldPulseOverlay(isCapsule: true, intensity: 0.7))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("plans_new_btn")
        }
    }

    private var searchBarField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(VeritasPalette.muted)
            TextField(loc.s("searchPlans"), text: $searchQuery)
                .font(.subheadline)
                .foregroundStyle(VeritasPalette.foreground)
                .autocorrectionDisabled()
            if !searchQuery.isEmpty {
                Button {
                    searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(VeritasPalette.muted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(VeritasPalette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
    }

    // MARK: - Horizontal Contemporary Pill Bar (My Plans | Find Plans | Saved | Completed)

    private var segmentPillBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                segmentPill(.myPlans, title: loc.s("myPlans"), id: "plans_tab_my")
                segmentPill(.findPlans, title: loc.s("findPlans"), id: "plans_tab_find")
                segmentPill(.saved, title: loc.s("saved"), id: "plans_tab_saved")
                segmentPill(.completed, title: loc.s("completedPlans"), id: "plans_tab_completed")
            }
            .padding(.vertical, 2)
        }
    }

    private func segmentPill(_ seg: PlansSegment, title: String, id: String) -> some View {
        let active = activeSegment == seg
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.easeInOut(duration: 0.18)) {
                activeSegment = seg
            }
        } label: {
            Text(title)
                .font(.system(size: 13.5, weight: .semibold))
                .padding(.horizontal, 13)
                .padding(.vertical, 8.5)
                .background(active ? VeritasPalette.activePillBg : VeritasPalette.surface)
                .foregroundStyle(active ? VeritasPalette.activePillFg : VeritasPalette.foreground.opacity(0.86))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: - 1. My Plans Tab (100% Tappable, Deduplicated Subject-Matched Cover Artwork + Slim Progress Bars)

    @ViewBuilder
    private var myPlansContent: some View {
        if isShowingDefaultStarters {
            HStack {
                Text(loc.s("recommendedForYou"))
                    .font(.caption.weight(.semibold))
                    .tracking(1.2)
                    .foregroundStyle(VeritasPalette.muted)
                Spacer()
                Button {
                    withAnimation { activeSegment = .findPlans }
                } label: {
                    Text("\(loc.s("viewAll")) ›")
                        .font(.caption.weight(.semibold))
                        .underline(false)
                        .foregroundStyle(VeritasPalette.gold)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
        }

        LazyVStack(spacing: 16) {
            ForEach(Array(activePresetPlans.enumerated()), id: \.element.id) { idx, plan in
                let done = completedDaysByPlan[plan.title]?.count ?? 0
                let total = max(plan.days.count, 1)
                let progress = Double(done) / Double(total)
                let showBar = done > 0 || startedPlanTitles.contains(plan.title)
                let isFriendsMode = planVisibilityByTitle[plan.title] == "friends"

                Button {
                    pushedPlan = plan
                } label: {
                    HStack(spacing: 15) {
                        PlanCoverArtwork(plan: plan, size: 76, cornerRadius: 14)

                        VStack(alignment: .leading, spacing: 7) {
                            HStack(spacing: 6) {
                                Text(plan.title)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(VeritasPalette.foreground)
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(2)
                                    .underline(false)
                                if isFriendsMode {
                                    Image(systemName: "person.2.fill")
                                        .font(.caption2)
                                        .foregroundStyle(VeritasPalette.gold)
                                }
                            }

                            if showBar {
                                planProgressBar(progress: max(progress, 0.10))
                                Text("\(loc.s("dayOf")) \(min(done + 1, plan.durationDays)) \(loc.s("ofWord")) \(plan.durationDays)")
                                    .font(.caption)
                                    .foregroundStyle(VeritasPalette.muted)
                                    .underline(false)
                            } else {
                                Text("\(plan.durationDays) \(loc.s("days")) · \(localizedCategoryLabel(plan.category))")
                                    .font(.caption)
                                    .foregroundStyle(VeritasPalette.muted)
                                    .underline(false)
                            }
                        }

                        Spacer(minLength: 4)

                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(VeritasPalette.muted.opacity(0.6))
                    }
                    .padding(10)
                    .background(VeritasPalette.card.opacity(0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(VeritasPalette.hairline.opacity(0.65), lineWidth: 1))
                    .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("plan_row_\(idx)")
            }
        }
    }

    // MARK: - 2. Find Plans Tab (Featured Hero Carousel + Audience Filter + Bookmarkable List)

    @ViewBuilder
    private var findPlansContent: some View {
        // Featured Full-Bleed Subject Hero Carousel
        if searchQuery.trimmingCharacters(in: .whitespaces).isEmpty && categoryFilter == "all" {
            VStack(alignment: .leading, spacing: 10) {
                Text(loc.s("featuredPlans"))
                    .font(.caption.weight(.semibold))
                    .tracking(1.3)
                    .foregroundStyle(VeritasPalette.muted)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(findPlansList.prefix(5)) { plan in
                            Button {
                                pushedPlan = plan
                            } label: {
                                ZStack(alignment: .bottomLeading) {
                                    if let urlStr = VeritasPhotoCatalog.urls[plan.photo] {
                                        CachedPhotoBackground(urlString: urlStr, grayscale: false, contrast: 1.05)
                                    } else {
                                        Color(hex: plan.accentHex)
                                    }

                                    LinearGradient(
                                        colors: [Color.black.opacity(0.08), Color.black.opacity(0.32), Color.black.opacity(0.84)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )

                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack {
                                            Text("\(plan.durationDays) \(loc.s("days").uppercased())")
                                                .font(.caption2.weight(.bold))
                                                .tracking(1.0)
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 4)
                                                .background(.ultraThinMaterial)
                                                .foregroundStyle(Color.white)
                                                .clipShape(Capsule())
                                            Spacer()
                                        }
                                        Spacer()
                                        Text(plan.title)
                                            .font(.system(size: 20, weight: .bold, design: .serif))
                                            .foregroundStyle(Color.white)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                        Text(plan.description)
                                            .font(.caption)
                                            .foregroundStyle(Color.white.opacity(0.85))
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                    }
                                    .padding(16)
                                }
                                .frame(width: 274, height: 186)
                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }

        // Language + Topic Filter Bar
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                langChip(id: "es", label: "Español")
                langChip(id: "en", label: "English")
                langChip(id: "all", label: loc.s("all"))
                Spacer()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categories, id: \.id) { cat in
                        let active = categoryFilter == cat.id
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) { categoryFilter = cat.id }
                        } label: {
                            Label(cat.label, systemImage: cat.icon)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(active ? VeritasPalette.gold : VeritasPalette.card)
                                .foregroundStyle(active ? Color.black : VeritasPalette.foreground)
                                .clipShape(Capsule())
                                .overlay(VeritasGoldPulseOverlay(isCapsule: true, intensity: active ? 0 : 0.65))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }

        Text(loc.s("browsePlans"))
            .font(.caption.weight(.semibold))
            .tracking(1.3)
            .foregroundStyle(VeritasPalette.muted)
            .padding(.top, 2)

        LazyVStack(spacing: 14) {
            ForEach(findPlansList) { plan in
                discoverPlanRow(plan)
            }
        }
    }

    private func discoverPlanRow(_ plan: PresetPlan) -> some View {
        let isSaved = savedPlanTitles.contains(plan.title)
        return HStack(spacing: 14) {
            Button {
                pushedPlan = plan
            } label: {
                HStack(spacing: 14) {
                    PlanCoverArtwork(plan: plan, size: 74, cornerRadius: 14)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(plan.durationDays) \(loc.s("days")) · \(localizedCategoryLabel(plan.category))")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(VeritasPalette.gold)
                        Text(plan.title)
                            .font(.system(size: 16.5, weight: .semibold))
                            .foregroundStyle(VeritasPalette.foreground)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)
                        Text(plan.description)
                            .font(.caption)
                            .foregroundStyle(VeritasPalette.muted)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                toggleSavePlan(plan)
            } label: {
                Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(isSaved ? VeritasPalette.gold : VeritasPalette.muted)
                    .frame(width: 36, height: 36)
                    .background(VeritasPalette.surface)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isSaved ? loc.s("savedPlan") : loc.s("savePlan"))
        }
        .padding(.vertical, 2)
    }

    // MARK: - 3. Saved Plans Tab

    @ViewBuilder
    private var savedPlansContent: some View {
        if savedPlansList.isEmpty {
            emptyStateCard(
                icon: "bookmark.fill",
                title: loc.s("noSavedPlansTitle"),
                subtitle: loc.s("noSavedPlansSub"),
                ctaTitle: loc.s("findPlans")
            ) {
                withAnimation { activeSegment = .findPlans }
            }
        } else {
            LazyVStack(spacing: 14) {
                ForEach(savedPlansList) { plan in
                    discoverPlanRow(plan)
                }
            }
        }
    }

    // MARK: - 4. Completed Plans Tab

    @ViewBuilder
    private var completedPlansContent: some View {
        if completedPlansList.isEmpty {
            emptyStateCard(
                icon: "checkmark.seal.fill",
                title: loc.s("noCompletedPlansTitle"),
                subtitle: loc.s("noCompletedPlansSub"),
                ctaTitle: loc.s("findPlans")
            ) {
                withAnimation { activeSegment = .findPlans }
            }
        } else {
            LazyVStack(spacing: 14) {
                ForEach(completedPlansList) { plan in
                    Button {
                        pushedPlan = plan
                    } label: {
                        HStack(spacing: 14) {
                            PlanCoverArtwork(plan: plan, size: 74, cornerRadius: 14)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(plan.title)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(VeritasPalette.foreground)
                                Label(loc.s("completed"), systemImage: "checkmark.circle.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.sage)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(VeritasPalette.muted)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func emptyStateCard(icon: String, title: String, subtitle: String, ctaTitle: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundStyle(VeritasPalette.gold)
                .frame(width: 64, height: 64)
                .background(VeritasPalette.gold.opacity(0.14))
                .clipShape(Circle())
            Text(title)
                .font(.system(size: 19, weight: .semibold, design: .serif))
                .foregroundStyle(VeritasPalette.foreground)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(VeritasPalette.muted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
            Button(action: action) {
                Text(ctaTitle)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(VeritasPalette.activePillBg)
                    .foregroundStyle(VeritasPalette.activePillFg)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 18)
        .background(VeritasPalette.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(VeritasGoldPulseOverlay(cornerRadius: 20, intensity: 0.45))
    }

    /// Slim modern capsule progress bar matching Screenshot 2.
    private func planProgressBar(progress: Double) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(VeritasPalette.surfaceHigh)
                    .frame(height: 6)
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [VeritasPalette.ember, VeritasPalette.gold],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(12, geo.size.width * min(max(progress, 0.0), 1.0)), height: 6)
            }
        }
        .frame(maxWidth: 112, minHeight: 6, maxHeight: 6)
    }

    private func langChip(id: String, label: String) -> some View {
        let active = effectiveLangFilter == id
        return Button {
            withAnimation(.easeInOut(duration: 0.16)) { langFilter = id }
        } label: {
            Text(label)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(active ? VeritasPalette.gold.opacity(0.22) : VeritasPalette.card)
                .foregroundStyle(active ? VeritasPalette.gold : VeritasPalette.muted)
                .clipShape(Capsule())
                .overlay(VeritasGoldPulseOverlay(isCapsule: true, intensity: active ? 0.9 : 0.45))
        }
        .buttonStyle(.plain)
    }

    private func localizedCategoryLabel(_ cat: String) -> String {
        switch cat {
        case "new_believer": return loc.s("newBeliever")
        case "men": return loc.s("men")
        case "women": return loc.s("women")
        case "youth": return loc.s("youth")
        case "kids": return loc.s("kids")
        case "marriage": return loc.s("marriage")
        default: return loc.s("general")
        }
    }

    // MARK: - World-Class Create Custom Plan Sheet (Editorial Cover Preview, Zero Underlines, Crisp Pill Buttons)

    private var createCustomPlanSheet: some View {
        let canSave = !customTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isCreatingCustom
        let previewPlan = PresetPlan(
            title: customTitle.isEmpty ? (es ? "Tu Nuevo Plan" : "Your New Plan") : customTitle,
            description: customDesc,
            durationDays: customDays,
            category: customCategory,
            lang: es ? "es" : "en",
            icon: "book.pages.fill",
            photo: customPhotoId,
            accentHex: Self.defaultAccent(forCategory: customCategory),
            days: []
        )
        let coverChoices = ["scripture", "sunrise", "sea_boat", "mountains", "lily", "forest", "goldenhour", "pray_chapel"]

        return VStack(spacing: 0) {
            VeritasSheetHeader(
                title: loc.s("newCustomPlan"),
                leadingTitle: loc.s("cancel"),
                onLeading: { showCreateCustom = false },
                trailingTitle: isCreatingCustom ? "..." : loc.s("save"),
                trailingDisabled: !canSave,
                trailingProminent: true
            ) {
                Task { await saveNewCustomPlan() }
            }

            Divider().overlay(VeritasPalette.hairline)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    // Live Hero Cover Preview Card
                    ZStack(alignment: .bottomLeading) {
                        if let urlStr = VeritasPhotoCatalog.urls[customPhotoId] {
                            CachedPhotoBackground(urlString: urlStr, grayscale: false, contrast: 1.05)
                        } else {
                            Color(hex: previewPlan.accentHex)
                        }
                        LinearGradient(
                            colors: [Color.black.opacity(0.14), Color.black.opacity(0.82)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        VStack(alignment: .leading, spacing: 5) {
                            Text("\(customDays) \(loc.s("days").uppercased()) · \(localizedCategoryLabel(customCategory).uppercased())")
                                .font(.caption2.weight(.bold))
                                .tracking(1.1)
                                .foregroundStyle(VeritasPalette.gold)
                            Text(previewPlan.title)
                                .font(.system(size: 22, weight: .bold, design: .serif))
                                .foregroundStyle(Color.white)
                                .lineLimit(2)
                        }
                        .padding(16)
                    }
                    .frame(height: 148)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(VeritasGoldPulseOverlay(cornerRadius: 20, intensity: 0.6))

                    // Title & Description Inputs
                    VStack(alignment: .leading, spacing: 12) {
                        Text(es ? "DETALLES DEL PLAN" : "PLAN DETAILS")
                            .font(.caption.weight(.bold))
                            .tracking(1.2)
                            .foregroundStyle(VeritasPalette.muted)

                        TextField(es ? "Título (ej. Evangelio de Juan en 21 Días)" : "Plan Title (e.g. Gospel of John in 21 Days)", text: $customTitle)
                            .font(.body)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(VeritasPalette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

                        TextField(es ? "Propósito o descripción breve" : "Goal or short description", text: $customDesc, axis: .vertical)
                            .lineLimit(2...4)
                            .font(.subheadline)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(VeritasPalette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                    }

                    // Duration Presets + Stepper
                    VStack(alignment: .leading, spacing: 10) {
                        Text(es ? "DURACIÓN" : "DURATION")
                            .font(.caption.weight(.bold))
                            .tracking(1.2)
                            .foregroundStyle(VeritasPalette.muted)

                        HStack(spacing: 8) {
                            ForEach([7, 14, 21, 30], id: \.self) { d in
                                Button {
                                    customDays = d
                                } label: {
                                    Text("\(d) \(loc.s("days"))")
                                        .font(.caption.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .veritasCleanPill(prominent: customDays == d, horizontalPadding: 10, verticalPadding: 9)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Stepper("\(customDays) \(loc.s("days"))", value: $customDays, in: 3...365)
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(VeritasPalette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    // Privacy Mode: Private vs With Friends (Kingdom Family)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(es ? "PRIVACIDAD" : "PRIVACY")
                            .font(.caption.weight(.bold))
                            .tracking(1.2)
                            .foregroundStyle(VeritasPalette.muted)

                        HStack(spacing: 10) {
                            Button {
                                customVisibility = "private"
                            } label: {
                                Label(es ? "Solo para mí" : "Private", systemImage: "lock.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .veritasCleanPill(prominent: customVisibility == "private", horizontalPadding: 14, verticalPadding: 11)
                            }
                            .buttonStyle(.plain)

                            Button {
                                customVisibility = "friends"
                            } label: {
                                Label(es ? "Con Amigos" : "With Friends", systemImage: "person.2.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .veritasCleanPill(prominent: customVisibility == "friends", horizontalPadding: 14, verticalPadding: 11)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Category Pills
                    VStack(alignment: .leading, spacing: 10) {
                        Text(es ? "CATEGORÍA" : "CATEGORY")
                            .font(.caption.weight(.bold))
                            .tracking(1.2)
                            .foregroundStyle(VeritasPalette.muted)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(categories.filter { $0.id != "all" }, id: \.id) { cat in
                                    Button {
                                        customCategory = cat.id
                                        customPhotoId = Self.defaultPhoto(forCategory: cat.id, title: customTitle)
                                    } label: {
                                        Label(cat.label, systemImage: cat.icon)
                                            .font(.caption.weight(.semibold))
                                            .veritasCleanPill(prominent: customCategory == cat.id, horizontalPadding: 14, verticalPadding: 9)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Cover Artwork Selector
                    VStack(alignment: .leading, spacing: 10) {
                        Text(es ? "IMAGEN DE PORTADA" : "COVER ARTWORK")
                            .font(.caption.weight(.bold))
                            .tracking(1.2)
                            .foregroundStyle(VeritasPalette.muted)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(coverChoices, id: \.self) { pid in
                                    Button {
                                        customPhotoId = pid
                                    } label: {
                                        ZStack {
                                            if let url = VeritasPhotoCatalog.urls[pid] {
                                                CachedPhotoBackground(urlString: url, grayscale: false, contrast: 1.04)
                                            }
                                        }
                                        .frame(width: 68, height: 68)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(customPhotoId == pid ? VeritasPalette.gold : VeritasPalette.hairline, lineWidth: customPhotoId == pid ? 2.5 : 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 28)
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .presentationDetents([.large])
    }

    private func saveNewCustomPlan() async {
        let title = customTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        isCreatingCustom = true
        defer { isCreatingCustom = false }

        let desc = customDesc.trimmingCharacters(in: .whitespacesAndNewlines)
        planVisibilityByTitle[title] = customVisibility
        startedPlanTitles.insert(title)

        let payload: [String: Any] = [
            "title": title,
            "description": desc,
            "duration_days": customDays,
            "category": customCategory,
            "completed_days": []
        ]
        if auth.isAuthenticated,
           let created: DevotionalPlanItem = try? await Base44Client.shared.createEntity("DevotionalPlan", data: payload) {
            myPlans.insert(created, at: 0)
        } else {
            let localItem = DevotionalPlanItem(
                id: UUID().uuidString,
                title: title,
                description: desc,
                duration_days: customDays,
                category: customCategory,
                completed_days: [],
                created_date: ISO8601DateFormatter().string(from: Date())
            )
            myPlans.insert(localItem, at: 0)
        }
        persistLocalPlanState()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let opened = resolveCustomPlan(myPlans[0])
        customTitle = ""
        customDesc = ""
        showCreateCustom = false
        activeSegment = .myPlans
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            pushedPlan = opened
        }
    }

    private func togglePlanVisibility(_ plan: PresetPlan) {
        let next = (planVisibilityByTitle[plan.title] == "friends") ? "private" : "friends"
        planVisibilityByTitle[plan.title] = next
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        persistLocalPlanState()
    }

    // MARK: - Per-User Plan State Persistence (Started, Saved, Completed Days)

    private struct LocalPlanProgress: Codable {
        let title: String
        let days: [Int]
    }

    private struct LocalPlanMeta: Codable {
        let startedTitles: [String]
        let savedTitles: [String]
        var visibilityByTitle: [String: String]? = nil
    }

    private func consumePendingPlanOpen() {
        guard let title = router.pendingOpenPlanTitle else { return }
        router.pendingOpenPlanTitle = nil
        if let found = BibleCatalog.presetPlans.first(where: { $0.title == title }) {
            pushedPlan = found
        } else if let custom = myPlans.first(where: { $0.title == title }) {
            pushedPlan = resolveCustomPlan(custom)
        }
    }

    private func persistLocalPlanState() {
        let uid = UserProfileSyncManager.shared.activeUserKey
        let snapshot = completedDaysByPlan.map { LocalPlanProgress(title: $0.key, days: Array($0.value).sorted()) }
        let meta = [LocalPlanMeta(startedTitles: Array(startedPlanTitles).sorted(), savedTitles: Array(savedPlanTitles).sorted(), visibilityByTitle: planVisibilityByTitle)]
        let customSnapshot = myPlans
        if let firstStarted = startedPlanTitles.first {
            UserDefaults.standard.set(firstStarted, forKey: "veritas_active_plan_title_\(uid)")
        }
        Task.detached(priority: .utility) {
            await UserPersistenceActor.shared.saveEntityCache(snapshot, name: "plan_progress", userId: uid)
            await UserPersistenceActor.shared.saveEntityCache(meta, name: "plan_meta", userId: uid)
            await UserPersistenceActor.shared.saveEntityCache(customSnapshot, name: "custom_plans", userId: uid)
        }
    }

    private func loadMyPlans() async {
        let uid = UserProfileSyncManager.shared.activeUserKey
        if let cachedCustom: [DevotionalPlanItem] = await UserPersistenceActor.shared.loadEntityCache(name: "custom_plans", userId: uid) {
            myPlans = cachedCustom
        }
        if let local: [LocalPlanProgress] = await UserPersistenceActor.shared.loadEntityCache(name: "plan_progress", userId: uid) {
            var map: [String: Set<Int>] = [:]
            for item in local { map[item.title] = Set(item.days) }
            completedDaysByPlan = map
        } else {
            completedDaysByPlan = [:]
        }
        if let meta: [LocalPlanMeta] = await UserPersistenceActor.shared.loadEntityCache(name: "plan_meta", userId: uid),
           let first = meta.first {
            startedPlanTitles = Set(first.startedTitles)
            savedPlanTitles = Set(first.savedTitles)
            planVisibilityByTitle = first.visibilityByTitle ?? [:]
        } else {
            startedPlanTitles = []
            savedPlanTitles = []
            planVisibilityByTitle = [:]
        }

        guard auth.isAuthenticated else { return }
        if let list: [DevotionalPlanItem] = try? await Base44Client.shared.listEntities("DevotionalPlan", sort: "-created_date", limit: 50) {
            guard UserProfileSyncManager.shared.activeUserKey == uid else { return }
            myPlans = list
            for p in list {
                startedPlanTitles.insert(p.title)
                if let days = p.completed_days {
                    let merged = (completedDaysByPlan[p.title] ?? []).union(days)
                    completedDaysByPlan[p.title] = merged
                }
            }
            persistLocalPlanState()
        }
    }

    private func startPlan(_ plan: PresetPlan) {
        startedPlanTitles.insert(plan.title)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        persistLocalPlanState()
    }

    private func toggleSavePlan(_ plan: PresetPlan) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if savedPlanTitles.contains(plan.title) {
            savedPlanTitles.remove(plan.title)
        } else {
            savedPlanTitles.insert(plan.title)
        }
        persistLocalPlanState()
    }

    private func generateAIDevotional(plan: PresetPlan, day: PresetPlanDay) async {
        guard let ref = day.verses.first else { return }
        generatingDayId = day.day
        defer { generatingDayId = nil }
        let aiKey = "\(plan.id)_\(day.day)"
        if let res: DevotionalResponse = try? await Base44Client.shared.invokeFunction("generateDevotional", payload: [
            "verse_ref": ref,
            "category": plan.category,
            "language": loc.language.rawValue
        ]), let devo = res.devotional {
            aiDevosByDay[aiKey] = devo
        }
    }

    private func toggleDayComplete(plan: PresetPlan, day: Int) {
        startedPlanTitles.insert(plan.title)
        var set = completedDaysByPlan[plan.title] ?? []
        if set.contains(day) {
            set.remove(day)
        } else {
            set.insert(day)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        completedDaysByPlan[plan.title] = set
        persistLocalPlanState()

        guard auth.isAuthenticated else { return }
        Task {
            let latestDays = Array(completedDaysByPlan[plan.title] ?? set).sorted()
            if let existing = myPlans.first(where: { $0.title == plan.title }) {
                _ = try? await Base44Client.shared.updateEntity("DevotionalPlan", id: existing.id, data: [
                    "completed_days": latestDays
                ]) as DevotionalPlanItem
            } else {
                guard !creatingPlanTitles.contains(plan.title) else { return }
                creatingPlanTitles.insert(plan.title)
                defer { creatingPlanTitles.remove(plan.title) }
                let payload: [String: Any] = [
                    "title": plan.title,
                    "description": plan.description,
                    "duration_days": plan.durationDays,
                    "category": plan.category,
                    "completed_days": latestDays
                ]
                if let created: DevotionalPlanItem = try? await Base44Client.shared.createEntity("DevotionalPlan", data: payload) {
                    myPlans.insert(created, at: 0)
                }
            }
        }
    }
}

// MARK: - Full-Bleed Subject-Matched Plan Detail Screen

private struct PlanDetailScreen: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var loc = LocalizationManager.shared

    let plan: PresetPlan
    let completedDays: Set<Int>
    let isStarted: Bool
    let isSaved: Bool
    let isSharedWithFriends: Bool
    let generatingDayId: Int?
    let aiDevosByDay: [String: GeneratedDevotional]
    let onStartPlan: () -> Void
    let onToggleSave: () -> Void
    let onToggleVisibility: () -> Void
    let onToggleDay: (Int) -> Void
    let onGenerateAI: (PresetPlanDay) -> Void
    let onOpenVerse: (String) -> Void

    @State private var selectedDayNum: Int = 1

    private var activeDay: PresetPlanDay {
        plan.days.first(where: { $0.day == selectedDayNum }) ?? plan.days.first!
    }

    var body: some View {
        let total = max(plan.days.count, 1)
        let progress = Double(completedDays.count) / Double(total)
        let accent = Color(hex: plan.accentHex)

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                // Full-Bleed Subject-Matched Warm Color Hero Header extending behind the notch!
                ZStack(alignment: .bottomLeading) {
                    if let urlStr = VeritasPhotoCatalog.urls[plan.photo] {
                        CachedPhotoBackground(urlString: urlStr, grayscale: false, contrast: 1.05)
                            .frame(height: 330)
                    } else {
                        LinearGradient(colors: [accent, Color(hex: "#141210")], startPoint: .top, endPoint: .bottom)
                            .frame(height: 330)
                    }

                    // Warm atmospheric vignette + seamless fade into background canvas
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.32),
                            Color.black.opacity(0.18),
                            Color.black.opacity(0.68),
                            VeritasPalette.background
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    VStack(alignment: .leading, spacing: 10) {
                        // Top bar inside hero (Back + Save Bookmark)
                        HStack {
                            Button {
                                dismiss()
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(Color.white)
                                    .frame(width: 40, height: 40)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("plan_detail_back")

                            Spacer()

                            Button(action: onToggleSave) {
                                HStack(spacing: 6) {
                                    Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                                    Text(isSaved ? loc.s("savedPlan") : loc.s("savePlan"))
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 14)
                                .frame(height: 38)
                                .background(.ultraThinMaterial)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("plan_detail_save")
                        }
                        .padding(.top, VeritasSafeArea.top + 8)

                        Spacer()

                        Text("\(plan.durationDays) \(loc.s("days").uppercased())")
                            .font(.caption2.weight(.bold))
                            .tracking(1.3)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(accent.opacity(0.85))
                            .foregroundStyle(Color.white)
                            .clipShape(Capsule())

                        Text(plan.title)
                            .font(.system(size: 29, weight: .bold, design: .serif))
                            .foregroundStyle(Color.white)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(plan.description)
                            .font(.subheadline)
                            .foregroundStyle(Color.white.opacity(0.88))
                            .lineSpacing(3)
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 18)
                }
                .frame(minHeight: 330)

                // Start / Progress Card + Horizontal Day Selector
                VStack(alignment: .leading, spacing: 14) {
                    if !isStarted {
                        HStack(spacing: 10) {
                            Button(action: onStartPlan) {
                                HStack(spacing: 8) {
                                    Image(systemName: "play.fill")
                                        .font(.caption)
                                    Text(loc.s("startPlan"))
                                        .font(.subheadline.weight(.bold))
                                        .underline(false)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(VeritasPalette.activePillBg)
                                .foregroundStyle(VeritasPalette.activePillFg)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("plan_start_btn")

                            Button(action: onToggleVisibility) {
                                HStack(spacing: 6) {
                                    Image(systemName: isSharedWithFriends ? "person.2.fill" : "lock.fill")
                                        .font(.caption)
                                    Text(isSharedWithFriends
                                         ? (loc.language == .es ? "Amigos" : "Friends")
                                         : (loc.language == .es ? "Privado" : "Private"))
                                        .font(.caption.weight(.semibold))
                                        .underline(false)
                                }
                                .padding(.horizontal, 16)
                                .frame(height: 48)
                                .background(VeritasPalette.surface)
                                .foregroundStyle(isSharedWithFriends ? VeritasPalette.gold : VeritasPalette.foreground)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(VeritasPalette.hairline, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("\(completedDays.count) \(loc.s("ofWord")) \(plan.days.count) \(loc.s("completed").lowercased())")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.gold)
                                Spacer()
                                Button(action: onToggleVisibility) {
                                    Label(isSharedWithFriends
                                          ? (loc.language == .es ? "Con Amigos" : "With Friends")
                                          : (loc.language == .es ? "Privado" : "Private"),
                                          systemImage: isSharedWithFriends ? "person.2.fill" : "lock.fill")
                                        .font(.caption2.weight(.semibold))
                                        .veritasCleanPill(prominent: false, horizontalPadding: 10, verticalPadding: 5)
                                }
                                .buttonStyle(.plain)
                                Text("\(Int(progress * 100))%")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(VeritasPalette.foreground)
                            }
                            ProgressView(value: progress)
                                .tint(VeritasPalette.ember)
                        }
                        .padding(14)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(VeritasGoldPulseOverlay(cornerRadius: 16, intensity: 0.45))
                    }

                    // Day Selector Strip
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(plan.days) { day in
                                let isSelected = day.day == selectedDayNum
                                let isDone = completedDays.contains(day.day)
                                Button {
                                    withAnimation(.easeInOut(duration: 0.16)) {
                                        selectedDayNum = day.day
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        if isDone {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.caption2)
                                                .foregroundStyle(isSelected ? VeritasPalette.activePillFg : VeritasPalette.sage)
                                        }
                                        Text("\(loc.s("dayOf")) \(day.day)")
                                            .font(.caption.weight(.semibold))
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(isSelected ? VeritasPalette.activePillBg : VeritasPalette.surface)
                                    .foregroundStyle(isSelected ? VeritasPalette.activePillFg : VeritasPalette.foreground)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Active Day Editorial Devotional Card
                    dayContentCard(activeDay)
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 130)
        }
        .ignoresSafeArea(.container, edges: .top)
        .veritasHideScrollEdgeEffects()
        .background(VeritasPalette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            // Auto-select the first uncompleted day so resuming is effortless
            if let nextDay = plan.days.first(where: { !completedDays.contains($0.day) }) {
                selectedDayNum = nextDay.day
            } else if let first = plan.days.first {
                selectedDayNum = first.day
            }
        }
    }

    private func dayContentCard(_ day: PresetPlanDay) -> some View {
        let isDone = completedDays.contains(day.day)
        let aiKey = "\(plan.id)_\(day.day)"
        let aiDevo = aiDevosByDay[aiKey]

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("\(loc.s("day")) \(day.day)")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(VeritasPalette.gold)
                Spacer()
                Button {
                    onToggleDay(day.day)
                } label: {
                    Label(isDone ? loc.s("completed") : loc.s("markComplete"),
                          systemImage: isDone ? "checkmark.circle.fill" : "circle")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(isDone ? VeritasPalette.sage.opacity(0.18) : VeritasPalette.surface)
                        .foregroundStyle(isDone ? VeritasPalette.sage : VeritasPalette.foreground)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("plan_mark_day_btn")
            }

            Text(day.title)
                .font(.system(size: 23, weight: .semibold, design: .serif))
                .foregroundStyle(VeritasPalette.foreground)

            // Scripture Chips (1-tap straight to Bible Reader)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(day.verses, id: \.self) { ref in
                        Button {
                            onOpenVerse(ref)
                        } label: {
                            Label(loc.localizedBookRef(ref), systemImage: "book.open.fill")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 8)
                                .background(VeritasPalette.gold.opacity(0.16))
                                .foregroundStyle(VeritasPalette.gold)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Text(aiDevo?.reflection ?? day.devotional)
                .font(.system(size: 16, weight: .regular))
                .lineSpacing(6)
                .foregroundStyle(VeritasPalette.foreground.opacity(0.94))

            VStack(alignment: .leading, spacing: 6) {
                Label(loc.s("prayerLabel").uppercased(), systemImage: "hands.sparkles")
                    .font(.caption2.weight(.bold))
                    .tracking(1.1)
                    .foregroundStyle(VeritasPalette.gold)
                Text(aiDevo?.prayer ?? day.prayer)
                    .font(.system(size: 15, design: .serif).italic())
                    .lineSpacing(4)
                    .foregroundStyle(VeritasPalette.foreground.opacity(0.86))
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(VeritasPalette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            Button {
                onGenerateAI(day)
            } label: {
                HStack(spacing: 7) {
                    if generatingDayId == day.day {
                        ProgressView().scaleEffect(0.75)
                    } else {
                        Image(systemName: "sparkles")
                    }
                    Text(loc.s("generateAIDevo"))
                        .font(.caption.weight(.semibold))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(VeritasPalette.gold.opacity(0.16))
                .foregroundStyle(VeritasPalette.gold)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(generatingDayId == day.day)
        }
        .padding(18)
        .background(VeritasPalette.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(isDone ? VeritasPalette.sage.opacity(0.45) : VeritasPalette.hairline, lineWidth: 1)
        )
    }
}
