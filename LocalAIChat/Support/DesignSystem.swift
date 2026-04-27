//
//  DesignSystem.swift
//  LocalAIChat
//
//  Studio Mono + Neon — monochrome base, single neon accent, HUD-style typography.
//  Colors live in Palette.swift. Modifiers (Glow, FocusRing, etc.) live in ViewModifiers.swift.
//

import SwiftUI

// MARK: - Spacing

enum Spacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 20
    static let xl: CGFloat = 32
}

// MARK: - Corner radii

enum Radius {
    static let sm: CGFloat = 8
    static let md: CGFloat = 14
    static let lg: CGFloat = 20
    static let bubble: CGFloat = 18
    static let capsule: CGFloat = 22
}

// MARK: - Fonts

extension Font {
    /// SF Pro Display semibold — empty states, chat titles, large emphasis.
    static let display: Font = .system(.title2, design: .default).weight(.semibold)

    /// SF Pro Text medium — inline labels (footnote sized).
    static let label: Font = .system(.footnote, design: .default).weight(.medium)

    /// SF Mono — tok/s, percentages, raw numerics, timestamps.
    static let mono: Font = .system(.footnote, design: .monospaced).weight(.regular)

    /// SF Mono caps — HUD chips ("MODEL", "TOK/S", "THINKING").
    static let monoCaps: Font = .system(.caption2, design: .monospaced).weight(.medium)
}

// MARK: - Animations

extension Animation {
    /// Spring used for new-message arrival.
    static let springEntrance: Animation = .spring(response: 0.42, dampingFraction: 0.78)

    /// Snappier spring for state morphs — send↔stop, hover, toggle flips.
    static let morph: Animation = .spring(response: 0.30, dampingFraction: 0.85)

    /// Bouncier for hero moments — typing dots, list-row press.
    static let bouncy: Animation = .spring(response: 0.5, dampingFraction: 0.62)

    /// Tight snappy curve — focus, hover, micro-toggles.
    static let snappy: Animation = .snappy(duration: 0.28, extraBounce: 0.12)

    /// Smooth large transition — sidebar selection, panel swap.
    static let smooth: Animation = .smooth(duration: 0.45)

    /// Satisfying overshoot — celebration moments.
    static let pop: Animation = .spring(response: 0.22, dampingFraction: 0.55)
}

// MARK: - Glass building blocks

/// Top-edge hairline highlight that gives a glass material its lift. Uses white
/// (the conceptual color of a reflection) so it reads on both light and dark.
struct GlassStroke: ViewModifier {
    var radius: CGFloat
    func body(content: Content) -> some View {
        content.overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.18),
                            Color.white.opacity(0.03),
                        ],
                        startPoint: .top,
                        endPoint: .bottom),
                    lineWidth: 1
                )
        )
    }
}

extension View {
    func glassStroke(radius: CGFloat = Radius.md) -> some View {
        modifier(GlassStroke(radius: radius))
    }

    /// Soft drop shadow used under floating glass surfaces.
    func softShadow(radius: CGFloat = 14, y: CGFloat = 6, opacity: Double = 0.18) -> some View {
        shadow(color: Color.black.opacity(opacity), radius: radius, x: 0, y: y)
    }
}

/// Three-dot bouncing typing indicator. `TimelineView(.animation)` ticks it without
/// re-rendering the host. Defaults to `.neon`.
struct TypingDots: View {
    var color: Color = .neon

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { i in
                    let phase = (t * 1.6 + Double(i) * 0.18)
                        .truncatingRemainder(dividingBy: 1.0)
                    let bump = max(0, sin(phase * .pi))
                    Circle()
                        .fill(color)
                        .frame(width: 6, height: 6)
                        .scaleEffect(0.8 + 0.5 * bump)
                        .opacity(0.45 + 0.55 * bump)
                }
            }
        }
        .frame(width: 32, height: 10)
    }
}

#Preview("Tokens") {
    VStack(alignment: .leading, spacing: Spacing.md) {
        Text("Display").font(.display)
        Text("Body — readable in SF Pro.").font(.body)
        Text("body emphasis").font(.body.weight(.medium))
        Text("label").font(.label).foregroundStyle(.inkMuted)
        Text("12.34").font(.mono).foregroundStyle(.inkMuted)
        Text("TOK/S").font(.monoCaps).foregroundStyle(.inkMuted)
        TypingDots()
        VStack {
            Text("Surface").font(.body).padding(Spacing.md)
        }
        .background(.surface, in: .rect(cornerRadius: Radius.md))
        .glassStroke(radius: Radius.md)
        .softShadow()
    }
    .padding(Spacing.xl)
    .frame(width: 420)
    .background(Color.bg)
}
