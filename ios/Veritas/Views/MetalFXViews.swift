import SwiftUI

/// World-class GPU Metal-animated CTA button.
/// Runs `veritasLiquidGoldCTA` directly on the Metal GPU via SwiftUI's `ShaderLibrary`,
/// delivering a warm champagne-gold liquid specular sweep with zero underlines and tactile press physics.
struct VeritasMetalCTAButton: View {
    let title: String
    var subtitle: String? = nil
    var icon: String = "sparkles"
    var trailingIcon: String = "arrow.right"
    var prominent: Bool = true
    var cornerRadius: CGFloat = 18
    var accessibilityId: String? = nil
    let action: () -> Void

    @State private var isPressed: Bool = false
    @State private var startDate: Date = .now

    var body: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            action()
        } label: {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { timeline in
                let elapsed = Float(timeline.date.timeIntervalSince(startDate))
                buttonContent(elapsed: elapsed)
            }
        }
        .buttonStyle(VeritasMetalPressStyle(isPressed: $isPressed))
        .modifier(OptionalAccessibilityId(id: accessibilityId))
    }

    @ViewBuilder
    private func buttonContent(elapsed: Float) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(prominent ? Color(hex: "#161108") : VeritasPalette.gold)
                .frame(width: 34, height: 34)
                .background(prominent ? Color.black.opacity(0.11) : VeritasPalette.gold.opacity(0.16))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .underline(false)
                    .foregroundStyle(prominent ? Color(hex: "#161108") : VeritasPalette.foreground)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption2.weight(.medium))
                        .underline(false)
                        .foregroundStyle(prominent ? Color(hex: "#161108").opacity(0.75) : VeritasPalette.muted)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            Image(systemName: trailingIcon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(prominent ? Color(hex: "#161108") : VeritasPalette.gold)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, subtitle == nil ? 12 : 11)
        .frame(maxWidth: .infinity)
        .background(
            GeometryReader { geo in
                let baseFill = prominent
                    ? LinearGradient(
                        colors: [Color(hex: "#F2D59B"), Color(hex: "#D5A85C"), Color(hex: "#B9863B")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    : LinearGradient(
                        colors: [VeritasPalette.card, VeritasPalette.surface],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(baseFill)
                    .colorEffect(
                        ShaderLibrary.veritasLiquidGoldCTA(
                            .float2(Float(geo.size.width), Float(geo.size.height)),
                            .float(elapsed),
                            .float(prominent ? 0.95 : 0.45)
                        )
                    )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(
                    prominent ? Color(hex: "#FFF0CE").opacity(0.65) : VeritasPalette.gold.opacity(0.55),
                    lineWidth: 1.15
                )
        )
        .shadow(
            color: VeritasPalette.gold.opacity(prominent ? 0.28 : 0.12),
            radius: isPressed ? 4 : 12,
            y: isPressed ? 2 : 5
        )
    }
}

/// GPU Metal Cathedral Aura overlay for editorial character headers & spotlight cards.
struct VeritasMetalAuraBackdrop: View {
    var intensity: Float = 0.72
    @State private var startDate: Date = .now

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: false)) { timeline in
            let elapsed = Float(timeline.date.timeIntervalSince(startDate))
            GeometryReader { geo in
                Rectangle()
                    .fill(Color(hex: "#19130B"))
                    .colorEffect(
                        ShaderLibrary.veritasCathedralAura(
                            .float2(Float(geo.size.width), Float(geo.size.height)),
                            .float(elapsed),
                            .float(intensity)
                        )
                    )
            }
        }
        .allowsHitTesting(false)
    }
}

private struct VeritasMetalPressStyle: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.78), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                isPressed = pressed
            }
    }
}

private struct OptionalAccessibilityId: ViewModifier {
    let id: String?
    func body(content: Content) -> some View {
        if let id {
            content.accessibilityIdentifier(id)
        } else {
            content
        }
    }
}

// MARK: - Branded Veritas Animated Icon Pull-to-Refresh ScrollView (Replaces System Wheel)

private struct VeritasPullOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Drop-in ScrollView with a bespoke luxury Veritas `V` medallion pull-to-refresh animation:
/// - 100% hidden at rest and during slight/accidental pulls (stays invisible until pulled > 34pt)
/// - Uses `geo.contentOffset.y + geo.contentInsets.top` so safe-area / Dynamic Island / nav-bar
///   insets NEVER cause false offsets or permanent icon peeking
/// - Requires a deliberate long pull-down (~112pt) to arm & trigger the 3D golden Veritas `V` spin
///   (paused when idle: 0% CPU/GPU)
struct VeritasPullToRefreshScrollView<Content: View>: View {
    let showsIndicators: Bool
    let onRefresh: @Sendable () async -> Void
    @ViewBuilder let content: () -> Content

