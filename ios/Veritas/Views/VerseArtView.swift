import PhotosUI
import SwiftUI

struct VerseArtView: View {
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var loc = LocalizationManager.shared

    @State private var verseRef: String = "Psalm 23:1"
    @State private var verseText: String = "The LORD is my shepherd; I shall not want."
    @State private var bgMode: String = "photo" // photo | gradient
    @State private var photoCategory: String = "all"
    @State private var selectedPhotoId: String = "mountains"
    @State private var selectedGradientId: String = "dark_gold"
    @State private var loadedPhotoImage: UIImage? = nil
    @State private var customPhotoItem: PhotosPickerItem? = nil

    // Visual tuning controls
    @State private var isGrayscale: Bool = false
    @State private var overlayOpacity: Double = 0.52
    @State private var fontDesignName: String = "serif" // serif | italic | sans | rounded
    @State private var fontSizeOffset: Double = 22
    @State private var textAlignmentMode: String = "center" // leading | center | trailing
    @State private var aspectRatioMode: String = "square" // square | portrait | story
    @State private var showBrandWatermark: Bool = true

    // AI Image generation
    @State private var aiImageURL: URL? = nil
    @State private var isGeneratingAI: Bool = false

    private let gradientTemplates: [(id: String, name: String, bg1: Color, bg2: Color, fg: Color, accent: Color)] = [
        ("dark_gold", "Gold", Color(hex: "#0A0F1E"), Color(hex: "#1A1400"), Color(hex: "#FBF3E4"), Color(hex: "#FBBF24")),
        ("midnight", "Midnight", Color(hex: "#0F0C29"), Color(hex: "#302B63"), Color(hex: "#E0E7FF"), Color(hex: "#A78BFA")),
        ("sunrise", "Sunrise", Color(hex: "#9A3412"), Color(hex: "#EA580C"), Color(hex: "#FFF7ED"), Color(hex: "#FDE68A")),
        ("ocean", "Ocean", Color(hex: "#004E72"), Color(hex: "#0284C7"), Color(hex: "#F0F9FF"), Color(hex: "#BAE6FD")),
        ("forest", "Forest", Color(hex: "#134E4A"), Color(hex: "#2D6A4F"), Color(hex: "#F0FDF4"), Color(hex: "#A7F3D0")),
        ("rose", "Rose", Color(hex: "#881337"), Color(hex: "#BE123C"), Color(hex: "#FFF1F2"), Color(hex: "#FDA4AF")),
        ("parchment", "Parchment", Color(hex: "#FDF6E3"), Color(hex: "#E8D5A3"), Color(hex: "#4A2C0A"), Color(hex: "#92400E")),
        ("cosmic", "Cosmic", Color(hex: "#1A0533"), Color(hex: "#0D1B4B"), Color(hex: "#E9D5FF"), Color(hex: "#C084FC")),
        ("obsidian", "Obsidian", Color(hex: "#09090B"), Color(hex: "#1C1917"), Color(hex: "#FAFAF9"), Color(hex: "#D9B77E")),
        ("ivory", "Ivory", Color(hex: "#F7F3EE"), Color(hex: "#E5DDD0"), Color(hex: "#1C1917"), Color(hex: "#9E7538"))
    ]

    private var photoCategories: [(id: String, label: String)] {
        if loc.language == .es {
            return [
                ("all", "Todas (\(VeritasPhotoCatalog.items.count))"),
                ("nature", "Naturaleza"),
                ("sky", "Cielo y Luz"),
                ("water", "Agua"),
                ("sacred", "Sagrado"),
                ("night", "Noche"),
                ("floral", "Flores")
            ]
        }
        return [
            ("all", "All (\(VeritasPhotoCatalog.items.count))"),
            ("nature", "Nature"),
            ("sky", "Sky & Light"),
            ("water", "Water"),
            ("sacred", "Sacred"),
            ("night", "Night"),
            ("floral", "Floral")
        ]
    }

    private var filteredPhotos: [CuratedPhotoItem] {
        if photoCategory == "all" { return VeritasPhotoCatalog.items }
        return VeritasPhotoCatalog.items.filter { $0.category == photoCategory }
    }

    private var activeGradient: (id: String, name: String, bg1: Color, bg2: Color, fg: Color, accent: Color) {
        gradientTemplates.first { $0.id == selectedGradientId } ?? gradientTemplates[0]
    }

    private var activeFontDesign: Font.Design {
        switch fontDesignName {
        case "rounded": return .rounded
        case "sans": return .default
        default: return .serif
        }
    }

    private var activeTextAlignment: TextAlignment {
        switch textAlignmentMode {
        case "leading": return .leading
        case "trailing": return .trailing
        default: return .center
        }
    }

