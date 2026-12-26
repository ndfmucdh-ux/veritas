import SwiftUI

struct BibleReaderView: View {
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var audio = AudioPlayerManager.shared
    @ObservedObject var translationStore = TranslationStore.shared
    @ObservedObject var offlineBible = OfflineBibleManager.shared
    @ObservedObject var offlineAudio = OfflineAudioManager.shared
    @Environment(\.horizontalSizeClass) private var hSizeClass

    @State private var verses: [BibleVerse] = []
    @State private var parallelVerses: [BibleVerse] = []
    @State private var parallelTextByVerse: [Int: String] = [:]
    @State private var chapterRevision: Int = 0
    @State private var isLoading: Bool = true
    @State private var loadError: String? = nil
    @State private var saveNoteError: String? = nil

    // Reader typography & modes
    @AppStorage("veritas_reader_font_size") private var fontSize: Double = 19
    @AppStorage("veritas_focus_font_size") private var focusFontSize: Double = 22
    @AppStorage("veritas_reader_serif") private var useSerif: Bool = true
    @AppStorage("veritas_reader_font_style") private var fontStyle: String = "serif" // serif | sans | rounded
    @AppStorage("veritas_line_spacing") private var lineSpacingMode: String = "relaxed" // compact | relaxed | spacious
    @AppStorage("veritas_verse_numbers") private var showNumbers: Bool = true
    @AppStorage("veritas_red_letter") private var showRedLetter: Bool = true
    @AppStorage("veritas_oled_mode") private var oledMode: Bool = false
    @AppStorage("veritas_audio_autoscroll") private var audioAutoScroll: Bool = true
    @AppStorage("veritas_keep_awake") private var keepScreenAwake: Bool = true
    @AppStorage("veritas_focus_theme") private var focusThemeRaw: String = "charcoal"
    @AppStorage("veritas_focus_prose") private var focusBookProse: Bool = false
    @AppStorage("veritas_parallel_translation") private var parallelTranslation: String = "RVR1960"
    @AppStorage("veritas_show_parallel") private var showParallel: Bool = false
    @AppStorage("veritas_reader_study_mode") private var isDeepStudyMode: Bool = false

    // Real-time accurate visible verse tracking for the Golden Side Verse Rail
    @State private var currentVisibleVerse: Int = 1
    @State private var isUserScrollingRail: Bool = false
    @State private var readerViewportHeight: CGFloat = 680
    @State private var railLockUntil: Date = .distantPast

    @State private var showParallelPicker: Bool = false
    @State private var showOfflineDialog: Bool = false
    @State private var hebrewGreekVerse: BibleVerse? = nil
    @State private var showFocusChrome: Bool = true

    // Sheets & pickers
    @State private var showBookPicker: Bool = false
    @State private var showTranslationPicker: Bool = false
    @State private var showSettings: Bool = false
    @State private var selectedVerse: BibleVerse? = nil
    @State private var noteDraft: String = ""
    @State private var aiReflectionText: String? = nil
    @State private var loadingReflection: Bool = false

    // User annotations for current chapter
    @State private var highlightsByVerse: [Int: UserHighlight] = [:]
    @State private var bookmarksByVerse: [Int: BookmarkItem] = [:]
    @State private var notesByVerse: [Int: UserNote] = [:]

    // Subtle Verse Navigation Spotlight Glow + Non-Invasive Quick Action Bar
    @State private var spotlightedVerse: Int? = nil
    @State private var spotlightPulse: Bool = false
    @State private var showSpotlightToast: Bool = false
    @State private var spotlightDismissTask: Task<Void, Never>? = nil

    private var currentBook: BibleBook { BibleCatalog.book(named: router.readerBook) }

    private var activeFontDesign: Font.Design {
        switch fontStyle {
        case "sans": return .default
        case "rounded": return .rounded
        default: return useSerif ? .serif : .default
        }
    }

    private var activeLineSpacing: CGFloat {
        switch lineSpacingMode {
        case "compact": return 5
        case "spacious": return 13
        default: return 8
        }
    }

    private var activeFocusTheme: FocusPaperTheme {
        FocusPaperTheme(rawValue: focusThemeRaw) ?? .charcoal
    }

