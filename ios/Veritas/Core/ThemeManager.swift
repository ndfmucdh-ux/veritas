import SwiftUI
import UIKit

enum VeritasThemeMode: String, CaseIterable, Identifiable {
    case light = "light"
    case dark = "dark"
    case system = "system"

    var id: String { rawValue }

    @MainActor
    var label: String {
        let isES = LocalizationManager.shared.language == .es
        switch self {
        case .light: return isES ? "Claro" : "Light"
        case .dark: return isES ? "Oscuro" : "Dark"
        case .system: return isES ? "Sistema" : "System"
        }
    }

    var icon: String {
        switch self {
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        case .system: return "circle.lefthalf.filled"
        }
    }
}

@MainActor
final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @Published var mode: VeritasThemeMode {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: "veritas_theme_mode")
            UserProfileSyncManager.shared.persistCurrentState(syncToCloud: true)
        }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: "veritas_theme_mode") ?? "dark"
        self.mode = VeritasThemeMode(rawValue: saved) ?? .dark
    }

    var preferredColorScheme: ColorScheme? {
        switch mode {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
}

/// Exact safe area helpers for edge-to-edge full-screen layouts.
@MainActor
enum VeritasSafeArea {
    static var top: CGFloat {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let keyWindow = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
        return keyWindow?.safeAreaInsets.top ?? 59
    }

    static var bottom: CGFloat {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let keyWindow = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
        return keyWindow?.safeAreaInsets.bottom ?? 34
    }
}

/// Warm, welcoming editorial Veritas palette — automatically adapts between
/// Sunlit Warm Parchment (Light) and Warm Obsidian-Espresso (Dark) at 120fps.
enum VeritasPalette {
    static func adaptive(light: String, dark: String) -> Color {
        Color(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    static let background   = adaptive(light: "#F9F5EE", dark: "#12100E")
    static let card         = adaptive(light: "#FFFEFC", dark: "#1C1916")
    static let surface      = adaptive(light: "#F1EAE0", dark: "#25211D")
    static let surfaceHigh  = adaptive(light: "#E7DFD3", dark: "#312C26")
    static let foreground   = adaptive(light: "#221E1A", dark: "#F5EFE6")
    static let muted        = adaptive(light: "#696056", dark: "#B5AA9B")
    static let hairline     = adaptive(light: "#E0D7C9", dark: "#332E28")

    static let gold         = adaptive(light: "#9A742E", dark: "#E0BD7D")
    static let goldSoft     = adaptive(light: "#B58D43", dark: "#F2D7A1")
    static let ember        = adaptive(light: "#C4503B", dark: "#E06D58")
    static let sage         = adaptive(light: "#4D6B4A", dark: "#A3C29F")
    static let terracotta   = adaptive(light: "#A35539", dark: "#E0A083")
    static let softBlue     = adaptive(light: "#3F6275", dark: "#9DB4C0")
    static let softRed      = adaptive(light: "#A63D2D", dark: "#E0866F")

    /// Crisp high-contrast pill fill (dark ink in light mode, warm cream-white in dark mode) for contemporary filter tabs.
    static let activePillBg = adaptive(light: "#221E1A", dark: "#F5EFE6")
    static let activePillFg = adaptive(light: "#FFFEFC", dark: "#141210")

    static func highlightColor(_ name: String) -> Color {
        switch name.lowercased() {
        case "yellow": return Color(hex: "#D9B77E").opacity(0.28)
        case "cyan":   return Color(hex: "#7FB5A8").opacity(0.26)
        case "purple": return Color(hex: "#B893D6").opacity(0.26)
        case "green":  return Color(hex: "#8BB888").opacity(0.26)
        case "red":    return Color(hex: "#E0866F").opacity(0.26)
        default:       return Color(hex: "#D9B77E").opacity(0.25)
        }
    }

    static func highlightDot(_ name: String) -> Color {
        switch name.lowercased() {
        case "yellow": return Color(hex: "#E5B94E")
        case "cyan":   return Color(hex: "#38B6C8")
        case "purple": return Color(hex: "#A78BFA")
        case "green":  return Color(hex: "#4ADE80")
        case "red":    return Color(hex: "#F87171")
        default:       return Color(hex: "#E5B94E")
        }
    }
}

// MARK: - Unified Golden Pulsing Border & Edge-to-Edge Modifiers

/// Pure-SwiftUI brushed-gold hairline border for dark/light full-bleed buttons and cards.
/// Zero UIViewRepresentable / TimelineView overhead so SwiftUI touch routing and 120fps scrolling stay rock-solid.
struct VeritasGoldPulseOverlay: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var cornerRadius: CGFloat = 14
    var isCapsule: Bool = false
    var intensity: Double = 1.0
    var animated: Bool = false

    @State private var pulse: Bool = false

    var body: some View {
        let isDark = colorScheme == .dark
        let shouldAnimate = animated && isDark && intensity > 0 && !reduceMotion
        let topOpacity = isDark ? (shouldAnimate ? (pulse ? 0.78 : 0.42) : 0.46) * intensity : 0.24 * intensity
        let bottomOpacity = isDark ? (shouldAnimate ? (pulse ? 0.46 : 0.22) : 0.22) * intensity : 0.14 * intensity
        let strokeGrad = LinearGradient(
            colors: [
                Color(hex: isDark ? "#F2D7A1" : "#9A742E").opacity(topOpacity),
                Color(hex: isDark ? "#C9A464" : "#9A742E").opacity(bottomOpacity)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        Group {
            if intensity > 0 {
                if isCapsule {
                    Capsule()
                        .stroke(strokeGrad, lineWidth: isDark ? 1.05 : 1)
                } else {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(strokeGrad, lineWidth: isDark ? 1.05 : 1)
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            guard shouldAnimate else { return }
            withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

extension View {
    /// Pure-SwiftUI iOS 26/27 scroll-edge blur removal so full-bleed headers & bottom glass docks have zero black bars.
    @ViewBuilder
    func veritasHideScrollEdgeEffects() -> some View {
        if #available(iOS 26.0, *) {
            self.scrollEdgeEffectHidden(true, for: .all)
        } else {
            self
        }
    }

    /// Full-bleed dark/light button surface with Veritas's signature warm golden hairline border.
    /// Explicitly strips iOS Accessibility Button Shapes underlines and ensures clean clipping.
    func veritasFullBleedButton(
        cornerRadius: CGFloat = 14,
        isCapsule: Bool = false,
        fill: Color = VeritasPalette.card,
        intensity: Double = 0.85
    ) -> some View {
        self
            .underline(false)
            .background(fill)
            .clipShape(isCapsule ? AnyShape(Capsule()) : AnyShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)))
            .overlay(VeritasGoldPulseOverlay(cornerRadius: cornerRadius, isCapsule: isCapsule, intensity: intensity))
            .contentShape(isCapsule ? AnyShape(Capsule()) : AnyShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)))
    }

    /// World-class pill button label with generous padding, zero underlines, and safe text scaling so words never bleed.
    func veritasCleanPill(
        prominent: Bool = false,
        fill: Color? = nil,
        foreground: Color? = nil,
        horizontalPadding: CGFloat = 16,
        verticalPadding: CGFloat = 10
    ) -> some View {
        self
            .underline(false)
            .lineLimit(1)
            .minimumScaleFactor(0.82)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background(fill ?? (prominent ? VeritasPalette.activePillBg : VeritasPalette.surface))
            .foregroundStyle(foreground ?? (prominent ? VeritasPalette.activePillFg : VeritasPalette.foreground))
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(prominent ? Color.clear : VeritasPalette.hairline, lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .contentShape(Capsule())
    }

    /// Subtle golden hairline border overlay for cards, tiles, and PhotoCards.
    func veritasGoldPulseBorder(cornerRadius: CGFloat = 16, isCapsule: Bool = false, intensity: Double = 0.72) -> some View {
        self.overlay(VeritasGoldPulseOverlay(cornerRadius: cornerRadius, isCapsule: isCapsule, intensity: intensity))
    }
}

/// World-class modal/sheet header bar — replaces raw SwiftUI ToolbarItem text buttons
/// so labels NEVER receive iOS Button Shapes underlines or cramped padding.
struct VeritasSheetHeader: View {
    let title: String
    var leadingTitle: String? = nil
    var onLeading: (() -> Void)? = nil
    var trailingTitle: String? = nil
    var trailingDisabled: Bool = false
    var trailingProminent: Bool = true
    var onTrailing: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            if let leadingTitle, let onLeading {
                Button(action: onLeading) {
                    Text(leadingTitle)
                        .font(.subheadline.weight(.medium))
                        .veritasCleanPill(prominent: false, horizontalPadding: 14, verticalPadding: 8)
                }
                .buttonStyle(.plain)
            } else {
                Spacer().frame(width: 44)
            }

            Spacer(minLength: 4)

            Text(title)
                .font(.system(size: 17, weight: .semibold, design: .serif))
                .foregroundStyle(VeritasPalette.foreground)
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            Spacer(minLength: 4)

            if let trailingTitle, let onTrailing {
                Button(action: onTrailing) {
                    Text(trailingTitle)
                        .font(.subheadline.weight(.semibold))
                        .veritasCleanPill(
                            prominent: trailingProminent && !trailingDisabled,
                            fill: trailingDisabled ? VeritasPalette.surface : nil,
                            foreground: trailingDisabled ? VeritasPalette.muted : nil,
                            horizontalPadding: 16,
                            verticalPadding: 8
                        )
                }
                .buttonStyle(.plain)
                .disabled(trailingDisabled)
            } else {
                Spacer().frame(width: 44)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .background(VeritasPalette.background)
    }
}
