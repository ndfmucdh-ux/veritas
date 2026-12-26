import SwiftUI

struct CuratedPhotoItem: Identifiable, Hashable {
    let id: String
    let labelEN: String
    let labelES: String
    let category: String // nature | sky | water | sacred | night | floral
    let url: String

    func label(_ lang: AppLanguage) -> String {
        lang == .es ? labelES : labelEN
    }
}

/// Curated high-resolution Unsplash photography catalog used across Veritas PhotoCards, Plans Hero & Covers, and Verse Art Studio.
enum VeritasPhotoCatalog {
    static let items: [CuratedPhotoItem] = [
        // Nature & Earth
        CuratedPhotoItem(id: "mountains", labelEN: "Mountains", labelES: "Montañas", category: "nature", url: "https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?w=1080&q=80"),
        CuratedPhotoItem(id: "forest", labelEN: "Forest", labelES: "Bosque", category: "nature", url: "https://images.unsplash.com/photo-1448375240586-882707db888b?w=1080&q=80"),
        CuratedPhotoItem(id: "desert", labelEN: "Desert", labelES: "Desierto", category: "nature", url: "https://images.unsplash.com/photo-1509316785289-025f5b846b35?w=1080&q=80"),
        CuratedPhotoItem(id: "wheat", labelEN: "Harvest", labelES: "Cosecha", category: "nature", url: "https://images.unsplash.com/photo-1500382017468-9049fed747ef?w=1080&q=80"),
        CuratedPhotoItem(id: "valley", labelEN: "Green Valley", labelES: "Valle Verde", category: "nature", url: "https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=1080&q=80"),
        CuratedPhotoItem(id: "canyon", labelEN: "Canyon", labelES: "Cañón", category: "nature", url: "https://images.unsplash.com/photo-1474044159687-1ee9f3a51722?w=1080&q=80"),
        CuratedPhotoItem(id: "olive", labelEN: "Pathway", labelES: "Sendero", category: "nature", url: "https://images.unsplash.com/photo-1441974231531-c6227db76b6e?w=1080&q=80"),
        CuratedPhotoItem(id: "alpine", labelEN: "Summit", labelES: "Cumbre", category: "nature", url: "https://images.unsplash.com/photo-1454496522488-7a8e488e8606?w=1080&q=80"),
        CuratedPhotoItem(id: "vineyard", labelEN: "Olive Grove", labelES: "Olivos", category: "nature", url: "https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=1080&q=80"),
        CuratedPhotoItem(id: "fathers_light", labelEN: "Warm Horizon", labelES: "Paternidad", category: "nature", url: "https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=1080&q=80"),

        // Sky & Light
        CuratedPhotoItem(id: "sunrise", labelEN: "Sunrise", labelES: "Amanecer", category: "sky", url: "https://images.unsplash.com/photo-1470252649378-9c29740c9fa8?w=1080&q=80"),
        CuratedPhotoItem(id: "dove", labelEN: "Peaceful Sky", labelES: "Cielo Sereno", category: "sky", url: "https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?w=1080&q=80"),
        CuratedPhotoItem(id: "sunbeams", labelEN: "Sunbeams", labelES: "Rayos de Luz", category: "sky", url: "https://images.unsplash.com/photo-1502082553048-f009c37129b9?w=1080&q=80"),
        CuratedPhotoItem(id: "goldenhour", labelEN: "Golden Hour", labelES: "Atardecer", category: "sky", url: "https://images.unsplash.com/photo-1495616811223-4d98c6e9c869?w=1080&q=80"),
        CuratedPhotoItem(id: "dawn", labelEN: "Morning Mist", labelES: "Niebla Matinal", category: "sky", url: "https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?w=1080&q=80"),
        CuratedPhotoItem(id: "rest_summit", labelEN: "Rest Above", labelES: "Cumbre de Paz", category: "sky", url: "https://images.unsplash.com/photo-1519681393784-d120267933ba?w=1080&q=80"),

        // Water & Sea
        CuratedPhotoItem(id: "ocean", labelEN: "Ocean", labelES: "Océano", category: "water", url: "https://images.unsplash.com/photo-1505118380757-91f5f5632de0?w=1080&q=80"),
        CuratedPhotoItem(id: "sea_boat", labelEN: "Galilee Waters", labelES: "Mar en Calma", category: "water", url: "https://images.unsplash.com/photo-1500375592092-40eb2168fd21?w=1080&q=80"),
        CuratedPhotoItem(id: "waterfall", labelEN: "Waterfall", labelES: "Cascada", category: "water", url: "https://images.unsplash.com/photo-1432405972618-c60b0225b8f9?w=1080&q=80"),
        CuratedPhotoItem(id: "stillwaters", labelEN: "Still Waters", labelES: "Aguas Quietas", category: "water", url: "https://images.unsplash.com/photo-1439066615861-d1af74d74000?w=1080&q=80"),
        CuratedPhotoItem(id: "waves", labelEN: "Calm Sea", labelES: "Orilla Serena", category: "water", url: "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1080&q=80"),
        CuratedPhotoItem(id: "river", labelEN: "Living River", labelES: "Río Vivo", category: "water", url: "https://images.unsplash.com/photo-1432405972618-c60b0225b8f9?w=1080&q=80"),

        // Sacred & Warmth
        CuratedPhotoItem(id: "candle", labelEN: "Candle", labelES: "Vela", category: "sacred", url: "https://images.unsplash.com/photo-1559386484-97dfc0e15539?w=1080&q=80"),
        CuratedPhotoItem(id: "chapel", labelEN: "Chapel", labelES: "Capilla", category: "sacred", url: "https://images.unsplash.com/photo-1519750157634-b6d493a0f77c?w=1080&q=80"),
        CuratedPhotoItem(id: "scripture", labelEN: "Open Bible", labelES: "Biblia Abierta", category: "sacred", url: "https://images.unsplash.com/photo-1504052434569-70ad5836ab65?w=1080&q=80"),
        CuratedPhotoItem(id: "cathedral", labelEN: "Sanctuary", labelES: "Santuario", category: "sacred", url: "https://images.unsplash.com/photo-1548625149-fc4a29cf7092?w=1080&q=80"),
        CuratedPhotoItem(id: "crosslight", labelEN: "Grace Light", labelES: "Luz de Gracia", category: "sacred", url: "https://images.unsplash.com/photo-1499209974431-9dddcece7f88?w=1080&q=80"),
        CuratedPhotoItem(id: "olive_gold", labelEN: "Holy Week", labelES: "Semana Santa", category: "sacred", url: "https://images.unsplash.com/photo-1548625149-fc4a29cf7092?w=1080&q=80"),
        CuratedPhotoItem(id: "pray_chapel", labelEN: "House of Prayer", labelES: "Casa de Oración", category: "sacred", url: "https://images.unsplash.com/photo-1438232992991-995b7058bbb3?w=1080&q=80"),

        // Night & Stars
        CuratedPhotoItem(id: "starfield", labelEN: "Starfield", labelES: "Estrellas", category: "night", url: "https://images.unsplash.com/photo-1419242902214-272b3f66ee7a?w=1080&q=80"),
        CuratedPhotoItem(id: "milkyway", labelEN: "Heavens", labelES: "Firmamento", category: "night", url: "https://images.unsplash.com/photo-1462331940025-496dfbfc7564?w=1080&q=80"),
        CuratedPhotoItem(id: "aurora", labelEN: "Northern Light", labelES: "Aurora", category: "night", url: "https://images.unsplash.com/photo-1531366936337-7c912a4589a7?w=1080&q=80"),

        // Floral & Botanical
        CuratedPhotoItem(id: "lily", labelEN: "Lilies", labelES: "Lirios", category: "floral", url: "https://images.unsplash.com/photo-1490750967868-88aa4486c946?w=1080&q=80"),
        CuratedPhotoItem(id: "wildflower", labelEN: "Meadow", labelES: "Pradera", category: "floral", url: "https://images.unsplash.com/photo-1465146344425-f00d5f5c8f07?w=1080&q=80"),
        CuratedPhotoItem(id: "marriage_warm", labelEN: "Covenant", labelES: "Pacto", category: "floral", url: "https://images.unsplash.com/photo-1518199266791-5375a83190b7?w=1080&q=80")
    ]

