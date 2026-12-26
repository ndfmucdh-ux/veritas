import SwiftUI

struct SearchView: View {
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var auth = AuthManager.shared

    @State private var query: String = ""
    @State private var results: [SearchVerseResult] = []
    @State private var isSearching: Bool = false
    @State private var errorMessage: String? = nil

    private let topics = ["Peace", "Anxiety", "Strength", "Forgiveness", "Love", "Wisdom", "Healing", "Faith", "Marriage", "Guidance"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Search Bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(VeritasPalette.muted)
                    TextField("Search verses, topics, or John 3:16...", text: $query)
                        .submitLabel(.search)
                        .onSubmit { Task { await runSearch() } }
                    if !query.isEmpty {
                        Button { query = ""; results = [] } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(VeritasPalette.muted)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 48)
                .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card, intensity: 0.85)

                // Topic Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(topics, id: \.self) { topic in
                            Button(topic) {
                                query = topic
                                Task { await runSearch() }
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .foregroundStyle(VeritasPalette.foreground)
                            .veritasFullBleedButton(cornerRadius: 11, fill: VeritasPalette.card, intensity: 0.8)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if isSearching {
                    HStack(spacing: 10) {
                        ProgressView().tint(VeritasPalette.gold)
                        Text("Searching Scripture...")
                            .font(.subheadline)
                            .foregroundStyle(VeritasPalette.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                } else if let errorMessage {
                    VStack(spacing: 10) {
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundStyle(VeritasPalette.muted)
                            .multilineTextAlignment(.center)
                        if !auth.isAuthenticated {
                            Button("Sign In for AI Search") { auth.showAuthSheet = true }
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 10)
                                .background(VeritasPalette.gold)
                                .foregroundStyle(Color.black)
                                .clipShape(Capsule())
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
                } else if results.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("POPULAR VERSES")
                            .font(.caption.weight(.semibold))
                            .tracking(1.2)
                            .foregroundStyle(VeritasPalette.muted)
                        ForEach(BibleCatalog.featuredVerses) { v in
                            Button {
                                router.openPassage(book: v.book, chapter: v.chapter, verse: v.verse)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(v.ref).font(.caption.weight(.bold)).foregroundStyle(VeritasPalette.gold)
                                    Text(v.text).font(.system(size: 15, design: .serif)).foregroundStyle(VeritasPalette.foreground).multilineTextAlignment(.leading)
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card, intensity: 0.72)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    ForEach(results) { item in
                        Button {
                            router.openVerseRef(item.ref)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(item.ref)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(VeritasPalette.gold)
                                    Spacer()
                                    Text(item.translation ?? router.readerTranslation)
                                        .font(.caption2)
                                        .foregroundStyle(VeritasPalette.muted)
                                }
                                Text(item.text)
                                    .font(.system(size: 16, design: .serif))
                                    .foregroundStyle(VeritasPalette.foreground)
                                    .multilineTextAlignment(.leading)
                                if let rel = item.relevance, !rel.isEmpty {
                                    Text(rel)
                                        .font(.caption)
                                        .foregroundStyle(VeritasPalette.muted)
                                }
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(VeritasPalette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 80)
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .navigationTitle(LocalizationManager.shared.language == .es ? "Buscar en las Escrituras" : "Search Scripture")
        .navigationBarTitleDisplayMode(.large)
    }

    private static let directRefRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^((?:[1-3]\s+)?[\p{L}\s]+?)\s+(\d+)(?::(\d+))?$"#
    )

    private func runSearch() async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // Direct passage jump (supports EN/ES/PT/FR/DE accented book names like "Génesis 1:1", "João 3:16", "Römer 8:28")
        if let regex = Self.directRefRegex,
           regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)) != nil {
            router.openVerseRef(trimmed)
            return
        }

        isSearching = true
        errorMessage = nil
        defer { isSearching = false }

        do {
            let res: SearchVersesResponse = try await Base44Client.shared.invokeFunction("searchVerses", payload: [
                "query": trimmed,
                "translation": router.readerTranslation
            ])
            results = res.verses ?? []
            if results.isEmpty {
                errorMessage = "No matching verses found for \"\(trimmed)\"."
            }
        } catch {
            // Local match fallback across curated verses if unauthenticated
            let local = BibleCatalog.discoverVerses.values.flatMap { $0 }.filter {
                $0.text.localizedCaseInsensitiveContains(trimmed) ||
                $0.theme.localizedCaseInsensitiveContains(trimmed) ||
                $0.ref.localizedCaseInsensitiveContains(trimmed)
            }
            if !local.isEmpty {
                results = local.map {
                    SearchVerseResult(ref: $0.ref, book: $0.book, chapter: $0.chapter, verse: $0.verse, text: $0.text, translation: "KJV", relevance: $0.theme)
                }
            } else {
                errorMessage = auth.isAuthenticated ? error.localizedDescription : "Sign in to search the entire Bible with AI, or enter a direct reference like \"John 3:16\"."
            }
        }
    }
}
