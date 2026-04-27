//
//  ViewModifiers.swift
//  LocalAIChat
//
//  The "feel" layer of Studio Mono + Neon — glow, focus rings, hover lift,
//  selection morph, celebration blooms, streaming pulse, haptics, and SF Symbols
//  6 conveniences. Tokens live in DesignSystem.swift / Palette.swift.
//

import SwiftUI

// MARK: - Glow

/// Stacked-shadow halo. `pulses` drives intensity via `TimelineView` so the host
/// view is not re-rendered (the modifier owns its own ticker).
struct Glow: ViewModifier {
    var color: Color
    var radius: CGFloat
    var intensity: Double
    var pulses: Bool

    func body(content: Content) -> some View {
        if pulses && intensity > 0 {
            TimelineView(.animation) { ctx in
                let t = ctx.date.timeIntervalSinceReferenceDate
                let phase = sin(t * 1.6) * 0.5 + 0.5  // 0..1, ~3.9s period
                let i = intensity * (0.45 + 0.55 * phase)
                applied(content, i: i)
            }
        } else {
            applied(content, i: intensity)
        }
    }

    @ViewBuilder
    private func applied(_ content: Content, i: Double) -> some View {
        content
            .shadow(color: color.opacity(0.55 * i), radius: radius * 0.4)
            .shadow(color: color.opacity(0.30 * i), radius: radius)
    }
}

extension View {
    func glow(_ color: Color = .neon, radius: CGFloat = 14, intensity: Double = 0.55, pulses: Bool = false) -> some View {
        modifier(Glow(color: color, radius: radius, intensity: intensity, pulses: pulses))
    }
}

// MARK: - Focus ring

struct FocusRing: ViewModifier {
    var isFocused: Bool
    var color: Color
    var radius: CGFloat

    func body(content: Content) -> some View {
        content
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        isFocused ? color.opacity(0.85) : Color.hairline,
                        lineWidth: isFocused ? 1.5 : 1)
                    .animation(.snappy, value: isFocused)
            )
            .modifier(Glow(color: color, radius: 12, intensity: isFocused ? 0.55 : 0, pulses: false))
            .animation(.snappy, value: isFocused)
    }
}

extension View {
    func focusRing(isFocused: Bool, color: Color = .neon, radius: CGFloat = Radius.capsule) -> some View {
        modifier(FocusRing(isFocused: isFocused, color: color, radius: radius))
    }
}

// MARK: - Hover lift (macOS-only behavior; iOS no-op)

struct HoverLift: ViewModifier {
    var liftY: CGFloat
    var scale: CGFloat
    var glowOnHover: Bool
    var glowColor: Color

    @State private var isHovered = false

    func body(content: Content) -> some View {
        #if os(macOS)
        content
            .scaleEffect(isHovered ? scale : 1.0)
            .offset(y: isHovered ? liftY : 0)
            .modifier(Glow(
                color: glowColor,
                radius: 10,
                intensity: (glowOnHover && isHovered) ? 0.5 : 0,
                pulses: false))
            .animation(.snappy, value: isHovered)
            .onHover { isHovered = $0 }
        #else
        content
        #endif
    }
}

extension View {
    func hoverLift(
        liftY: CGFloat = -1.5,
        scale: CGFloat = 1.015,
        glowOnHover: Bool = false,
        glowColor: Color = .neon
    ) -> some View {
        modifier(HoverLift(liftY: liftY, scale: scale, glowOnHover: glowOnHover, glowColor: glowColor))
    }
}

// MARK: - Selection morph (matchedGeometryEffect-backed sliding capsule)

struct SelectionMorph: ViewModifier {
    var isSelected: Bool
    var namespace: Namespace.ID

    func body(content: Content) -> some View {
        content.background {
            if isSelected {
                Capsule(style: .continuous)
                    .fill(Color.neon.opacity(0.18))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(Color.neon.opacity(0.55), lineWidth: 1)
                    )
                    .matchedGeometryEffect(id: "selectionPill", in: namespace)
            }
        }
    }
}

extension View {
    func selectionMorph(isSelected: Bool, in namespace: Namespace.ID) -> some View {
        modifier(SelectionMorph(isSelected: isSelected, namespace: namespace))
    }
}

// MARK: - Celebrate (one-shot bloom on trigger change)

/// Fires a brief bloom (scale + brightness + neon glow) on every trigger change,
/// then settles back to identity. Used for "answer landed", "model loaded",
/// "chat created", etc.
struct Celebrate<Trigger: Equatable>: ViewModifier {
    var trigger: Trigger
    var color: Color

