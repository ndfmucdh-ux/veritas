import SwiftUI

struct ContentView: View {
    @ObservedObject var theme = ThemeManager.shared
    @ObservedObject var pushManager = PushManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var loc = LocalizationManager.shared

    @State private var showSplash: Bool = true
    @State private var dismissSplash: Bool = false

    // Choreographed 4-stage luxury splash states
    @State private var emblemVisible: Bool = false
    @State private var rippleExpanded: Bool = false
    @State private var sheenOffset: CGFloat = -160
    @State private var titleRevealed: Bool = false
    @State private var bylineRevealed: Bool = false
    @State private var taglineRevealed: Bool = false

    var body: some View {
        ZStack {
            if !showSplash {
                MainTabView(router: router)
                    .transition(.opacity)
            } else {
                cinematicSplashOverlay
                    .scaleEffect(dismissSplash ? 1.04 : 1.0)
                    .opacity(dismissSplash ? 0.0 : 1.0)
                    .zIndex(99)
                    .onAppear {
                        runSplashChoreography()
                    }
            }
        }
        .preferredColorScheme(theme.preferredColorScheme)
        .onChange(of: pushManager.pendingDeepLinkURL) { _, url in
            if let url {
                handleDeepLink(url)
                pushManager.pendingDeepLinkURL = nil
            }
        }
    }

    // MARK: - World-Class Editorial Veritas Splash Screen

    private var cinematicSplashOverlay: some View {
        let goldLight = Color(hex: "#F3DBA8")
        let goldMid   = Color(hex: "#E0BD7D")
        let goldDeep  = Color(hex: "#8F6B32")

        return ZStack {
            LinearGradient(
                colors: [Color(hex: "#0D0B09"), Color(hex: "#181410"), Color(hex: "#0D0B09")],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [
                    goldMid.opacity(emblemVisible ? 0.22 : 0.04),
                    goldDeep.opacity(emblemVisible ? 0.08 : 0.0),
                    Color.clear
                ],
                center: .center,
                startRadius: 10,
                endRadius: 270
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                ZStack {
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .stroke(
                            LinearGradient(colors: [goldLight.opacity(0.65), goldMid.opacity(0.25)], startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1.0
                        )
                        .frame(width: 116, height: 116)
                        .scaleEffect(rippleExpanded ? 1.62 : 0.96)
                        .opacity(rippleExpanded ? 0.0 : 0.75)

                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(goldMid.opacity(emblemVisible ? 0.24 : 0.0), lineWidth: 1)
                        .frame(width: 132, height: 132)
                        .scaleEffect(emblemVisible ? 1.0 : 0.92)

                    Image("BrandIcon")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 112, height: 112)
                        .overlay(
                            LinearGradient(
                                colors: [Color.clear, goldLight.opacity(0.42), Color.clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            .frame(width: 64, height: 180)
                            .rotationEffect(.degrees(28))
                            .offset(x: sheenOffset)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .stroke(
                                    LinearGradient(
                                        colors: [goldLight.opacity(0.85), goldMid.opacity(0.45), goldDeep.opacity(0.7)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1.4
                                )
                        )
                        .shadow(color: goldMid.opacity(emblemVisible ? 0.28 : 0.08), radius: 32)
                }
                .scaleEffect(emblemVisible ? 1.0 : 0.96)
                .opacity(emblemVisible ? 1.0 : 0.85)

                Text("VERITAS")
                    .font(.system(size: 30, weight: .semibold, design: .serif))
                    .tracking(titleRevealed ? 8.0 : 13.0)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "#FBF3E4"), Color(hex: "#DFC391")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .opacity(titleRevealed ? 1.0 : 0.0)
                    .offset(y: titleRevealed ? 0 : 12)
                    .padding(.top, 28)

                HStack(spacing: 12) {
                    Rectangle()
                        .fill(LinearGradient(colors: [Color.clear, goldMid.opacity(0.65)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 44, height: 1)
                        .scaleEffect(x: bylineRevealed ? 1.0 : 0.01, anchor: .trailing)

                    HStack(spacing: 7) {
                        Text("by")
                            .font(.system(size: 13, design: .serif).italic())
                            .foregroundStyle(Color(hex: "#B8AEA0"))
                        Image("AwakenLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(height: 22)
                            .opacity(0.95)
                    }
                    .opacity(bylineRevealed ? 1.0 : 0.0)

                    Rectangle()
                        .fill(LinearGradient(colors: [goldMid.opacity(0.65), Color.clear], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 44, height: 1)
                        .scaleEffect(x: bylineRevealed ? 1.0 : 0.01, anchor: .leading)
                }
                .padding(.top, 14)

                Spacer()

                VStack(spacing: 6) {
                    Text(loc.language == .es ? "LA PALABRA VIVA" : "THE LIVING WORD")
                        .font(.system(size: 10, weight: .semibold, design: .serif))
                        .tracking(4.2)
                        .foregroundStyle(goldMid.opacity(0.75))
                }
                .opacity(taglineRevealed ? 1.0 : 0.0)
                .offset(y: taglineRevealed ? 0 : 6)
                .padding(.bottom, 48)
            }
        }
    }

    private func runSplashChoreography() {
        withAnimation(.easeOut(duration: 0.58)) {
            emblemVisible = true
        }
        withAnimation(.easeOut(duration: 1.1)) {
            rippleExpanded = true
        }
        withAnimation(.easeInOut(duration: 0.85).delay(0.16)) {
            sheenOffset = 180
        }
        withAnimation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.65).delay(0.20)) {
            titleRevealed = true
        }
        withAnimation(.easeOut(duration: 0.50).delay(0.46)) {
            bylineRevealed = true
        }
        withAnimation(.easeOut(duration: 0.44).delay(0.68)) {
            taglineRevealed = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.50) {
            withAnimation(.easeInOut(duration: 0.38)) {
                dismissSplash = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
                withAnimation(.easeOut(duration: 0.24)) {
                    showSplash = false
                }
            }
        }
    }

    private func handleDeepLink(_ url: URL) {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let items = components?.queryItems ?? []

        if items.contains(where: { $0.name == "access_token" || $0.name == "token" }) {
            Task { await AuthManager.shared.handleOAuthCallback(url) }
            return
        }

        let path = url.path.lowercased()
        if path.contains("read") {
            let book = items.first(where: { $0.name == "book" })?.value ?? router.readerBook
            let chapter = Int(items.first(where: { $0.name == "chapter" })?.value ?? "") ?? router.readerChapter
            let verse = Int(items.first(where: { $0.name == "verse" })?.value ?? "")
            router.openPassage(book: book, chapter: chapter, verse: verse)
        } else if path.contains("prayer") {
            router.openFeature(.prayerJournal)
        } else if path.contains("plan") {
            router.openPlans()
        } else if path.contains("study") {
            router.openFeature(.studyCenter)
        } else if path.contains("community") {
            router.openCommunity()
        } else if path.contains("discover") {
            router.selectedTab = .discover
        } else if path.contains("library") || path.contains("notes") {
            router.openNotes()
        } else if path.contains("profile") {
            router.selectedTab = .you
        }
    }
}