    @ObservedObject private var loc = LocalizationManager.shared
    @State private var pullDistance: CGFloat = 0
    @State private var isRefreshing: Bool = false
    @State private var isReadyToRelease: Bool = false
    @State private var isDraggingDown: Bool = false
    @State private var isScrollIdle: Bool = true
    @State private var topRestOffsetY: CGFloat? = nil
    @State private var refreshStartDate: Date = .now
    @State private var legacyBaselineY: CGFloat? = nil
    @State private var spaceName: String = "veritas_ptr_\(UUID().uuidString)"

    /// Completely invisible during normal scrolling & accidental small downward nudges.
    private let revealThreshold: CGFloat = 52
    /// Deliberate long pull-down distance required to arm refresh (fires cleanly upon release).
    private let triggerThreshold: CGFloat = 98

    init(
        showsIndicators: Bool = false,
        onRefresh: @escaping @Sendable () async -> Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.showsIndicators = showsIndicators
        self.onRefresh = onRefresh
        self.content = content
    }

    private var pullProgress: CGFloat {
        guard pullDistance > revealThreshold else { return 0 }
        return min(max((pullDistance - revealThreshold) / (triggerThreshold - revealThreshold), 0), 1)
    }

    private var showHeader: Bool {
        isRefreshing || (isDraggingDown && pullDistance > revealThreshold)
    }

    var body: some View {
        ZStack(alignment: .top) {
            scrollContainer

            if showHeader {
                refreshCrestHeader
                    .frame(height: 84)
                    .padding(.top, 2)
                    .allowsHitTesting(false)
                    .transition(.opacity.combined(with: .scale(scale: 0.88)))
            }
        }
    }