    var body: some View {
        Group {
            if router.isFocusReadingMode {
                focusReadingSurface
            } else {
                standardReaderSurface
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden(router.isFocusReadingMode && !showFocusChrome)
        .sheet(isPresented: $showBookPicker) { bookChapterPickerSheet }
        .sheet(isPresented: $showTranslationPicker) { translationPickerSheet }
        .sheet(isPresented: $showParallelPicker) { parallelTranslationPickerSheet }
        .sheet(isPresented: $showSettings) { readerSettingsSheet }
        .sheet(item: $selectedVerse) { verse in verseActionsSheet(verse) }
        .sheet(item: $hebrewGreekVerse) { verse in
            HebrewGreekWordStudySheet(
                verseRef: "\(currentBook.localizedName(loc.language)) \(router.readerChapter):\(verse.verse)",
                verseText: verse.text
            )
        }
        .confirmationDialog(
            loc.language == .es ? "Descargas Sin Conexión" : "Offline Downloads",
            isPresented: $showOfflineDialog,
            titleVisibility: .visible
        ) {
            let chSaved = offlineBible.isChapterDownloaded(translation: router.readerTranslation, bookNum: currentBook.num, chapter: router.readerChapter)
            let audSaved = offlineAudio.isChapterAudioDownloaded(translation: router.readerTranslation, bookNum: currentBook.num, chapter: router.readerChapter)

            Button(chSaved ? (loc.language == .es ? "Texto del capítulo guardado ✓" : "Chapter Text Saved ✓") : (loc.language == .es ? "Descargar texto del capítulo" : "Download Chapter Text")) {
                Task { _ = await offlineBible.downloadChapter(translation: router.readerTranslation, book: currentBook, chapter: router.readerChapter) }
            }
            Button(loc.language == .es ? "Descargar libro completo (\(currentBook.localizedName(.es)))" : "Download \(currentBook.name) Text") {
                offlineBible.downloadBook(translation: router.readerTranslation, book: currentBook)
            }
            Button(audSaved ? (loc.language == .es ? "Audio del capítulo guardado ✓" : "Chapter Audio Saved ✓") : (loc.language == .es ? "Descargar audio del capítulo" : "Download Chapter Audio")) {
                offlineAudio.downloadChapterAudio(translation: router.readerTranslation, book: currentBook, chapter: router.readerChapter, language: loc.language)
            }
            Button(loc.language == .es ? "Descargar audio de \(currentBook.localizedName(.es))" : "Download \(currentBook.name) Audio") {
                offlineAudio.downloadBookAudio(translation: router.readerTranslation, book: currentBook, language: loc.language)
            }
            Button(loc.s("cancel"), role: .cancel) {}
        }
        .task(id: "\(router.readerBook)_\(router.readerChapter)_\(router.readerTranslation)_\(auth.user?.id ?? "guest")") {
            await loadChapter()
            await loadAnnotations()
            if showParallel { await loadParallelChapter() }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = keepScreenAwake
        }
        .onChange(of: router.isFocusReadingMode) { _, active in
            UIApplication.shared.isIdleTimerDisabled = keepScreenAwake
            if active { showFocusChrome = true }
        }
        .onChange(of: keepScreenAwake) { _, awake in
            UIApplication.shared.isIdleTimerDisabled = awake
            UserProfileSyncManager.shared.persistCurrentState(syncToCloud: false)
        }
        .onChange(of: "\(fontSize)|\(focusFontSize)|\(fontStyle)|\(lineSpacingMode)|\(focusThemeRaw)|\(focusBookProse)|\(showParallel)|\(parallelTranslation)") { _, _ in
            UserProfileSyncManager.shared.persistCurrentState(syncToCloud: false)
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: - WORLD-CLASS HEIRLOOM FOCUS READING SURFACE

    private var focusReadingSurface: some View {
        let paper = activeFocusTheme
        let effectiveSize = max(16, min(36, focusFontSize))
        let effectiveLeading = activeLineSpacing + 5

        return ZStack {
            // Subtle warm paper / obsidian gradient backdrop
            LinearGradient(
                colors: [paper.background, paper.backgroundEdge],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        // Luxury Fine-Book Chapter Ornamental Header
                        VStack(spacing: 12) {
                            Text(currentBook.localizedName(loc.language).uppercased())
                                .font(.system(size: 12, weight: .semibold, design: .serif))
                                .tracking(4.2)
                                .foregroundStyle(paper.accent)

                            Text("\(router.readerChapter)")
                                .font(.system(size: 62, weight: .ultraLight, design: .serif))
                                .foregroundStyle(paper.ink)

                            HStack(spacing: 12) {
                                Rectangle().fill(paper.accent.opacity(0.5)).frame(width: 48, height: 1)
                                Text(router.readerTranslation)
                                    .font(.caption2.weight(.bold))
                                    .tracking(2.0)
                                    .foregroundStyle(paper.secondaryInk)
                                Rectangle().fill(paper.accent.opacity(0.5)).frame(width: 48, height: 1)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, showFocusChrome ? 76 : 44)
                        .padding(.bottom, 36)
                        .animation(.easeInOut(duration: 0.25), value: showFocusChrome)

                        if isLoading {
                            VStack(spacing: 14) {
                                ProgressView().tint(paper.accent)
                                Text("\(currentBook.localizedName(loc.language)) \(router.readerChapter)...")
                                    .font(.subheadline)
                                    .foregroundStyle(paper.secondaryInk)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 80)
                        } else if let loadError {
                            VStack(spacing: 14) {
                                Image(systemName: "wifi.exclamationmark")
                                    .font(.title)
                                    .foregroundStyle(paper.accent)
                                Text(loadError)
                                    .font(.subheadline)
                                    .foregroundStyle(paper.secondaryInk)
                                    .multilineTextAlignment(.center)
                                Button(loc.language == .es ? "Reintentar" : "Try Again") {
                                    Task { await loadChapter() }
                                }
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 22)
                                .padding(.vertical, 11)
                                .background(paper.accent)
                                .foregroundStyle(paper.accentForeground)
                                .clipShape(Capsule())
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 60)
                        } else if focusBookProse {
                            // Continuous fine-book prose built cleanly via AttributedString (zero recursion!)
                            Text(buildFocusProseAttributedString(paper: paper, fontSize: effectiveSize))
                                .lineSpacing(effectiveLeading)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.bottom, 38)
                        } else {
                            // Heirloom generous-margin verse typography with ornamental Drop-Cap on Verse 1
                            LazyVStack(alignment: .leading, spacing: 18) {
                                ForEach(verses) { v in
                                    focusVerseRow(v, paper: paper, fontSize: effectiveSize, lineSpacing: effectiveLeading)
                                        .id(v.verse)
                                }
                            }
                        }

                        // Quiet End-of-Chapter Ornament & Full-Bleed Chapter Controls
                        VStack(spacing: 22) {
                            HStack(spacing: 14) {
                                Rectangle().fill(paper.accent.opacity(0.35)).frame(width: 44, height: 1)
                                Image(systemName: "sparkle")
                                    .font(.caption)
                                    .foregroundStyle(paper.accent.opacity(0.8))
                                Rectangle().fill(paper.accent.opacity(0.35)).frame(width: 44, height: 1)
                            }
                            .padding(.top, 36)

                            HStack(spacing: 12) {
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    goToPreviousChapter()
                                } label: {
                                    Label(loc.s("previous"), systemImage: "chevron.left")
                                        .font(.subheadline.weight(.medium))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 14)
                                        .background(paper.surface)
                                        .foregroundStyle(paper.ink)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(paper.accent.opacity(0.42), lineWidth: 1)
                                        )
                                }
                                .buttonStyle(.plain)

                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    goToNextChapter()
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(loc.s("nextChapter"))
                                        Image(systemName: "chevron.right")
                                    }
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(paper.accent)
                                    .foregroundStyle(paper.accentForeground)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 130)
                    }
                    .frame(maxWidth: 640)
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.24)) {
                        showFocusChrome.toggle()
                    }
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 52, coordinateSpace: .local)
                        .onEnded { value in
                            let dx = value.translation.width
                            let dy = value.translation.height
                            guard abs(dx) > abs(dy) * 1.7, abs(dx) > 70 else { return }
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            if dx < 0 {
                                goToNextChapter()
                            } else {
                                goToPreviousChapter()
                            }
                        }
                )
                .onChange(of: audio.activeVerseNumber) { _, activeVerse in
                    if audioAutoScroll, let activeVerse,
                       audio.activeBook == currentBook.name,
                       audio.activeChapter == router.readerChapter {
                        withAnimation(.easeInOut(duration: 0.4)) {
                            proxy.scrollTo(activeVerse, anchor: .center)
                        }
                    }
                }
            }

            // Minimalist Full-Bleed Top & Bottom Floating Bars (Golden Border, Zero Heavy Shadows)
            VStack {
                if showFocusChrome {
                    HStack(spacing: 10) {
                        Button {
                            showBookPicker = true
                        } label: {
                            HStack(spacing: 5) {
                                Text("\(currentBook.localizedName(loc.language)) \(router.readerChapter)")
                                    .font(.subheadline.weight(.semibold))
                                Image(systemName: "chevron.down")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(paper.accent)
                            }
                            .foregroundStyle(paper.ink)
                        }
                        .buttonStyle(.plain)

                        Button {
                            showTranslationPicker = true
                        } label: {
                            Text(router.readerTranslation)
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(paper.accent.opacity(0.18))
                                .foregroundStyle(paper.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) { focusBookProse.toggle() }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: focusBookProse ? "list.number" : "text.book.closed")
                                    .font(.caption.weight(.semibold))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(paper.surface)
                            .foregroundStyle(paper.accent)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(paper.accent.opacity(0.35), lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                                router.isFocusReadingMode = false
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "xmark")
                                    .font(.caption2.weight(.bold))
                                Text(loc.s("exitFocus"))
                                    .font(.caption.weight(.semibold))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(paper.surface)
                            .foregroundStyle(paper.ink)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(paper.accent.opacity(0.35), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(paper.chromeBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(VeritasGoldPulseOverlay(cornerRadius: 16, intensity: 0.9))
                    .padding(.horizontal, 14)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                Spacer()

                if showFocusChrome {
                    HStack(spacing: 10) {
                        // Font Size A- / pt / A+
                        HStack(spacing: 2) {
                            Button {
                                focusFontSize = max(16, focusFontSize - 1)
                            } label: {
                                Text("A-")
                                    .font(.caption.weight(.bold))
                                    .frame(width: 32, height: 34)
                                    .foregroundStyle(paper.ink)
                            }
                            .buttonStyle(.plain)

                            Text("\(Int(effectiveSize))")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(paper.accent)
                                .frame(minWidth: 20)

                            Button {
                                focusFontSize = min(36, focusFontSize + 1)
                            } label: {
                                Text("A+")
                                    .font(.subheadline.weight(.bold))
                                    .frame(width: 32, height: 34)
                                    .foregroundStyle(paper.ink)
                            }
                            .buttonStyle(.plain)
                        }
                        .background(paper.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(paper.accent.opacity(0.3), lineWidth: 1))

                        // 4 Tactile Paper Swatches (Parchment, Sepia, Charcoal, OLED)
                        HStack(spacing: 7) {
                            ForEach(FocusPaperTheme.allCases) { pTheme in
                                Button {
                                    withAnimation(.easeInOut(duration: 0.25)) {
                                        focusThemeRaw = pTheme.rawValue
                                    }
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                } label: {
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(pTheme.swatchColor)
                                        .frame(width: 24, height: 24)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .stroke(pTheme == paper ? paper.accent : paper.chromeBorder, lineWidth: pTheme == paper ? 2.2 : 1)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Spacer(minLength: 2)

                        // Studio Audio Play/Pause inside Focus Mode
                        Button {
                            Task {
                                if audio.isPlaying {
                                    audio.togglePlayPause()
                                } else {
                                    await audio.playChapter(
                                        book: currentBook.name,
                                        chapter: router.readerChapter,
                                        translation: router.readerTranslation,
                                        verses: verses,
                                        language: loc.language
                                    )
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                if audio.isLoading {
                                    ProgressView().scaleEffect(0.7).tint(paper.accentForeground)
                                } else {
                                    Image(systemName: audio.isPlaying ? "pause.fill" : "headphones")
                                        .font(.caption.weight(.bold))
                                }
                                if let v = audio.activeVerseNumber, audio.isPlaying {
                                    Text("v.\(v)").font(.caption2.weight(.bold))
                                }
                            }
                            .padding(.horizontal, 13)
                            .frame(height: 36)
                            .background(paper.accent)
                            .foregroundStyle(paper.accentForeground)
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(paper.chromeBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(VeritasGoldPulseOverlay(cornerRadius: 16, intensity: 0.9))
                    .padding(.horizontal, 14)
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    @ViewBuilder
    private func focusVerseRow(_ v: BibleVerse, paper: FocusPaperTheme, fontSize: Double, lineSpacing: CGFloat) -> some View {
        let isBeingRead = audio.isActiveVerse(book: currentBook.name, chapter: router.readerChapter, verse: v.verse)
        let highlight = highlightsByVerse[v.verse]
        let isFirstVerse = (v.verse == 1 && v.text.count > 2)

        HStack(alignment: .firstTextBaseline, spacing: 10) {
            if showNumbers && !isFirstVerse {
                Text("\(v.verse)")
                    .font(.system(size: max(11, fontSize * 0.54), weight: .bold, design: .serif))
                    .foregroundStyle(isBeingRead ? paper.accent : paper.accent.opacity(0.78))
                    .frame(minWidth: 22, alignment: .trailing)
            }

            if isFirstVerse {
                let firstChar = String(v.text.prefix(1))
                let remainder = String(v.text.dropFirst())
                (
                    Text(firstChar)
                        .font(.system(size: fontSize * 1.85, weight: .semibold, design: .serif))
                        .foregroundColor(paper.accent)
                    +
                    Text(remainder)
                        .font(.system(size: fontSize, weight: isBeingRead ? .medium : .regular, design: activeFontDesign))
                        .foregroundColor((showRedLetter && v.red_letter == true) ? paper.redLetter : paper.ink)
                )
                .lineSpacing(lineSpacing)
            } else {
                Text(v.text)
                    .font(.system(size: fontSize, weight: isBeingRead ? .medium : .regular, design: activeFontDesign))
                    .lineSpacing(lineSpacing)
                    .foregroundStyle((showRedLetter && v.red_letter == true) ? paper.redLetter : paper.ink)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            isBeingRead
                ? paper.accent.opacity(0.18)
                : (highlight != nil ? VeritasPalette.highlightColor(highlight!.color) : Color.clear)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isBeingRead ? paper.accent.opacity(0.55) : Color.clear, lineWidth: 1)
        )
        .onLongPressGesture {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            aiReflectionText = nil
            noteDraft = notesByVerse[v.verse]?.note_text ?? ""
            selectedVerse = v
        }
    }

    private func buildFocusProseAttributedString(paper: FocusPaperTheme, fontSize: Double) -> AttributedString {
        var combined = AttributedString()
        for (idx, v) in verses.enumerated() {
            let isBeingRead = audio.isActiveVerse(book: currentBook.name, chapter: router.readerChapter, verse: v.verse)
            if showNumbers {
                var numAttr = AttributedString("\(v.verse)\u{00A0}")
                numAttr.font = .system(size: max(10, fontSize * 0.54), weight: .bold, design: .serif)
                numAttr.foregroundColor = paper.accent
                numAttr.baselineOffset = fontSize * 0.24
                combined.append(numAttr)
            }

            var bodyAttr = AttributedString(v.text + (idx < verses.count - 1 ? "  " : ""))
            bodyAttr.font = .system(size: fontSize, weight: isBeingRead ? .semibold : .regular, design: activeFontDesign)
            bodyAttr.foregroundColor = isBeingRead
                ? paper.accent
                : ((showRedLetter && v.red_letter == true) ? paper.redLetter : paper.ink)
            combined.append(bodyAttr)
        }
        return combined
    }

    // MARK: - STANDARD READER SURFACE (Custom Full-Bleed Header — Zero iOS 26 Circle Shadows!)

    private var standardReaderSurface: some View {
        VStack(spacing: 0) {
            customReaderHeader
            if showParallel {
                parallelTranslationBar
            }
            Divider().overlay(VeritasPalette.hairline)

            ZStack(alignment: .bottom) {
                (oledMode ? Color.black : VeritasPalette.background).ignoresSafeArea()

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 14) {
                            // Warm Editorial Chapter Banner + Dual-Depth Mode Switcher (Read | Deep Study) + Listen & Focus
                            VStack(alignment: .leading, spacing: 14) {
                                HStack(alignment: .center, spacing: 10) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(currentBook.localizedName(loc.language))
                                            .font(.system(size: 32, weight: .bold, design: .serif))
                                            .foregroundStyle(oledMode ? Color.white : VeritasPalette.foreground)
                                        Text("\(loc.language == .es ? "Capítulo" : "Chapter") \(router.readerChapter) · \(router.readerTranslation)")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(VeritasPalette.gold)
                                    }
                                    Spacer()

                                    // Dual-Depth Switcher: Basic Clean Read vs Deep Study
                                    HStack(spacing: 4) {
                                        Button {
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            withAnimation(.easeInOut(duration: 0.2)) { isDeepStudyMode = false }
                                        } label: {
                                            Text(loc.language == .es ? "Leer" : "Read")
                                                .font(.caption.weight(.semibold))
                                                .underline(false)
                                                .padding(.horizontal, 11)
                                                .padding(.vertical, 6)
                                                .background(!isDeepStudyMode ? VeritasPalette.activePillBg : Color.clear)
                                                .foregroundStyle(!isDeepStudyMode ? VeritasPalette.activePillFg : VeritasPalette.muted)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)

                                        Button {
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            withAnimation(.easeInOut(duration: 0.2)) { isDeepStudyMode = true }
                                        } label: {
                                            Text(loc.language == .es ? "Estudio" : "Study")
                                                .font(.caption.weight(.semibold))
                                                .underline(false)
                                                .padding(.horizontal, 11)
                                                .padding(.vertical, 6)
                                                .background(isDeepStudyMode ? VeritasPalette.gold : Color.clear)
                                                .foregroundStyle(isDeepStudyMode ? Color.black : VeritasPalette.muted)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityIdentifier("reader_study_mode_btn")
                                    }
                                    .padding(3)
                                    .background(VeritasPalette.surface)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(VeritasPalette.hairline, lineWidth: 1))
                                }

                                // Action Strip: Listen + Focus Mode (+ Quick Deep Study Tools when in Study mode)
                                HStack(spacing: 10) {
                                    Button {
                                        Task {
                                            if audio.isPlaying {
                                                audio.togglePlayPause()
                                            } else {
                                                await audio.playChapter(
                                                    book: currentBook.name,
                                                    chapter: router.readerChapter,
                                                    translation: router.readerTranslation,
                                                    verses: verses,
                                                    language: loc.language
                                                )
                                            }
                                        }
                                    } label: {
                                        HStack(spacing: 7) {
                                            if audio.isLoading {
                                                ProgressView().scaleEffect(0.75).tint(VeritasPalette.gold)
                                            } else {
                                                Image(systemName: audio.isPlaying ? "pause.fill" : "headphones")
                                            }
                                            Text(audio.isPlaying ? loc.s("pause") : loc.s("listen"))
                                                .font(.subheadline.weight(.semibold))
                                        }
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 42)
                                        .foregroundStyle(VeritasPalette.gold)
                                        .veritasFullBleedButton(cornerRadius: 13, fill: VeritasPalette.card)
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                                            router.isFocusReadingMode = true
                                        }
                                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                    } label: {
                                        HStack(spacing: 7) {
                                            Image(systemName: "book.pages.fill")
                                            Text(loc.s("focusReading"))
                                                .font(.subheadline.weight(.semibold))
                                        }
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 42)
                                        .foregroundStyle(VeritasPalette.foreground)
                                        .veritasFullBleedButton(cornerRadius: 13, fill: VeritasPalette.card, intensity: 0.9)
                                    }
                                    .buttonStyle(.plain)
                                }

                                if isDeepStudyMode {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 8) {
                                            Button {
                                                withAnimation(.easeInOut(duration: 0.2)) { showParallel.toggle() }
                                                if showParallel { Task { await loadParallelChapter() } }
                                            } label: {
                                                Label(loc.language == .es ? "Paralelo (\(parallelTranslation))" : "Parallel (\(parallelTranslation))", systemImage: "rectangle.split.2x1")
                                                    .font(.caption.weight(.semibold))
                                                    .veritasCleanPill(prominent: showParallel, horizontalPadding: 12, verticalPadding: 7)
                                            }
                                            .buttonStyle(.plain)

                                            Button {
                                                if let v = verses.first(where: { $0.verse == currentVisibleVerse }) ?? verses.first {
                                                    hebrewGreekVerse = v
                                                }
                                            } label: {
                                                Label(loc.language == .es ? "Hebreo y Griego" : "Hebrew & Greek", systemImage: "character.book.closed.fill")
                                                    .font(.caption.weight(.semibold))
                                                    .veritasCleanPill(prominent: false, horizontalPadding: 12, verticalPadding: 7)
                                            }
                                            .buttonStyle(.plain)

                                            Button {
                                                router.pushFromHome(.studyCenter)
                                            } label: {
                                                Label(loc.s("studyCenter"), systemImage: "graduationcap.fill")
                                                    .font(.caption.weight(.semibold))
                                                    .veritasCleanPill(prominent: false, horizontalPadding: 12, verticalPadding: 7)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                                }
                            }
                            .padding(.bottom, 6)

                            if isLoading {
                                VStack(spacing: 14) {
                                    ProgressView().tint(VeritasPalette.gold)
                                    Text("\(currentBook.localizedName(loc.language)) \(router.readerChapter)...")
                                        .font(.subheadline)
                                        .foregroundStyle(VeritasPalette.muted)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 60)
                            } else if let loadError {
                                VStack(spacing: 12) {
                                    Image(systemName: "wifi.exclamationmark")
                                        .font(.largeTitle)
                                        .foregroundStyle(VeritasPalette.muted)
                                    Text(loadError)
                                        .font(.subheadline)
                                        .foregroundStyle(VeritasPalette.muted)
                                        .multilineTextAlignment(.center)
                                    Button(loc.language == .es ? "Reintentar" : "Try Again") {
                                        Task { await loadChapter() }
                                    }
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 22)
                                    .padding(.vertical, 11)
                                    .background(VeritasPalette.gold)
                                    .foregroundStyle(Color.black)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 48)
                            } else {
                                LazyVStack(alignment: .leading, spacing: 10) {
                                    ForEach(verses) { v in
                                        verseRow(v)
                                            .id(v.verse)
                                    }
                                }

                                // Prev / Next Chapter Footer (Full-Bleed with Golden Pulsing Border)
                                HStack(spacing: 12) {
                                    Button {
                                        goToPreviousChapter()
                                    } label: {
                                        Label(loc.s("previous"), systemImage: "chevron.left")
                                            .font(.subheadline.weight(.medium))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 14)
                                            .foregroundStyle(VeritasPalette.foreground)
                                            .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card)
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        goToNextChapter()
                                    } label: {
                                        HStack {
                                            Text(loc.s("nextChapter"))
                                            Image(systemName: "chevron.right")
                                        }
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 14)
                                        .background(VeritasPalette.gold)
                                        .foregroundStyle(Color.black)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.top, 20)
                            }
                        }
                        .padding(.leading, 18)
                        .padding(.trailing, 34)
                        .padding(.top, 12)
                        .padding(.bottom, 148)
                        .frame(maxWidth: hSizeClass == .regular ? (showParallel ? 960 : 720) : .infinity)
                        .frame(maxWidth: .infinity)
                    }
                    .coordinateSpace(name: "veritasReaderScroll")
                    .background(
                        GeometryReader { vGeo in
                            Color.clear
                                .onAppear { readerViewportHeight = max(vGeo.size.height, 420) }
                                .onChange(of: vGeo.size.height) { _, h in
                                    if h > 200 { readerViewportHeight = h }
                                }
                        }
                    )
                    .onPreferenceChange(VisibleVersePreferenceKey.self) { boundsMap in
                        guard !isUserScrollingRail, Date() >= railLockUntil, !boundsMap.isEmpty else { return }
                        if audio.isPlaying,
                           audio.activeBook == currentBook.name,
                           audio.activeChapter == router.readerChapter,
                           let av = audio.activeVerseNumber {
                            if currentVisibleVerse != av { currentVisibleVerse = av }
                            return
                        }

                        let viewportH = max(readerViewportHeight, 480)
                        let usableBottom = max(240, viewportH - 120)
                        let baseFocalY = max(92, viewportH * 0.24)
                        var focalY = baseFocalY

                        if let firstNum = verses.first?.verse,
                           let firstBounds = boundsMap[firstNum],
                           firstBounds.minY >= baseFocalY - 12 {
                            // Still at the very top of the chapter
                            if currentVisibleVerse != firstNum { currentVisibleVerse = firstNum }
                            return
                        }

                        if let lastNum = verses.last?.verse,
                           let lastBounds = boundsMap[lastNum],
                           lastBounds.maxY <= viewportH + 40 {
                            // Smoothly glide focal line toward the final verse as the user reaches the end of the chapter
                            let span = max(80, (viewportH + 40) - (usableBottom - 44))
                            let progress = min(max(((viewportH + 40) - lastBounds.maxY) / span, 0), 1)
                            let targetBottomY = max(baseFocalY, lastBounds.midY)
                            focalY = baseFocalY + (targetBottomY - baseFocalY) * progress
                        }

                        let onScreen = boundsMap.filter { $0.value.maxY >= 0 && $0.value.minY <= viewportH }
                        let candidates = onScreen.isEmpty ? boundsMap : onScreen

                        let chosen: Int?
                        if let exact = candidates.first(where: { $0.value.minY <= focalY && $0.value.maxY >= focalY }) {
                            chosen = exact.key
                        } else {
                            chosen = candidates.min(by: { abs($0.value.midY - focalY) < abs($1.value.midY - focalY) })?.key
                        }

                        if let chosen, currentVisibleVerse != chosen {
                            currentVisibleVerse = chosen
                        }
                    }
                    .veritasHideScrollEdgeEffects()
                    .overlay(alignment: .trailing) {
                        if !isLoading && verses.count > 1 {
                            goldenSideVerseRail(proxy: proxy)
                                .padding(.trailing, 6)
                                .padding(.vertical, 24)
                        }
                    }
                    .onAppear {
                        if !verses.isEmpty, let target = router.readerTargetVerse {
                            currentVisibleVerse = target
                            railLockUntil = Date().addingTimeInterval(0.65)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                                withAnimation(.easeInOut(duration: 0.35)) { proxy.scrollTo(target, anchor: .center) }
                                triggerVerseSpotlight(target)
                                router.readerTargetVerse = nil
                            }
                        }
                    }
                    .onChange(of: chapterRevision) { _, _ in
                        if !verses.isEmpty, let target = router.readerTargetVerse {
                            currentVisibleVerse = target
                            railLockUntil = Date().addingTimeInterval(0.65)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                                withAnimation(.easeInOut(duration: 0.35)) { proxy.scrollTo(target, anchor: .center) }
                                triggerVerseSpotlight(target)
                                router.readerTargetVerse = nil
                            }
                        } else {
                            currentVisibleVerse = verses.first?.verse ?? 1
                        }
                    }
                    .onChange(of: router.readerTargetVerse) { _, target in
                        if let target, !verses.isEmpty {
                            withAnimation(.easeInOut(duration: 0.35)) { proxy.scrollTo(target, anchor: .center) }
                            triggerVerseSpotlight(target)
                            router.readerTargetVerse = nil
                        }
                    }
                    .onChange(of: audio.activeVerseNumber) { _, activeVerse in
                        if audioAutoScroll, let activeVerse,
                           audio.activeBook == currentBook.name,
                           audio.activeChapter == router.readerChapter {
                            withAnimation(.easeInOut(duration: 0.4)) {
                                proxy.scrollTo(activeVerse, anchor: .center)
                            }
                        }
                    }
                }

                // Floating Mini Audio Bar when playing (clears floating glass tab dock)
                if audio.isPlaying || audio.isLoading {
                    miniAudioBar
                        .padding(.horizontal, 14)
                        .padding(.bottom, 92)
                }
            }
        }
        .overlay(alignment: .bottom) {
            if showSpotlightToast,
               let vNum = spotlightedVerse,
               let vObj = verses.first(where: { $0.verse == vNum }) {
                verseSpotlightQuickBar(vObj)
                    .padding(.horizontal, 16)
                    .padding(.bottom, (audio.isPlaying || audio.isLoading) ? 204 : 154)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background((oledMode ? Color.black : VeritasPalette.background).ignoresSafeArea())
    }

    // MARK: - Custom Full-Bleed Unclipped Reader Header (Eliminates iOS 26 Toolbar Circle Shadows!)

    private var customReaderHeader: some View {
        let hasOffline = offlineBible.isChapterDownloaded(translation: router.readerTranslation, bookNum: currentBook.num, chapter: router.readerChapter)

        return HStack(spacing: 8) {
            Button {
                showBookPicker = true
            } label: {
                HStack(spacing: 5) {
                    Text("\(currentBook.localizedName(loc.language)) \(router.readerChapter)")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .layoutPriority(1)
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(VeritasPalette.gold)
                }
                .padding(.horizontal, 12)
                .frame(height: 36)
                .foregroundStyle(VeritasPalette.foreground)
                .veritasFullBleedButton(cornerRadius: 11, fill: VeritasPalette.card)
            }
            .buttonStyle(.plain)

            Button {
                showTranslationPicker = true
            } label: {
                Text(router.readerTranslation)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 11)
                    .frame(height: 36)
                    .foregroundStyle(VeritasPalette.gold)
                    .veritasFullBleedButton(cornerRadius: 11, fill: VeritasPalette.card)
            }
            .buttonStyle(.plain)

            Spacer(minLength: 4)

            Button {
                showParallel.toggle()
                if showParallel { Task { await loadParallelChapter() } }
            } label: {
                Image(systemName: showParallel ? "rectangle.split.2x1.fill" : "rectangle.split.2x1")
                    .font(.subheadline)
                    .frame(width: 36, height: 36)
                    .foregroundStyle(showParallel ? VeritasPalette.gold : VeritasPalette.foreground)
                    .veritasFullBleedButton(cornerRadius: 11, fill: VeritasPalette.card)
            }
            .buttonStyle(.plain)

            Button {
                showOfflineDialog = true
            } label: {
                Image(systemName: hasOffline ? "arrow.down.circle.fill" : "arrow.down.circle")
                    .font(.subheadline)
                    .frame(width: 36, height: 36)
                    .foregroundStyle(hasOffline ? VeritasPalette.sage : VeritasPalette.foreground)
                    .veritasFullBleedButton(cornerRadius: 11, fill: VeritasPalette.card)
            }
            .buttonStyle(.plain)

            Button {
                showSettings = true
            } label: {
                Image(systemName: "textformat.size")
                    .font(.subheadline)
                    .frame(width: 36, height: 36)
                    .foregroundStyle(VeritasPalette.foreground)
                    .veritasFullBleedButton(cornerRadius: 11, fill: VeritasPalette.card)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(oledMode ? Color.black : VeritasPalette.background)
    }

    // MARK: - Parallel Bible Version Bar (Choose Any of 158+ Versions + 1-Tap Swap!)

    private var parallelTranslationBar: some View {
        HStack(spacing: 10) {
            Text(loc.language == .es ? "PARALELO:" : "PARALLEL:")
                .font(.caption2.weight(.bold))
                .tracking(1.1)
                .foregroundStyle(VeritasPalette.muted)

            Button {
                showTranslationPicker = true
            } label: {
                Text(router.readerTranslation)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .foregroundStyle(VeritasPalette.foreground)
                    .veritasFullBleedButton(cornerRadius: 9, fill: VeritasPalette.card, intensity: 0.7)
            }
            .buttonStyle(.plain)

            Button {
                let prevPrimary = router.readerTranslation
                let prevParallel = parallelTranslation
                parallelTranslation = prevPrimary
                router.readerTranslation = prevParallel
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(VeritasPalette.gold)
                    .frame(width: 30, height: 30)
                    .veritasFullBleedButton(cornerRadius: 9, fill: VeritasPalette.card)
            }
            .buttonStyle(.plain)

            Button {
                showParallelPicker = true
            } label: {
                HStack(spacing: 4) {
                    Text(parallelTranslation)
                        .font(.caption.weight(.bold))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .foregroundStyle(VeritasPalette.gold)
                .veritasFullBleedButton(cornerRadius: 9, fill: VeritasPalette.card)
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                withAnimation(.easeInOut(duration: 0.2)) { showParallel = false }
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(VeritasPalette.muted)
                    .frame(width: 28, height: 28)
                    .veritasFullBleedButton(cornerRadius: 8, fill: VeritasPalette.card, intensity: 0.5)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
        .background(oledMode ? Color.black : VeritasPalette.background)
    }

    // MARK: - Verse Row

    private func verseRow(_ v: BibleVerse) -> some View {
        let highlight = highlightsByVerse[v.verse]
        let isBookmarked = bookmarksByVerse[v.verse] != nil
        let note = notesByVerse[v.verse]
        let parallelText = showParallel ? parallelTextByVerse[v.verse] : nil
        let isBeingRead = audio.isActiveVerse(book: currentBook.name, chapter: router.readerChapter, verse: v.verse)
        let isSpotlighted = (spotlightedVerse == v.verse)

        return VStack(alignment: .leading, spacing: 6) {
            if hSizeClass == .regular, let parallelText {
                // Unfolded iPhone Duo / iPad: Open Two-Page Side-by-Side Study Bible Spread
                HStack(alignment: .top, spacing: 18) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        if showNumbers {
                            if isBeingRead {
                                Image(systemName: "waveform")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(VeritasPalette.gold)
                                    .frame(minWidth: 20, alignment: .trailing)
                            } else {
                                Text("\(v.verse)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(VeritasPalette.gold)
                                    .frame(minWidth: 20, alignment: .trailing)
                            }
                        }
                        Text(v.text)
                            .font(.system(size: fontSize, weight: isBeingRead ? .medium : .regular, design: activeFontDesign))
                            .lineSpacing(activeLineSpacing)
                            .foregroundStyle((showRedLetter && v.red_letter == true) ? VeritasPalette.softRed : (oledMode ? Color.white : VeritasPalette.foreground))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Rectangle()
                        .fill(VeritasPalette.gold.opacity(0.22))
                        .frame(width: 1)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(parallelTranslation) · \(v.verse)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(VeritasPalette.gold.opacity(0.8))
                        Text(parallelText)
                            .font(.system(size: max(14, fontSize - 1.5), design: activeFontDesign))
                            .lineSpacing(activeLineSpacing)
                            .foregroundStyle(VeritasPalette.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if showNumbers {
                        if isBeingRead {
                            Image(systemName: "waveform")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(VeritasPalette.gold)
                                .frame(minWidth: 20, alignment: .trailing)
                        } else {
                            Text("\(v.verse)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(VeritasPalette.gold)
                                .frame(minWidth: 20, alignment: .trailing)
                        }
                    }
                    Text(v.text)
                        .font(.system(size: fontSize, weight: isBeingRead ? .medium : .regular, design: activeFontDesign))
                        .lineSpacing(activeLineSpacing)
                        .foregroundStyle((showRedLetter && v.red_letter == true) ? VeritasPalette.softRed : (oledMode ? Color.white : VeritasPalette.foreground))
                }

                if let parallelText {
                    Text("\(parallelTranslation): \(parallelText)")
                        .font(.system(size: max(13, fontSize - 3), design: .default))
                        .foregroundStyle(VeritasPalette.muted)
                        .padding(.leading, showNumbers ? 26 : 0)
                }
            }

            if isBookmarked || note != nil {
                HStack(spacing: 8) {
                    if isBookmarked {
                        Label(loc.language == .es ? "Guardado" : "Bookmarked", systemImage: "bookmark.fill")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(VeritasPalette.gold)
                    }
                    if let note {
                        Label(note.note_text, systemImage: "note.text")
                            .font(.caption2)
                            .foregroundStyle(VeritasPalette.sage)
                            .lineLimit(1)
                    }
                }
                .padding(.leading, showNumbers ? 26 : 0)
            }
            if isDeepStudyMode {
                HStack(spacing: 8) {
                    Button {
                        hebrewGreekVerse = v
                    } label: {
                        Label(loc.language == .es ? "Hebreo/Griego" : "Heb/Grk", systemImage: "character.book.closed")
                            .font(.system(size: 10.5, weight: .semibold))
                            .underline(false)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(VeritasPalette.gold.opacity(0.14))
                            .foregroundStyle(VeritasPalette.gold)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        aiReflectionText = nil
                        saveNoteError = nil
                        noteDraft = notesByVerse[v.verse]?.note_text ?? ""
                        selectedVerse = v
                    } label: {
                        Label(loc.language == .es ? "Estudiar y Notar" : "Study & Note", systemImage: "pencil.and.outline")
                            .font(.system(size: 10.5, weight: .semibold))
                            .underline(false)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(VeritasPalette.surface)
                            .foregroundStyle(VeritasPalette.muted)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.leading, showNumbers ? 26 : 0)
                .padding(.top, 2)
            }
        }
        .background(
            GeometryReader { geo in
                let frame = geo.frame(in: .named("veritasReaderScroll"))
                Color.clear.preference(
                    key: VisibleVersePreferenceKey.self,
                    value: [v.verse: VerseFrameBounds(minY: frame.minY, maxY: frame.maxY)]
                )
            }
        )
        .padding(.vertical, 7)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            isBeingRead
                ? VeritasPalette.gold.opacity(0.20)
                : (isSpotlighted
                   ? VeritasPalette.gold.opacity(spotlightPulse ? 0.22 : 0.10)
                   : (highlight.map { VeritasPalette.highlightColor($0.color) } ?? Color.clear))
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(
                    isBeingRead
                        ? VeritasPalette.gold.opacity(0.65)
                        : (isSpotlighted ? VeritasPalette.gold.opacity(spotlightPulse ? 0.85 : 0.35) : Color.clear),
                    lineWidth: isSpotlighted ? 1.5 : 1.2
                )
        )
        .shadow(color: isSpotlighted ? VeritasPalette.gold.opacity(spotlightPulse ? 0.34 : 0.08) : Color.clear, radius: isSpotlighted ? 12 : 0)
        .animation(.easeInOut(duration: 0.45), value: isBeingRead)
        .animation(.easeInOut(duration: 0.75), value: spotlightPulse)
        .animation(.easeInOut(duration: 0.35), value: isSpotlighted)
        .contentShape(Rectangle())
        .onTapGesture {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            currentVisibleVerse = v.verse
            railLockUntil = Date().addingTimeInterval(0.4)
            dismissVerseSpotlight()
            aiReflectionText = nil
            saveNoteError = nil
            noteDraft = notesByVerse[v.verse]?.note_text ?? ""
            selectedVerse = v
        }
    }

    // MARK: - Elegant Non-Invasive Golden Glow Side Verse Rail

    private func goldenSideVerseRail(proxy: ScrollViewProxy) -> some View {
        let total = max(verses.count, 1)
        let clamped = min(max(currentVisibleVerse, 1), total)
        let fraction = total > 1 ? CGFloat(clamped - 1) / CGFloat(total - 1) : 0

        return GeometryReader { geo in
            let railHeight = max(geo.size.height - 178, 120)
            let indicatorY = fraction * (railHeight - 28)

            ZStack(alignment: .topTrailing) {
                // Subtle vertical golden filament track
                ZStack(alignment: .top) {
                    Capsule()
                        .fill(VeritasPalette.hairline.opacity(0.45))
                        .frame(width: 2.5, height: railHeight)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [VeritasPalette.goldSoft, VeritasPalette.gold, VeritasPalette.ember.opacity(0.75)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 2.5, height: max(18, indicatorY + 18))
                        .shadow(color: VeritasPalette.gold.opacity(0.65), radius: 5)
                }
                .padding(.trailing, 4)

                // Floating live verse badge with subtle golden glow
                HStack(spacing: 3) {
                    Text("\(clamped)")
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(VeritasPalette.goldSoft)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(
                    ZStack {
                        Capsule().fill(.ultraThinMaterial)
                        Capsule().fill(VeritasPalette.card.opacity(0.88))
                    }
                )
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(VeritasPalette.gold.opacity(isUserScrollingRail ? 0.95 : 0.62), lineWidth: 1)
                )
                .shadow(color: VeritasPalette.gold.opacity(isUserScrollingRail ? 0.55 : 0.30), radius: isUserScrollingRail ? 9 : 5)
                .offset(x: -10, y: indicatorY)
                .animation(.interactiveSpring(response: 0.24, dampingFraction: 0.85), value: indicatorY)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        isUserScrollingRail = true
                        let pct = min(max(val.location.y / railHeight, 0), 1)
                        let idx = min(max(Int(round(pct * CGFloat(total - 1))), 0), total - 1)
                        let targetNum = verses[idx].verse
                        if targetNum != currentVisibleVerse {
                            currentVisibleVerse = targetNum
                            UISelectionFeedbackGenerator().selectionChanged()
                            proxy.scrollTo(targetNum, anchor: .center)
                        }
                    }
                    .onEnded { _ in
                        railLockUntil = Date().addingTimeInterval(0.45)
                        isUserScrollingRail = false
                    }
            )
            .accessibilityIdentifier("reader_golden_verse_rail")
        }
        .frame(width: 44)
    }

    // MARK: - Subtle Non-Invasive Verse Spotlight Cue

    private func triggerVerseSpotlight(_ verseNum: Int) {
        spotlightDismissTask?.cancel()
        spotlightedVerse = verseNum
        spotlightPulse = false
        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            showSpotlightToast = true
        }
        withAnimation(.easeInOut(duration: 0.55)) {
            spotlightPulse = true
        }
        spotlightDismissTask = Task {
            try? await Task.sleep(nanoseconds: 7_500_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                dismissVerseSpotlight()
            }
        }
    }

    private func dismissVerseSpotlight() {
        spotlightDismissTask?.cancel()
        spotlightDismissTask = nil
        withAnimation(.easeOut(duration: 0.4)) {
            showSpotlightToast = false
            spotlightPulse = false
            spotlightedVerse = nil
        }
    }

    private func verseSpotlightQuickBar(_ verse: BibleVerse) -> some View {
        let ref = "\(currentBook.localizedName(loc.language)) \(router.readerChapter):\(verse.verse)"
        let saved = bookmarksByVerse[verse.verse] != nil

        return HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "sparkle")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(VeritasPalette.gold)
                Text(ref)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(VeritasPalette.foreground)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: 4)

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                Task { await toggleBookmark(verse: verse) }
            } label: {
                Label(saved ? loc.s("verseSavedToast") : loc.s("saveAction"),
                      systemImage: saved ? "bookmark.fill" : "bookmark")
                    .font(.caption.weight(.semibold))
                    .veritasCleanPill(
                        prominent: saved,
                        fill: saved ? VeritasPalette.gold : VeritasPalette.surface,
                        foreground: saved ? Color.black : VeritasPalette.foreground,
                        horizontalPadding: 11,
                        verticalPadding: 6
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("spotlight_save_btn")

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                dismissVerseSpotlight()
                aiReflectionText = nil
                saveNoteError = nil
                noteDraft = notesByVerse[verse.verse]?.note_text ?? ""
                selectedVerse = verse
            } label: {
                Text(loc.s("exploreMore"))
                    .font(.caption.weight(.semibold))
                    .veritasCleanPill(prominent: true, horizontalPadding: 12, verticalPadding: 6)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("spotlight_explore_btn")

            Button {
                dismissVerseSpotlight()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(VeritasPalette.muted)
                    .frame(width: 26, height: 26)
                    .background(VeritasPalette.surface)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule().fill(VeritasPalette.card.opacity(0.84))
            }
        )
        .clipShape(Capsule())
        .overlay(VeritasGoldPulseOverlay(isCapsule: true, intensity: 0.9))
        .shadow(color: Color.black.opacity(0.28), radius: 14, y: 6)
    }

    // MARK: - Mini Audio Bar

    private var miniAudioBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "waveform")
                .foregroundStyle(VeritasPalette.gold)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(audio.currentTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(VeritasPalette.foreground)
                        .lineLimit(1)
                    if let vNum = audio.activeVerseNumber {
                        Text("v.\(vNum)")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(VeritasPalette.gold.opacity(0.2))
                            .foregroundStyle(VeritasPalette.gold)
                            .clipShape(Capsule())
                    }
                }
                Text(audio.narratorLabel)
                    .font(.caption2)
                    .foregroundStyle(VeritasPalette.muted)
                    .lineLimit(1)
            }
            Spacer()
            Button { audio.skipPreviousVerse() } label: {
                Image(systemName: "backward.fill")
                    .font(.caption)
                    .foregroundStyle(VeritasPalette.foreground)
            }
            .buttonStyle(.plain)
            Button { audio.togglePlayPause() } label: {
                Image(systemName: audio.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.title2)
                    .foregroundStyle(VeritasPalette.gold)
            }
            .buttonStyle(.plain)
            Button { audio.skipNextVerse() } label: {
                Image(systemName: "forward.fill")
                    .font(.caption)
                    .foregroundStyle(VeritasPalette.foreground)
            }
            .buttonStyle(.plain)
            Button {
                let nextRate: Float = audio.playbackRate == 1.0 ? 1.25 : (audio.playbackRate == 1.25 ? 0.85 : 1.0)
                audio.setRate(nextRate)
            } label: {
                Text(String(format: "%.2gx", audio.playbackRate))
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(VeritasPalette.foreground)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(VeritasPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)
            Button { audio.stop() } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(VeritasPalette.muted)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .veritasFullBleedButton(cornerRadius: 16, fill: VeritasPalette.card)
    }

    // MARK: - Verse Actions Sheet

    private func verseActionsSheet(_ verse: BibleVerse) -> some View {
        let verseRef = "\(currentBook.localizedName(loc.language)) \(router.readerChapter):\(verse.verse)"
        let colors = ["yellow", "cyan", "purple", "green", "red"]

        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(verseRef) (\(router.readerTranslation))")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(VeritasPalette.gold)
                        Text("“\(verse.text)”")
                            .font(.system(size: 18, design: .serif))
                            .foregroundStyle(VeritasPalette.foreground)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card, intensity: 0.7)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(loc.language == .es ? "SUBRAYAR" : "HIGHLIGHT")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(VeritasPalette.muted)
                        HStack(spacing: 14) {
                            ForEach(colors, id: \.self) { colorName in
                                let isSelected = highlightsByVerse[verse.verse]?.color == colorName
                                Button {
                                    Task { await toggleHighlight(verse: verse, color: colorName) }
                                } label: {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(VeritasPalette.highlightDot(colorName))
                                        .frame(width: 34, height: 34)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .stroke(isSelected ? VeritasPalette.foreground : Color.clear, lineWidth: 2.5)
                                        )
                                }
                            }
                            if highlightsByVerse[verse.verse] != nil {
                                Button(loc.language == .es ? "Quitar" : "Clear") {
                                    Task { await removeHighlight(verse: verse) }
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(VeritasPalette.softRed)
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            selectedVerse = nil
                            Task {
                                await audio.playChapter(
                                    book: currentBook.name,
                                    chapter: router.readerChapter,
                                    translation: router.readerTranslation,
                                    verses: verses,
                                    language: loc.language,
                                    startingAtVerse: verse.verse
                                )
                            }
                        } label: {
                            Label(loc.s("listen"), systemImage: "headphones")
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                                .frame(maxWidth: .infinity)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 12)
                                .foregroundStyle(VeritasPalette.gold)
                                .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card)
                        }
                        .buttonStyle(.plain)

                        Button {
                            Task { await toggleBookmark(verse: verse) }
                        } label: {
                            let saved = bookmarksByVerse[verse.verse] != nil
                            Label(saved ? (loc.language == .es ? "Guardado" : "Saved") : (loc.language == .es ? "Guardar" : "Bookmark"),
                                  systemImage: saved ? "bookmark.fill" : "bookmark")
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                                .frame(maxWidth: .infinity)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 12)
                                .foregroundStyle(saved ? VeritasPalette.gold : VeritasPalette.foreground)
                                .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card)
                        }
                        .buttonStyle(.plain)

                        Button {
                            presentSystemShareSheet(items: ["“\(verse.text)” — \(verseRef) (\(router.readerTranslation))"])
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .font(.subheadline.weight(.medium))
                                .frame(width: 46, height: 44)
                                .foregroundStyle(VeritasPalette.gold)
                                .veritasFullBleedButton(cornerRadius: 12, fill: VeritasPalette.card)
                        }
                        .buttonStyle(.plain)
                    }

                    // Hebrew & Greek Original-Language Deep Word Study Button
                    Button {
                        selectedVerse = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            hebrewGreekVerse = verse
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "character.book.closed.fill")
                            Text(loc.language == .es ? "Estudio Hebreo y Griego de este versículo" : "Hebrew & Greek Word Study")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption)
                        }
                        .padding(14)
                        .foregroundStyle(VeritasPalette.gold)
                        .veritasFullBleedButton(cornerRadius: 12, fill: VeritasPalette.card)
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(loc.language == .es ? "NOTA PERSONAL" : "PERSONAL NOTE")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(VeritasPalette.muted)
                        TextEditor(text: $noteDraft)
                            .frame(minHeight: 80)
                            .padding(8)
                            .background(VeritasPalette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                        Button {
                            Task { await saveNote(verse: verse) }
                        } label: {
                            Text(loc.language == .es ? "Guardar Nota" : "Save Note")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(VeritasPalette.gold)
                                .foregroundStyle(Color.black)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        if let saveNoteError {
                            Text(saveNoteError)
                                .font(.caption)
                                .foregroundStyle(VeritasPalette.softRed)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            Task { await fetchAIReflection(verse: verse) }
                        } label: {
                            HStack {
                                Image(systemName: "sparkles")
                                Text(loadingReflection ? "..." : (loc.language == .es ? "Perspectiva Teológica IA" : "AI Theological Insight"))
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                if loadingReflection { ProgressView() }
                            }
                            .padding(14)
                            .foregroundStyle(VeritasPalette.gold)
                            .veritasFullBleedButton(cornerRadius: 12, fill: VeritasPalette.card)
                        }
                        .buttonStyle(.plain)
                        .disabled(loadingReflection)

                        if let aiReflectionText {
                            Text(aiReflectionText)
                                .font(.subheadline)
                                .foregroundStyle(VeritasPalette.foreground)
                                .lineSpacing(4)
                                .padding(14)
                                .veritasFullBleedButton(cornerRadius: 12, fill: VeritasPalette.card, intensity: 0.6)
                        }
                    }
                }
                .padding(18)
            }
            .background(VeritasPalette.background.ignoresSafeArea())
            .navigationTitle(verseRef)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        selectedVerse = nil
                    } label: {
                        Text(loc.s("done"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Book & Chapter Picker Sheet (Crash-Safe Chapter Switching!)

    private var bookChapterPickerSheet: some View {
        BookChapterPickerSheet(
            selectedBook: router.readerBook,
            selectedChapter: router.readerChapter,
            language: loc.language
        ) { bookName, chap in
            showBookPicker = false
            // Update book & chapter cleanly on next main runloop tick after sheet dismissal starts
            DispatchQueue.main.async {
                let canonical = BibleCatalog.book(named: bookName).name
                let maxCh = BibleCatalog.book(named: canonical).chapters
                router.readerBook = canonical
                router.readerChapter = max(1, min(chap, maxCh))
                router.readerTargetVerse = nil
            }
        }
    }

    private var translationPickerSheet: some View {
        TranslationPickerSheet(
            selectedCode: router.readerTranslation,
            store: translationStore
        ) { code in
            showTranslationPicker = false
            DispatchQueue.main.async {
                router.readerTranslation = code
            }
        }
    }

    private var parallelTranslationPickerSheet: some View {
        TranslationPickerSheet(
            selectedCode: parallelTranslation,
            store: translationStore
        ) { code in
            showParallelPicker = false
            DispatchQueue.main.async {
                parallelTranslation = code
                Task { await loadParallelChapter() }
            }
        }
    }

    // MARK: - Reader Settings Sheet

    private var readerSettingsSheet: some View {
        NavigationStack {
            Form {
                Section(loc.language == .es ? "Modo Enfoque y Tipografía" : "Focus Mode & Typography") {
                    Button {
                        showSettings = false
                        DispatchQueue.main.async {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                                router.isFocusReadingMode = true
                            }
                        }
                    } label: {
                        Label(loc.s("focusReading"), systemImage: "book.pages.fill")
                            .foregroundStyle(VeritasPalette.gold)
                    }
                    HStack {
                        Text(loc.language == .es ? "Tamaño de letra" : "Font Size")
                        Spacer()
                        Text("\(Int(fontSize)) pt").foregroundStyle(VeritasPalette.muted)
                    }
                    Slider(value: $fontSize, in: 14...32, step: 1).tint(VeritasPalette.gold)
                    Picker(loc.language == .es ? "Tipografía" : "Font Family", selection: $fontStyle) {
                        Text("Serif").tag("serif")
                        Text("Sans").tag("sans")
                        Text("Rounded").tag("rounded")
                    }
                    Picker(loc.language == .es ? "Espaciado" : "Line Spacing", selection: $lineSpacingMode) {
                        Text(loc.language == .es ? "Compacto" : "Compact").tag("compact")
                        Text(loc.language == .es ? "Equilibrado" : "Relaxed").tag("relaxed")
                        Text(loc.language == .es ? "Amplio" : "Spacious").tag("spacious")
                    }
                    Toggle(loc.language == .es ? "Números de versículo" : "Show Verse Numbers", isOn: $showNumbers)
                    Toggle(loc.language == .es ? "Palabras de Jesús en rojo" : "Red-Letter Words of Jesus", isOn: $showRedLetter)
                    Toggle("OLED", isOn: $oledMode)
                    Toggle(loc.language == .es ? "Mantener pantalla encendida" : "Keep Screen Awake", isOn: $keepScreenAwake)
                }
                Section(loc.language == .es ? "Vista Paralela" : "Parallel View") {
                    Toggle(loc.language == .es ? "Mostrar traducción paralela" : "Show Parallel Translation", isOn: $showParallel)
                    Picker(loc.language == .es ? "Segunda traducción" : "Second Translation", selection: $parallelTranslation) {
                        ForEach(translationStore.translations) { tr in
                            Text("\(tr.code) — \(tr.name)").tag(tr.code)
                        }
                    }
                }
            }
            .navigationTitle(loc.language == .es ? "Ajustes de Lectura" : "Reader Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = false
                        if showParallel { Task { await loadParallelChapter() } }
                    } label: {
                        Text(loc.s("done"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Safe Navigation & Data Methods

    private func goToPreviousChapter() {
        if router.readerChapter > 1 {
            router.readerChapter -= 1
        } else if let idx = BibleCatalog.books.firstIndex(where: { $0.name == currentBook.name }), idx > 0 {
            let prev = BibleCatalog.books[idx - 1]
            router.readerBook = prev.name
            router.readerChapter = prev.chapters
        }
    }

    private func goToNextChapter() {
        if router.readerChapter < currentBook.chapters {
            router.readerChapter += 1
        } else if let idx = BibleCatalog.books.firstIndex(where: { $0.name == currentBook.name }), idx + 1 < BibleCatalog.books.count {
            let next = BibleCatalog.books[idx + 1]
            router.readerBook = next.name
            router.readerChapter = 1
        }
    }

    private func sanitizeVerses(_ input: [BibleVerse]) -> [BibleVerse] {
        var seen = Set<Int>()
        var clean: [BibleVerse] = []
        clean.reserveCapacity(input.count)
        for v in input {
            guard v.verse > 0, !seen.contains(v.verse) else { continue }
            let text = Base44Client.cleanBollsText(v.text)
            let lower = text.lowercased()
            // Reject empty verses or Biblica takedown protest notices
            guard !text.isEmpty,
                  !lower.contains("biblica, inc."),
                  !lower.contains("prohibió usar la traducción"),
                  !lower.contains("prohibited me from using") else { continue }
            seen.insert(v.verse)
            clean.append(BibleVerse(book: v.book, chapter: v.chapter, verse: v.verse, text: text, translation: v.translation, red_letter: v.red_letter))
        }
        return clean.sorted { $0.verse < $1.verse }
    }

    private static let isoFormatter = ISO8601DateFormatter()

    private func loadChapter() async {
        let targetBook = currentBook
        let targetChapter = router.readerChapter
        let targetTranslation = router.readerTranslation

        // 0. Instant 0ms offline disk load — re-sanitized so old cached artifacts or takedown strings never appear!
        if let local = offlineBible.loadLocalChapter(
            translation: targetTranslation,
            bookNum: targetBook.num,
            chapter: targetChapter
        ) {
            let sanitized = sanitizeVerses(local)
            if !sanitized.isEmpty {
                guard !Task.isCancelled,
                      currentBook.num == targetBook.num,
                      router.readerChapter == targetChapter,
                      router.readerTranslation == targetTranslation else { return }
                self.verses = sanitized
                self.chapterRevision &+= 1
                self.isLoading = false
                self.loadError = nil
                recordReading()
                return
            }
        }

        isLoading = true
        loadError = nil

        // 1. Direct Bolls.life /get-text/ fetch + clean cache
        do {
            let bollsVerses = try await Base44Client.shared.fetchBollsChapter(
                bookNum: targetBook.num,
                chapter: targetChapter,
                translation: targetTranslation
            )
            guard !Task.isCancelled,
                  currentBook.num == targetBook.num,
                  router.readerChapter == targetChapter,
                  router.readerTranslation == targetTranslation else { return }
            let sanitized = sanitizeVerses(bollsVerses)
            if !sanitized.isEmpty {
                self.verses = sanitized
                self.chapterRevision &+= 1
                offlineBible.saveLocalChapter(translation: targetTranslation, bookNum: targetBook.num, chapter: targetChapter, verses: sanitized)
                self.isLoading = false
                recordReading()
                return
            }
        } catch is CancellationError {
            return
        } catch {}

        guard !Task.isCancelled,
              currentBook.num == targetBook.num,
              router.readerChapter == targetChapter,
              router.readerTranslation == targetTranslation else { return }

        // 2. Fallback to Base44 server getChapter (e.g. for NIV/NVI or offline-protected versions)
        do {
            let res: ChapterResponse = try await Base44Client.shared.invokeFunction("getChapter", payload: [
                "book": targetBook.name,
                "chapter": targetChapter,
                "translation": targetTranslation
            ])
            guard !Task.isCancelled,
                  currentBook.num == targetBook.num,
                  router.readerChapter == targetChapter,
                  router.readerTranslation == targetTranslation else { return }
            if let list = res.verses {
                let sanitized = sanitizeVerses(list)
                if !sanitized.isEmpty {
                    self.verses = sanitized
                    self.chapterRevision &+= 1
                    offlineBible.saveLocalChapter(translation: targetTranslation, bookNum: targetBook.num, chapter: targetChapter, verses: sanitized)
                    self.isLoading = false
                    recordReading()
                    return
                }
            }
        } catch is CancellationError {
            return
        } catch {}

        guard !Task.isCancelled,
              currentBook.num == targetBook.num,
              router.readerChapter == targetChapter,
              router.readerTranslation == targetTranslation else { return }

        self.loadError = loc.language == .es
            ? "No se pudo cargar \(targetBook.localizedName(.es)) \(targetChapter) (\(targetTranslation)). Prueba otra versión o verifica tu conexión."
            : "Unable to load \(targetBook.name) \(targetChapter) (\(targetTranslation)). Try another version or check your connection."
        self.isLoading = false
    }

    private func loadParallelChapter() async {
        let targetBookNum = currentBook.num
        let targetChapter = router.readerChapter
        let targetParallel = parallelTranslation
        if let local = offlineBible.loadLocalChapter(translation: targetParallel, bookNum: targetBookNum, chapter: targetChapter) {
            let clean = sanitizeVerses(local)
            if !clean.isEmpty {
                self.parallelVerses = clean
                self.parallelTextByVerse = Dictionary(clean.map { ($0.verse, $0.text) }, uniquingKeysWith: { first, _ in first })
                return
            }
        }
        if let list = try? await Base44Client.shared.fetchBollsChapter(
            bookNum: targetBookNum,
            chapter: targetChapter,
            translation: targetParallel
        ) {
            guard !Task.isCancelled,
                  currentBook.num == targetBookNum,
                  router.readerChapter == targetChapter,
                  parallelTranslation == targetParallel else { return }
            let clean = sanitizeVerses(list)
            self.parallelVerses = clean
            self.parallelTextByVerse = Dictionary(clean.map { ($0.verse, $0.text) }, uniquingKeysWith: { first, _ in first })
            offlineBible.saveLocalChapter(translation: targetParallel, bookNum: targetBookNum, chapter: targetChapter, verses: clean)
        }
    }

    private func recordReading() {
        guard auth.isAuthenticated else { return }
        let bookName = currentBook.name
        let chap = router.readerChapter
        let tr = router.readerTranslation
        Task {
            let payload: [String: Any] = [
                "book": bookName,
                "chapter": chap,
                "translation": tr,
                "completed_at": Self.isoFormatter.string(from: Date())
            ]
            let _: ReadingProgressItem? = try? await Base44Client.shared.createEntity("ReadingProgress", data: payload)
        }
    }

    private func loadAnnotations() async {
        guard auth.isAuthenticated else {
            highlightsByVerse = [:]
            bookmarksByVerse = [:]
            notesByVerse = [:]
            return
        }
        let targetBook = currentBook.name
        let targetChapter = router.readerChapter
        let filter: [String: Any] = ["book": targetBook, "chapter": targetChapter]

        async let hTask: [UserHighlight] = (try? Base44Client.shared.listEntities("UserHighlight", limit: 200, filter: filter)) ?? []
        async let bTask: [BookmarkItem] = (try? Base44Client.shared.listEntities("Bookmark", limit: 200, filter: filter)) ?? []
        async let nTask: [UserNote] = (try? Base44Client.shared.listEntities("UserNote", limit: 200, filter: filter)) ?? []

        let (hs, bs, ns) = await (hTask, bTask, nTask)
        guard !Task.isCancelled, currentBook.name == targetBook, router.readerChapter == targetChapter else { return }

        // Crash-safe uniquingKeysWith + local book/chapter guard (NEVER crashes on duplicate keys!)
        let matchingH = hs.filter { ($0.book ?? targetBook).caseInsensitiveCompare(targetBook) == .orderedSame && ($0.chapter ?? targetChapter) == targetChapter }
        let matchingB = bs.filter { ($0.book ?? targetBook).caseInsensitiveCompare(targetBook) == .orderedSame && ($0.chapter ?? targetChapter) == targetChapter }
        let matchingN = ns.filter { ($0.book ?? targetBook).caseInsensitiveCompare(targetBook) == .orderedSame && ($0.chapter ?? targetChapter) == targetChapter }

        highlightsByVerse = Dictionary(matchingH.compactMap { h in h.verse.map { ($0, h) } }, uniquingKeysWith: { first, _ in first })
        bookmarksByVerse = Dictionary(matchingB.compactMap { b in b.verse.map { ($0, b) } }, uniquingKeysWith: { first, _ in first })
        notesByVerse = Dictionary(matchingN.compactMap { n in n.verse.map { ($0, n) } }, uniquingKeysWith: { first, _ in first })
    }

    private func toggleHighlight(verse: BibleVerse, color: String) async {
        guard auth.isAuthenticated else { auth.showAuthSheet = true; return }
        let ref = "\(currentBook.name) \(router.readerChapter):\(verse.verse) \(router.readerTranslation)"
        if let existing = highlightsByVerse[verse.verse] {
            if let updated: UserHighlight = try? await Base44Client.shared.updateEntity("UserHighlight", id: existing.id, data: ["color": color]) {
                highlightsByVerse[verse.verse] = updated
            }
        } else {
            let payload: [String: Any] = [
                "verse_ref": ref, "book": currentBook.name, "chapter": router.readerChapter,
                "verse": verse.verse, "translation": router.readerTranslation, "color": color
            ]
            if let created: UserHighlight = try? await Base44Client.shared.createEntity("UserHighlight", data: payload) {
                highlightsByVerse[verse.verse] = created
            }
        }
    }

    private func removeHighlight(verse: BibleVerse) async {
        guard let existing = highlightsByVerse[verse.verse] else { return }
        highlightsByVerse.removeValue(forKey: verse.verse)
        try? await Base44Client.shared.deleteEntity("UserHighlight", id: existing.id)
    }

    private func toggleBookmark(verse: BibleVerse) async {
        guard auth.isAuthenticated else { auth.showAuthSheet = true; return }
        if let existing = bookmarksByVerse[verse.verse] {
            bookmarksByVerse.removeValue(forKey: verse.verse)
            try? await Base44Client.shared.deleteEntity("Bookmark", id: existing.id)
        } else {
            let ref = "\(currentBook.name) \(router.readerChapter):\(verse.verse) \(router.readerTranslation)"
            let payload: [String: Any] = [
                "verse_ref": ref, "book": currentBook.name, "chapter": router.readerChapter,
                "verse": verse.verse, "translation": router.readerTranslation, "label": String(verse.text.prefix(80))
            ]
            if let created: BookmarkItem = try? await Base44Client.shared.createEntity("Bookmark", data: payload) {
                bookmarksByVerse[verse.verse] = created
            }
        }
    }

    private func saveNote(verse: BibleVerse) async {
        guard auth.isAuthenticated else { auth.showAuthSheet = true; return }
        let trimmed = noteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        saveNoteError = nil
        do {
            if let existing = notesByVerse[verse.verse] {
                let updated: UserNote = try await Base44Client.shared.updateEntity("UserNote", id: existing.id, data: ["note_text": trimmed])
                notesByVerse[verse.verse] = updated
            } else {
                let ref = "\(currentBook.name) \(router.readerChapter):\(verse.verse) \(router.readerTranslation)"
                let payload: [String: Any] = [
                    "verse_ref": ref, "book": currentBook.name, "chapter": router.readerChapter,
                    "verse": verse.verse, "translation": router.readerTranslation, "note_text": trimmed, "is_private": true
                ]
                let created: UserNote = try await Base44Client.shared.createEntity("UserNote", data: payload)
                notesByVerse[verse.verse] = created
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            selectedVerse = nil
        } catch {
            saveNoteError = loc.language == .es
                ? "No se pudo guardar la nota. Verifica tu conexión e inténtalo de nuevo."
                : "Could not save note. Please check your connection and try again."
        }
    }

    private func fetchAIReflection(verse: BibleVerse) async {
        guard auth.isAuthenticated else { auth.showAuthSheet = true; return }
        loadingReflection = true
        defer { loadingReflection = false }
        let ref = "\(currentBook.name) \(router.readerChapter):\(verse.verse)"
        do {
            let res: VerseReflectionResponse = try await Base44Client.shared.invokeFunction("getVerseReflection", payload: [
                "verse_ref": ref,
                "verse_text": verse.text,
                "language": loc.language.rawValue
            ])
            aiReflectionText = [res.reflection, res.context, res.application, res.prayer]
                .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n\n")
        } catch {
            if let llm = try? await Base44Client.shared.invokeLLM(
                prompt: "Respond completely in \(loc.language.label). Provide a concise, warm theological insight and practical application for \(ref) (\(router.readerTranslation)): \"\(verse.text)\". Keep under 130 words."
            ), !llm.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                aiReflectionText = llm
            } else {
                aiReflectionText = loc.language == .es
                    ? "**\(ref)** nos recuerda la fidelidad constante del Padre. Lee este versículo despacio, subraya las palabras clave y ora pidiendo sabiduría práctica para vivir esta verdad hoy."
                    : "**\(ref)** anchors our heart in the Father's steady faithfulness. Read this verse slowly once more, note the phrase that stands out most, and ask the Father how to walk in it today."
            }
        }
    }
}

private struct VerseFrameBounds: Equatable {
    let minY: CGFloat
    let maxY: CGFloat
    var midY: CGFloat { (minY + maxY) * 0.5 }
}

private struct VisibleVersePreferenceKey: PreferenceKey {
    static var defaultValue: [Int: VerseFrameBounds] = [:]
    static func reduce(value: inout [Int: VerseFrameBounds], nextValue: () -> [Int: VerseFrameBounds]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

private struct BookChapterPickerSheet: View {
    let selectedBook: String
    let selectedChapter: Int
    let language: AppLanguage
    let onSelect: (String, Int) -> Void

    @State private var testament: String = "OT"
    @State private var chosenBook: BibleBook? = nil
    @State private var searchText: String = ""
    @Environment(\.dismiss) private var dismiss

    private var es: Bool { language == .es }

    private var filteredBooks: [BibleBook] {
        let base = searchText.trimmingCharacters(in: .whitespaces).isEmpty
            ? BibleCatalog.books.filter { $0.testament == testament }
            : BibleCatalog.books
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return base }
        return base.filter {
            $0.name.localizedCaseInsensitiveContains(q) ||
            $0.localizedName(language).localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            VeritasSheetHeader(
                title: chosenBook?.localizedName(language) ?? (es ? "Elegir Libro" : "Select Book"),
                leadingTitle: chosenBook != nil ? (es ? "Libros" : "Books") : nil,
                onLeading: chosenBook != nil ? { withAnimation(.easeInOut(duration: 0.18)) { chosenBook = nil } } : nil,
                trailingTitle: es ? "Cerrar" : "Done",
                trailingProminent: true
            ) {
                dismiss()
            }

            Divider().overlay(VeritasPalette.hairline)

            if let book = chosenBook {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(es ? "SELECCIONA UN CAPÍTULO" : "SELECT A CHAPTER")
                                .font(.caption.weight(.bold))
                                .tracking(1.2)
                                .foregroundStyle(VeritasPalette.muted)
                            Spacer()
                            Text("\(book.chapters) \(es ? "capítulos" : "chapters")")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(VeritasPalette.gold)
                        }

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10) {
                            ForEach(1...max(1, book.chapters), id: \.self) { ch in
                                let isCurrent = (book.name == selectedBook && ch == selectedChapter)
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    onSelect(book.name, ch)
                                } label: {
                                    Text("\(ch)")
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .underline(false)
                                        .frame(maxWidth: .infinity, minHeight: 50)
                                        .background(isCurrent ? VeritasPalette.activePillBg : VeritasPalette.card)
                                        .foregroundStyle(isCurrent ? VeritasPalette.activePillFg : VeritasPalette.foreground)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(isCurrent ? VeritasPalette.gold : VeritasPalette.hairline, lineWidth: isCurrent ? 1.5 : 1)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(16)
                }
            } else {
                VStack(spacing: 12) {
                    // Warm Search Field
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").foregroundStyle(VeritasPalette.muted)
                        TextField(es ? "Buscar libro de la Biblia..." : "Search Bible books...", text: $searchText)
                            .font(.subheadline)
                            .autocorrectionDisabled()
                        if !searchText.isEmpty {
                            Button { searchText = "" } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(VeritasPalette.muted)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                    .padding(.horizontal, 16)
                    .padding(.top, 12)

                    // Contemporary OT | NT Pill Switcher
                    HStack(spacing: 8) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) { testament = "OT" }
                        } label: {
                            Text(es ? "Antiguo Testamento" : "Old Testament")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .veritasCleanPill(prominent: testament == "OT", horizontalPadding: 12, verticalPadding: 10)
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) { testament = "NT" }
                        } label: {
                            Text(es ? "Nuevo Testamento" : "New Testament")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .veritasCleanPill(prominent: testament == "NT", horizontalPadding: 12, verticalPadding: 10)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 16)

                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(filteredBooks) { book in
                                let isCurrent = (book.name == selectedBook)
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    if book.chapters <= 1 {
                                        onSelect(book.name, 1)
                                    } else {
                                        withAnimation(.easeInOut(duration: 0.18)) { chosenBook = book }
                                    }
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(book.localizedName(language))
                                                .font(.system(size: 15.5, weight: .semibold, design: .serif))
                                                .foregroundStyle(isCurrent ? VeritasPalette.gold : VeritasPalette.foreground)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.82)
                                                .underline(false)
                                            Text("\(book.chapters) \(es ? "cap" : "ch")")
                                                .font(.caption2)
                                                .foregroundStyle(VeritasPalette.muted)
                                                .underline(false)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(isCurrent ? VeritasPalette.gold : VeritasPalette.muted.opacity(0.6))
                                    }
                                    .padding(13)
                                    .background(VeritasPalette.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                                            .stroke(isCurrent ? VeritasPalette.gold : VeritasPalette.hairline, lineWidth: isCurrent ? 1.5 : 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                    }
                }
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .onAppear {
            let current = BibleCatalog.book(named: selectedBook)
            testament = current.testament
            chosenBook = current
        }
    }
}

private struct TranslationPickerSheet: View {
    let selectedCode: String
    @ObservedObject var store: TranslationStore
    let onSelect: (String) -> Void

    @ObservedObject var loc = LocalizationManager.shared
    @State private var searchText: String = ""
    @State private var selectedLanguage: String = "All"
    @Environment(\.dismiss) private var dismiss

    private var es: Bool { loc.language == .es }
    private var popularCodes: [String] {
        es ? ["BTX3", "RVR1960", "NTV", "NVI", "LBLA", "KJV", "ESV", "NIV"]
           : ["KJV", "ESV", "NIV", "NLT", "NKJV", "BTX3", "RVR1960", "NTV"]
    }

    private var visibleLanguages: [String] {
        let langs = selectedLanguage == "All" ? store.languages : [selectedLanguage]
        guard !searchText.isEmpty else { return langs }
        return langs.filter { lang in !filteredTranslations(in: lang).isEmpty }
    }

    private func filteredTranslations(in lang: String) -> [BibleTranslationOption] {
        let list = store.translations.filter { $0.language == lang }
        guard !searchText.isEmpty else { return list }
        return list.filter {
            $0.code.localizedCaseInsensitiveContains(searchText) ||
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.language.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            VeritasSheetHeader(
                title: es ? "Versiones de la Biblia (\(store.translations.count))" : "Bible Versions (\(store.translations.count))",
                trailingTitle: loc.s("done"),
                trailingProminent: true
            ) {
                dismiss()
            }

            Divider().overlay(VeritasPalette.hairline)

            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(VeritasPalette.muted)
                    TextField(es ? "Buscar versión (BTX3, RVR1960, NTV, KJV...)" : "Search version (KJV, ESV, BTX3, RVR1960...)", text: $searchText)
                        .font(.subheadline)
                        .autocorrectionDisabled()
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(VeritasPalette.muted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(VeritasPalette.card)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                .padding(.horizontal, 16)
                .padding(.top, 12)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(["All"] + store.languages, id: \.self) { lang in
                            let active = selectedLanguage == lang
                            Button {
                                selectedLanguage = lang
                            } label: {
                                Text(lang == "All" ? loc.s("all") : lang)
                                    .font(.caption.weight(.semibold))
                                    .veritasCleanPill(prominent: active, horizontalPadding: 13, verticalPadding: 7)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        if searchText.isEmpty && selectedLanguage == "All" {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(es ? "VERSIONES POPULARES" : "POPULAR VERSIONS")
                                    .font(.caption.weight(.bold))
                                    .tracking(1.2)
                                    .foregroundStyle(VeritasPalette.muted)
                                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                                    ForEach(popularCodes, id: \.self) { code in
                                        let active = selectedCode.caseInsensitiveCompare(code) == .orderedSame
                                        Button {
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            onSelect(code)
                                        } label: {
                                            Text(code)
                                                .font(.caption.weight(.bold))
                                                .frame(maxWidth: .infinity)
                                                .veritasCleanPill(
                                                    prominent: active,
                                                    fill: active ? VeritasPalette.gold : VeritasPalette.card,
                                                    foreground: active ? Color.black : VeritasPalette.foreground,
                                                    horizontalPadding: 6,
                                                    verticalPadding: 10
                                                )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        ForEach(visibleLanguages, id: \.self) { langGroup in
                            let items = filteredTranslations(in: langGroup)
                            if !items.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("\(langGroup.uppercased()) (\(items.count))")
                                        .font(.caption.weight(.bold))
                                        .tracking(1.2)
                                        .foregroundStyle(VeritasPalette.muted)
                                        .padding(.top, 4)

                                    ForEach(items) { tr in
                                        let active = selectedCode.caseInsensitiveCompare(tr.code) == .orderedSame
                                        Button {
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            onSelect(tr.code)
                                        } label: {
                                            HStack(spacing: 12) {
                                                Text(tr.code)
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(active ? Color.black : VeritasPalette.gold)
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 6)
                                                    .background(active ? VeritasPalette.gold : VeritasPalette.gold.opacity(0.14))
                                                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                                Text(tr.name)
                                                    .font(.subheadline.weight(.medium))
                                                    .foregroundStyle(VeritasPalette.foreground)
                                                    .lineLimit(2)
                                                    .multilineTextAlignment(.leading)
                                                    .underline(false)
                                                Spacer()
                                                if active {
                                                    Image(systemName: "checkmark.circle.fill")
                                                        .foregroundStyle(VeritasPalette.gold)
                                                }
                                            }
                                            .padding(13)
                                            .background(VeritasPalette.card)
                                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                                    .stroke(active ? VeritasPalette.gold : VeritasPalette.hairline, lineWidth: active ? 1.5 : 1)
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                }
            }
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .task {
            await store.syncFromBollsIfNeeded()
        }
    }
}

private enum FocusPaperTheme: String, CaseIterable, Identifiable {
    case parchment
    case sepia
    case charcoal
    case oled

    var id: String { rawValue }

    var background: Color {
        switch self {
        case .parchment: return Color(hex: "#F9F5ED")
        case .sepia: return Color(hex: "#F1E5CE")
        case .charcoal: return Color(hex: "#151412")
        case .oled: return Color.black
        }
    }

    var backgroundEdge: Color {
        switch self {
        case .parchment: return Color(hex: "#F2EBD9")
        case .sepia: return Color(hex: "#E6D5B6")
        case .charcoal: return Color(hex: "#1B1916")
        case .oled: return Color(hex: "#070605")
        }
    }

    var ink: Color {
        switch self {
        case .parchment: return Color(hex: "#1E1B18")
        case .sepia: return Color(hex: "#2B2016")
        case .charcoal: return Color(hex: "#EFE8DC")
        case .oled: return Color(hex: "#F4EFE6")
        }
    }

    var secondaryInk: Color {
        switch self {
        case .parchment: return Color(hex: "#6B645A")
        case .sepia: return Color(hex: "#6E5A42")
        case .charcoal: return Color(hex: "#A8A095")
        case .oled: return Color(hex: "#9A9288")
        }
    }

    var accent: Color {
        switch self {
        case .parchment: return Color(hex: "#9A7234")
        case .sepia: return Color(hex: "#8A5E2B")
        case .charcoal, .oled: return Color(hex: "#D9B77E")
        }
    }

    var accentForeground: Color {
        switch self {
        case .parchment, .sepia: return Color.white
        case .charcoal, .oled: return Color(hex: "#12110E")
        }
    }

    var redLetter: Color {
        switch self {
        case .parchment, .sepia: return Color(hex: "#A32A29")
        case .charcoal, .oled: return Color(hex: "#E57373")
        }
    }

    var surface: Color {
        switch self {
        case .parchment: return Color.black.opacity(0.06)
        case .sepia: return Color(hex: "#2B2016").opacity(0.08)
        case .charcoal: return Color.white.opacity(0.08)
        case .oled: return Color.white.opacity(0.10)
        }
    }

    var chromeBackground: Color {
        switch self {
        case .parchment: return Color(hex: "#FCF9F2").opacity(0.96)
        case .sepia: return Color(hex: "#F5EAD4").opacity(0.96)
        case .charcoal: return Color(hex: "#1E1C19").opacity(0.96)
        case .oled: return Color(hex: "#12110F").opacity(0.97)
        }
    }

    var chromeBorder: Color {
        switch self {
        case .parchment, .sepia: return Color.black.opacity(0.14)
        case .charcoal, .oled: return Color(hex: "#D9B77E").opacity(0.35)
        }
    }

    var swatchColor: Color { background }
}