    static let urls: [String: String] = Dictionary(items.map { ($0.id, $0.url) }, uniquingKeysWith: { first, _ in first })

    static func photoId(for text: String) -> String {
        let lower = text.lowercased()
        let rules: [(String, [String])] = [
            ("waterfall", ["river", "stream", "fountain", "living water", "río", "rio"]),
            ("ocean", ["sea", "water", "wave", "storm", "deep", "mar", "agua"]),
            ("mountains", ["mountain", "hill", "rock", "strength", "monte", "montaña"]),
            ("sunrise", ["light", "dawn", "morning", "sun", "luz", "mañana"]),
            ("starfield", ["star", "heaven", "sky", "glory", "cielo", "estrella"]),
            ("forest", ["tree", "forest", "branch", "vine", "root", "árbol"]),
            ("desert", ["desert", "wilderness", "thirst", "path", "road", "way", "camino"]),
            ("wheat", ["bread", "harvest", "shepherd", "sheep", "pastor", "pan"]),
            ("dove", ["peace", "spirit", "dove", "paz", "espíritu"]),
            ("candle", ["lamp", "candle", "darkness", "word", "palabra"]),
            ("lily", ["lily", "flower", "garden", "anxious", "worry", "flor"]),
            ("chapel", ["pray", "house", "temple", "church", "worship", "oración"])
        ]
        for (id, keywords) in rules {
            if keywords.contains(where: { lower.contains($0) }) { return id }
        }
        return "goldenhour"
    }
}