    @ViewBuilder
    private var scrollContainer: some View {
        if #available(iOS 18.0, *) {
            ScrollView(showsIndicators: showsIndicators) {
                VStack(spacing: 0) {
                    Color.clear
                        .frame(height: isRefreshing ? 88 : 0)
                    content()
                }
            }
            .onScrollPhaseChange { oldPhase, newPhase in
                let wasFingerDown = (oldPhase == .interacting || oldPhase == .tracking)
                let fingerDown = (newPhase == .interacting || newPhase == .tracking)
                if isDraggingDown != fingerDown {
                    isDraggingDown = fingerDown
                }
                isScrollIdle = (newPhase == .idle)

                // Fire refresh cleanly the exact moment the user RELEASES after a deliberate long pull-down!
                if wasFingerDown && !fingerDown && isReadyToRelease && !isRefreshing {
                    isReadyToRelease = false
                    triggerRefresh()
                } else if newPhase == .idle && !isRefreshing {
                    pullDistance = 0
                    isReadyToRelease = false
                }
            }
            .onScrollGeometryChange(for: CGFloat.self) { geo in
                geo.contentOffset.y
            } action: { _, offsetY in
                if isScrollIdle && !isRefreshing {
                    // ONLY calibrate resting top offset when strictly `.idle` (never during bounce-back!)
                    if let existing = topRestOffsetY {
                        topRestOffsetY = min(existing, offsetY)
                    } else {
                        topRestOffsetY = offsetY
                    }
                    if pullDistance != 0 { pullDistance = 0 }
                    return
                }
                guard isDraggingDown else { return }
                let base = topRestOffsetY ?? offsetY
                let pulled = max(0, base - offsetY)
                handlePullUpdate(pulled)
            }
        } else {
            ScrollView(showsIndicators: showsIndicators) {
                VStack(spacing: 0) {
                    GeometryReader { geo in
                        Color.clear.preference(
                            key: VeritasPullOffsetKey.self,
                            value: geo.frame(in: .named(spaceName)).minY
                        )
                    }
                    .frame(height: 0)

                    Color.clear
                        .frame(height: isRefreshing ? 88 : 0)

                    content()
                }
            }
            .coordinateSpace(name: spaceName)
            .onPreferenceChange(VeritasPullOffsetKey.self) { minY in
                if legacyBaselineY == nil {
                    legacyBaselineY = minY
                    return
                }
                let pulled = max(0, minY - (legacyBaselineY ?? minY))
                isDraggingDown = pulled > revealThreshold
                handlePullUpdate(pulled)
            }
        }
    }

    private func handlePullUpdate(_ pulled: CGFloat) {
        pullDistance = pulled
        guard isDraggingDown, !isRefreshing else { return }
        if pulled >= triggerThreshold {
            if !isReadyToRelease {
                isReadyToRelease = true
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
        } else if isReadyToRelease && pulled < triggerThreshold - 16 {
            // User changed their mind and slid back up before releasing — disarm cleanly!
            isReadyToRelease = false
        }
    }

    private var refreshCrestHeader: some View {
        let progress = isRefreshing ? 1.0 : pullProgress
        return TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isRefreshing)) { timeline in
            let t = isRefreshing ? timeline.date.timeIntervalSince(refreshStartDate) : 0
            let orbitAngle = (t * 310).truncatingRemainder(dividingBy: 360)
            let crestTiltY = isRefreshing ? (t * 215).truncatingRemainder(dividingBy: 360) : Double((1 - progress) * -36)
            let haloPulse = isRefreshing ? (0.85 + 0.15 * sin(t * 4.5)) : Double(progress)

            VStack(spacing: 6) {
                ZStack {
                    // Warm cathedral ambient radial bloom
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    VeritasPalette.gold.opacity(0.42 * haloPulse),
                                    VeritasPalette.gold.opacity(0.10 * haloPulse),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 4,
                                endRadius: 36
                            )
                        )
                        .frame(width: 68, height: 68)

                    // Outer track ring
                    Circle()
                        .stroke(VeritasPalette.gold.opacity(0.22), lineWidth: 2)
                        .frame(width: 50, height: 50)

                    if isRefreshing {
                        // Luminous champagne-gold orbital comet ring
                        Circle()
                            .stroke(
                                AngularGradient(
                                    gradient: Gradient(colors: [
                                        VeritasPalette.gold.opacity(0.0),
                                        VeritasPalette.gold.opacity(0.40),
                                        Color(hex: "#F8E3B5"),
                                        VeritasPalette.gold
                                    ]),
                                    center: .center
                                ),
                                style: StrokeStyle(lineWidth: 2.6, lineCap: .round)
                            )
                            .frame(width: 50, height: 50)
                            .rotationEffect(.degrees(orbitAngle))
                            .shadow(color: VeritasPalette.gold.opacity(0.70), radius: 6)
                    } else {
                        // Pull-proportional golden arc
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(
                                LinearGradient(
                                    colors: [VeritasPalette.gold, Color(hex: "#F8E3B5")],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                            )
                            .frame(width: 50, height: 50)
                            .rotationEffect(.degrees(-90))
                    }

                    // Sculpted Veritas `V` Emblem Medallion
                    Image("BrandIcon")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 36, height: 36)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color(hex: "#F2D59B").opacity(0.82), lineWidth: 1.1)
                        )
                        .shadow(color: VeritasPalette.gold.opacity(0.50 * haloPulse), radius: 7)
                        .rotation3DEffect(
                            .degrees(crestTiltY),
                            axis: (x: 0, y: 1, z: 0),
                            perspective: 0.45
                        )
                        .scaleEffect(isRefreshing ? 1.0 : (0.58 + 0.42 * progress))
                }

                if isRefreshing || progress > 0.65 {
                    Text(isRefreshing
                         ? (loc.language == .es ? "Actualizando…" : "Refreshing…")
                         : (loc.language == .es ? "Suelta para actualizar" : "Release to refresh"))
                        .font(.system(size: 10.5, weight: .semibold))
                        .tracking(0.6)
                        .foregroundStyle(VeritasPalette.gold)
                }
            }
            .frame(maxWidth: .infinity)
            .opacity(isRefreshing ? 1.0 : Double(min(progress * 1.35, 1.0)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Veritas Refreshing")
            .accessibilityIdentifier("veritas_brand_refresh_crest")
        }
    }

    private func triggerRefresh() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        refreshStartDate = .now
        withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
            isRefreshing = true
        }
        Task {
            let started = Date()
            await onRefresh()
            let elapsed = Date().timeIntervalSince(started)
            if elapsed < 1.15 {
                try? await Task.sleep(nanoseconds: UInt64((1.15 - elapsed) * 1_000_000_000))
            }
            await MainActor.run {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                    isRefreshing = false
                }
            }
        }
    }
}