    @State private var bloomed = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(bloomed ? 1.06 : 1.0)
            .brightness(bloomed ? 0.04 : 0)
            .modifier(Glow(color: color, radius: 16, intensity: bloomed ? 0.7 : 0, pulses: false))
            .animation(.pop, value: bloomed)
            .onChange(of: trigger) { _, _ in
                bloomed = true
                Task {
                    try? await Task.sleep(for: .milliseconds(220))
                    bloomed = false
                }
            }
    }
}

extension View {
    func celebrate(on trigger: some Equatable, color: Color = .neon) -> some View {
        modifier(Celebrate(trigger: trigger, color: color))
    }
}

/// One-shot bloom on first appear. `Celebrate`'s `.onChange` doesn't fire when a
/// view is freshly created, so use this for "this just landed" moments
/// (user message arriving, system entry).
struct AppearBloom: ViewModifier {
    var color: Color
    var enabled: Bool

    @State private var bloomed = false
    @State private var triggered = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(bloomed ? 1.06 : 1.0)
            .modifier(Glow(color: color, radius: 16, intensity: bloomed ? 0.7 : 0, pulses: false))
            .animation(.pop, value: bloomed)
            .onAppear {
                guard enabled, !triggered else { return }
                triggered = true
                bloomed = true
                Task {
                    try? await Task.sleep(for: .milliseconds(220))
                    bloomed = false
                }
            }
    }
}

extension View {
    func appearBloom(color: Color = .neon, enabled: Bool = true) -> some View {
        modifier(AppearBloom(color: color, enabled: enabled))
    }
}

// MARK: - Streaming pulse (token-rate driven border glow)

/// Drives a neon glow whose oscillation frequency is `clamp(tps/30, 0.4, 2.0)` Hz.
/// MUST be applied to a background container, never to the text view itself —
/// shadow re-renders are cheap, but text re-layout during streaming is not.
struct StreamingPulse: ViewModifier {
    var isStreaming: Bool
    var tokensPerSecond: Double

    func body(content: Content) -> some View {
        if isStreaming {
            TimelineView(.periodic(from: .now, by: 1.0/30.0)) { ctx in
                let hz = max(0.4, min(2.0, tokensPerSecond / 30.0))
                let t = ctx.date.timeIntervalSinceReferenceDate
                let phase = sin(t * hz * 2 * .pi) * 0.5 + 0.5
                let intensity = 0.30 + 0.45 * phase
                content
                    .shadow(color: Color.neon.opacity(0.30 * intensity), radius: 10)
                    .shadow(color: Color.neon.opacity(0.15 * intensity), radius: 22)
            }
        } else {
            content
        }
    }
}

extension View {
    func streamingPulse(isStreaming: Bool, tokensPerSecond: Double) -> some View {
        modifier(StreamingPulse(isStreaming: isStreaming, tokensPerSecond: tokensPerSecond))
    }
}

// MARK: - Pressable button style

struct PressablePlainStyle: ButtonStyle {
    var scale: CGFloat = 0.92

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .animation(.morph, value: configuration.isPressed)
    }
}

// MARK: - Haptics (cross-platform; no-op on macOS without haptic hardware)

extension View {
    /// Light alignment tick (e.g. message arrived).
    func hapticTap(trigger: some Equatable) -> some View {
        sensoryFeedback(.alignment, trigger: trigger)
    }

    /// Medium impact (send, stop, delete).
    func hapticImpact(trigger: some Equatable) -> some View {
        sensoryFeedback(.impact(weight: .medium), trigger: trigger)
    }

    /// Success (download complete, model loaded).
    func hapticSuccess(trigger: some Equatable) -> some View {
        sensoryFeedback(.success, trigger: trigger)
    }

    /// Selection (focus moved, model picked, toggle flipped).
    func hapticSelection(trigger: some Equatable) -> some View {
        sensoryFeedback(.selection, trigger: trigger)
    }
}

// MARK: - SF Symbol effect convenience

extension View {
    func bouncy(on trigger: some Equatable) -> some View {
        symbolEffect(.bounce, value: trigger)
    }

    func wiggle(on trigger: some Equatable) -> some View {
        symbolEffect(.wiggle, value: trigger)
    }

    func breathe(active: Bool) -> some View {
        symbolEffect(.breathe, options: .repeating, isActive: active)
    }

    func variableColorActive(_ active: Bool) -> some View {
        symbolEffect(.variableColor.iterative, options: .repeating, isActive: active)
    }
}