/// Editorial Veritas PhotoCard — supports warm natural color atmospheric photography (`warmColor: true`)
/// as well as subtle tinted dark cards, with strict hit-testing containment.
struct VeritasPhotoCard<Content: View>: View {
    let photo: String
    let watermarkIcon: String?
    var watermarkSize: CGFloat = 76
    var cornerRadius: CGFloat = 20
    var warmColor: Bool = true
    var veilTopOpacity: Double = 0.34
    var veilBottomOpacity: Double = 0.78
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(hex: "#191613")
                .allowsHitTesting(false)

            if let urlStr = VeritasPhotoCatalog.urls[photo] {
                CachedPhotoBackground(urlString: urlStr, grayscale: !warmColor, contrast: warmColor ? 1.04 : 1.06)
                    .allowsHitTesting(false)
            }

            LinearGradient(
                colors: [
                    Color(hex: "#14100C").opacity(warmColor ? veilTopOpacity : 0.62),
                    Color(hex: "#14100C").opacity(warmColor ? veilBottomOpacity : 0.84)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            if let watermarkIcon {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Image(systemName: watermarkIcon)
                            .font(.system(size: watermarkSize, weight: .ultraLight))
                            .foregroundStyle(Color(hex: "#E0BD7D").opacity(0.22))
                            .offset(x: 8, y: 8)
                    }
                }
                .allowsHitTesting(false)
            }

            content()
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(VeritasGoldPulseOverlay(cornerRadius: cornerRadius, intensity: 0.65))
    }
}

/// Vibrant 1:1 Editorial Plan Cover Artwork (matching contemporary Bible Plan tiles):
/// subject-matched warm color photography + tasteful editorial gradient scrim + crisp cover title badge.
struct PlanCoverArtwork: View {
    let plan: PresetPlan
    var size: CGFloat = 76
    var cornerRadius: CGFloat = 14
    var showTitleOverlay: Bool = true

    var body: some View {
        let accent = Color(hex: plan.accentHex)
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [accent.opacity(0.85), Color(hex: "#161310")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if let urlStr = VeritasPhotoCatalog.urls[plan.photo] {
                CachedPhotoBackground(urlString: urlStr, grayscale: false, contrast: 1.06)
            }

            // Warm subject-matched atmospheric glaze so cover text is always crisp & luminous
            LinearGradient(
                colors: [
                    accent.opacity(0.16),
                    Color.black.opacity(0.18),
                    Color.black.opacity(0.76)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            if showTitleOverlay {
                VStack(alignment: .leading, spacing: 2) {
                    Spacer()
                    Text(plan.shortCoverTitle)
                        .font(.system(size: size >= 110 ? 15 : 10, weight: .bold, design: .serif))
                        .foregroundStyle(Color.white)
                        .lineLimit(2)
                        .minimumScaleFactor(0.72)
                        .multilineTextAlignment(.leading)
                        .shadow(color: Color.black.opacity(0.65), radius: 3, y: 1)
                }
                .padding(size >= 110 ? 11 : 6)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 0.8)
        )
        .allowsHitTesting(false)
    }
}