    private var activeHAlignment: HorizontalAlignment {
        switch textAlignmentMode {
        case "leading": return .leading
        case "trailing": return .trailing
        default: return .center
        }
    }

    private var canvasHeight: CGFloat {
        switch aspectRatioMode {
        case "story": return 460
        case "portrait": return 380
        default: return 320
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                // Live Canvas (Full-bleed with pulsing golden border, zero muddy dark shadow)
                artCardCanvas
                    .frame(height: canvasHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(VeritasGoldPulseOverlay(cornerRadius: 24, intensity: 0.85))

                // Background Mode Switcher (28 Photos + Library vs 10 Gradients)
                Picker("Background", selection: $bgMode) {
                    Text(loc.language == .es ? "Fotos (\(VeritasPhotoCatalog.items.count) + Galería)" : "Photos (\(VeritasPhotoCatalog.items.count) + Library)").tag("photo")
                    Text(loc.language == .es ? "Degradados (\(gradientTemplates.count))" : "Gradients (\(gradientTemplates.count))").tag("gradient")
                }
                .pickerStyle(.segmented)

                if bgMode == "photo" {
                    // Photo Category Filter Pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(photoCategories, id: \.id) { cat in
                                let active = photoCategory == cat.id
                                Button(cat.label) {
                                    withAnimation(.easeInOut(duration: 0.16)) { photoCategory = cat.id }
                                }
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(active ? VeritasPalette.gold : VeritasPalette.card)
                                .foregroundStyle(active ? Color.black : VeritasPalette.foreground)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(active ? Color.clear : VeritasPalette.hairline, lineWidth: 1))
                            }
                        }
                    }

                    // 28 Curated High-Res Photos + iPhone PhotosPicker
                    let myPhotoLabel = loc.language == .es ? "Mi Foto" : "My Photo"
                    let currentLang = loc.language
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 10) {
                            PhotosPicker(selection: $customPhotoItem, matching: .images) {
                                VStack(spacing: 6) {
                                    Image(systemName: "photo.on.rectangle.angled")
                                        .font(.title3)
                                        .foregroundStyle(VeritasPalette.gold)
                                    Text(myPhotoLabel)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(VeritasPalette.foreground)
                                }
                                .frame(width: 80, height: 80)
                                .background(VeritasPalette.card)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(VeritasPalette.gold, style: StrokeStyle(lineWidth: 1.5, dash: [4])))
                            }

                            ForEach(filteredPhotos) { opt in
                                let active = selectedPhotoId == opt.id
                                Button {
                                    selectedPhotoId = opt.id
                                    Task { await loadRemotePhoto(opt.id) }
                                } label: {
                                    ZStack(alignment: .bottom) {
                                        CachedPhotoBackground(urlString: opt.url, grayscale: false, contrast: 1.0)
                                            .frame(width: 80, height: 80)
                                        Text(opt.label(currentLang))
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(Color.white)
                                            .lineLimit(1)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 3)
                                            .padding(.horizontal, 4)
                                            .background(Color.black.opacity(0.62))
                                    }
                                    .frame(width: 80, height: 80)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(active ? VeritasPalette.gold : Color.clear, lineWidth: 2.5)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Photo Visual Controls
                    VStack(spacing: 10) {
                        HStack {
                            Text(loc.language == .es ? "Oscuridad" : "Dark Veil").font(.caption).foregroundStyle(VeritasPalette.muted)
                            Slider(value: $overlayOpacity, in: 0.10...0.85).tint(VeritasPalette.gold)
                        }
                        HStack {
                            Text(loc.language == .es ? "Tamaño de texto" : "Text Size").font(.caption).foregroundStyle(VeritasPalette.muted)
                            Slider(value: $fontSizeOffset, in: 16...30, step: 1).tint(VeritasPalette.gold)
                        }
                        Toggle(loc.language == .es ? "Estilo editorial monocromático" : "Monochrome Editorial Look", isOn: $isGrayscale)
                            .font(.subheadline)
                        Toggle(loc.language == .es ? "Mostrar sello VERITAS" : "Show VERITAS Signature", isOn: $showBrandWatermark)
                            .font(.subheadline)
                    }
                    .padding(14)
                    .background(VeritasPalette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 10) {
                            ForEach(gradientTemplates, id: \.id) { g in
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) { selectedGradientId = g.id }
                                } label: {
                                    VStack(spacing: 6) {
                                        LinearGradient(colors: [g.bg1, g.bg2], startPoint: .topLeading, endPoint: .bottomTrailing)
                                            .frame(width: 58, height: 58)
                                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                    .stroke(selectedGradientId == g.id ? VeritasPalette.gold : Color.white.opacity(0.2), lineWidth: selectedGradientId == g.id ? 2.5 : 1)
                                            )
                                        Text(g.name)
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(VeritasPalette.foreground)
                                    }
                                }
                            }
                        }
                    }
                }

                // Aspect Ratio, Font & Alignment Controls
                Picker("Ratio", selection: $aspectRatioMode) {
                    Text("1:1").tag("square")
                    Text("4:5").tag("portrait")
                    Text("9:16 Story").tag("story")
                }
                .pickerStyle(.segmented)

                HStack(spacing: 10) {
                    Picker("Font", selection: $fontDesignName) {
                        Text("Serif").tag("serif")
                        Text("Italic").tag("italic")
                        Text("Clean").tag("sans")
                        Text("Soft").tag("rounded")
                    }
                    .pickerStyle(.segmented)
                }

                Picker("Align", selection: $textAlignmentMode) {
                    Image(systemName: "text.alignleft").tag("leading")
                    Image(systemName: "text.aligncenter").tag("center")
                    Image(systemName: "text.alignright").tag("trailing")
                }
                .pickerStyle(.segmented)

                // Verse Inputs
                VStack(spacing: 10) {
                    TextField(loc.language == .es ? "Referencia bíblica" : "Verse Reference", text: $verseRef)
                        .padding(12)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))

                    TextEditor(text: $verseText)
                        .frame(minHeight: 86)
                        .padding(8)
                        .background(VeritasPalette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(VeritasPalette.hairline, lineWidth: 1))
                }

                // Quick Popular Verses
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(loc.featuredVerses) { v in
                            Button(v.ref) {
                                verseRef = v.ref
                                verseText = v.text
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(VeritasPalette.surface)
                            .foregroundStyle(VeritasPalette.foreground)
                            .clipShape(Capsule())
                        }
                    }
                }

                // Share & AI Artwork Buttons
                HStack(spacing: 12) {
                    Button {
                        renderAndShare()
                    } label: {
                        Label(loc.language == .es ? "Compartir" : "Share Card", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(VeritasPalette.gold)
                            .foregroundStyle(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    Button {
                        Task { await generateAIArtwork() }
                    } label: {
                        HStack {
                            if isGeneratingAI { ProgressView() } else { Image(systemName: "sparkles") }
                            Text(isGeneratingAI ? "..." : (loc.language == .es ? "Arte IA" : "AI Artwork"))
                                .font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .foregroundStyle(VeritasPalette.gold)
                        .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card)
                    }
                    .buttonStyle(.plain)
                    .disabled(isGeneratingAI)
                }

                if let aiImageURL {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(loc.language == .es ? "ARTE GENERADO POR IA" : "AI GENERATED ARTWORK")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(VeritasPalette.muted)
                        AsyncImage(url: aiImageURL) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            case .failure:
                                Text("Could not display generated image.").font(.caption).foregroundStyle(VeritasPalette.muted)
                            default:
                                ProgressView().tint(VeritasPalette.gold).frame(maxWidth: .infinity).padding(40)
                            }
                        }
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 100)
        }
        .background(VeritasPalette.background.ignoresSafeArea())
        .navigationTitle(loc.s("verseArtStudio"))
        .navigationBarTitleDisplayMode(.large)
        .task {
            if verseText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let first = loc.featuredVerses.first {
                verseRef = first.ref
                verseText = first.text
            }
            if loadedPhotoImage == nil {
                await loadRemotePhoto(selectedPhotoId)
            }
        }
        .onChange(of: customPhotoItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    loadedPhotoImage = img
                    selectedPhotoId = "custom"
                }
            }
        }
    }

    private var artCardCanvas: some View {
        let isPhoto = (bgMode == "photo")
        let fgColor = isPhoto ? Color.white : activeGradient.fg
        let accentColor = isPhoto ? Color(hex: "#D9B77E") : activeGradient.accent
        let baseFont: Font = fontDesignName == "italic"
            ? .system(size: fontSizeOffset, weight: .regular, design: .serif).italic()
            : .system(size: fontSizeOffset, weight: .regular, design: activeFontDesign)

        return ZStack {
            if isPhoto, let uiImg = loadedPhotoImage {
                GeometryReader { geo in
                    Image(uiImage: uiImg)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .saturation(isGrayscale ? 0 : 1)
                }
                Color.black.opacity(overlayOpacity)
            } else {
                LinearGradient(colors: [activeGradient.bg1, activeGradient.bg2], startPoint: .topLeading, endPoint: .bottomTrailing)
            }

            VStack(alignment: activeHAlignment, spacing: 16) {
                if showBrandWatermark {
                    Text("VERITAS")
                        .font(.system(size: 11, weight: .semibold, design: .serif))
                        .tracking(3.5)
                        .foregroundStyle(accentColor)
                }
                Spacer(minLength: 8)
                Text("“\(verseText)”")
                    .font(baseFont)
                    .lineSpacing(6)
                    .multilineTextAlignment(activeTextAlignment)
                    .foregroundStyle(fgColor)
                    .shadow(color: Color.black.opacity(isPhoto ? 0.55 : 0), radius: 6)

                HStack(spacing: 10) {
                    if textAlignmentMode != "leading" {
                        Rectangle().fill(accentColor.opacity(0.6)).frame(width: 30, height: 1)
                    }
                    Text(verseRef)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accentColor)
                    if textAlignmentMode != "trailing" {
                        Rectangle().fill(accentColor.opacity(0.6)).frame(width: 30, height: 1)
                    }
                }
                Spacer(minLength: 8)
            }
            .frame(maxWidth: .infinity, alignment: activeHAlignment == .leading ? .leading : (activeHAlignment == .trailing ? .trailing : .center))
            .padding(28)
        }
        .frame(maxWidth: .infinity)
    }

    private func exportArtCanvas(size: CGSize) -> some View {
        let isPhoto = (bgMode == "photo")
        let fgColor = isPhoto ? Color.white : activeGradient.fg
        let accentColor = isPhoto ? Color(hex: "#D9B77E") : activeGradient.accent
        let baseFont: Font = fontDesignName == "italic"
            ? .system(size: fontSizeOffset, weight: .regular, design: .serif).italic()
            : .system(size: fontSizeOffset, weight: .regular, design: activeFontDesign)

        return ZStack {
            if isPhoto, let uiImg = loadedPhotoImage {
                Image(uiImage: uiImg)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: size.width, height: size.height)
                    .clipped()
                    .saturation(isGrayscale ? 0 : 1)
                Color.black.opacity(overlayOpacity)
            } else {
                LinearGradient(colors: [activeGradient.bg1, activeGradient.bg2], startPoint: .topLeading, endPoint: .bottomTrailing)
            }

            VStack(alignment: activeHAlignment, spacing: 16) {
                if showBrandWatermark {
                    Text("VERITAS")
                        .font(.system(size: 11, weight: .semibold, design: .serif))
                        .tracking(3.5)
                        .foregroundStyle(accentColor)
                }
                Spacer(minLength: 8)
                Text("“\(verseText)”")
                    .font(baseFont)
                    .lineSpacing(6)
                    .multilineTextAlignment(activeTextAlignment)
                    .foregroundStyle(fgColor)
                    .shadow(color: Color.black.opacity(isPhoto ? 0.55 : 0), radius: 6)

                HStack(spacing: 10) {
                    if textAlignmentMode != "leading" {
                        Rectangle().fill(accentColor.opacity(0.6)).frame(width: 30, height: 1)
                    }
                    Text(verseRef)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accentColor)
                    if textAlignmentMode != "trailing" {
                        Rectangle().fill(accentColor.opacity(0.6)).frame(width: 30, height: 1)
                    }
                }
                Spacer(minLength: 8)
            }
            .frame(maxWidth: .infinity, alignment: activeHAlignment == .leading ? .leading : (activeHAlignment == .trailing ? .trailing : .center))
            .padding(28)
        }
        .frame(width: size.width, height: size.height)
    }

    private func loadRemotePhoto(_ id: String) async {
        guard let urlStr = VeritasPhotoCatalog.urls[id] else { return }
        if let img = await VeritasImageCache.shared.loadImage(from: urlStr) {
            loadedPhotoImage = img
        }
    }

    private func renderAndShare() {
        let size: CGSize
        switch aspectRatioMode {
        case "story": size = CGSize(width: 360, height: 640)
        case "portrait": size = CGSize(width: 360, height: 450)
        default: size = CGSize(width: 360, height: 360)
        }
        let renderer = ImageRenderer(content: exportArtCanvas(size: size))
        renderer.scale = 3.0
        guard let uiImage = renderer.uiImage else { return }
        presentSystemShareSheet(items: [uiImage, "“\(verseText)” — \(verseRef)"])
    }

    private func generateAIArtwork() async {
        guard auth.isAuthenticated else { auth.showAuthSheet = true; return }
        isGeneratingAI = true
        defer { isGeneratingAI = false }
        if let res: GenerateVerseImageResponse = try? await Base44Client.shared.invokeFunction("generateVerseImage", payload: [
            "verse_ref": "\(verseRef): \(verseText)",
            "style_template": "elegant"
        ]), let urlStr = res.image_url, let url = URL(string: urlStr) {
            aiImageURL = url
        }
    }
}
