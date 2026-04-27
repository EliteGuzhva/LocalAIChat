//
//  Palette.swift
//  LocalAIChat
//
//  Studio Mono + Neon — strict monochrome base, single saturated accent (.neon).
//  State colors used sparingly to telegraph success / warning / error.
//

import SwiftUI

extension Color {
    /// Window background.
    static let bg = Color(
        light: Color(white: 0.98),  // #FAFAFA
        dark: Color(white: 0.039)   // #0A0A0A
    )

    /// Card / banner / prompt container fill.
    static let surface = Color(
        light: Color(white: 0.949), // #F2F2F2
        dark: Color(white: 0.078)   // #141414
    )

    /// Hover / selected row, raised plates.
    static let surfaceRaised = Color(
        light: .white,
        dark: Color(white: 0.110)   // #1C1C1C
    )

    /// Primary text.
    static let ink = Color(
        light: Color(white: 0.039),
        dark: Color(white: 0.98)
    )

    /// Secondary text / meta.
    static let inkMuted = Color(
        light: Color(white: 0.42),  // #6B6B6B
        dark: Color(white: 0.612)   // #9C9C9C
    )

    /// Tertiary / dividers.
    static let inkSubtle = Color(
        light: Color(white: 0.639), // #A3A3A3
        dark: Color(white: 0.361)   // #5C5C5C
    )

    /// Hairline strokes — same-mode contrast at 8% opacity.
    static let hairline = Color(
        light: Color(white: 0.0).opacity(0.08),
        dark: Color(white: 1.0).opacity(0.08)
    )

    /// Brand accent. Neon-green phosphor that reads as glow on both modes.
    static let neon = Color(
        light: Color(red: 0.0, green: 0.902, blue: 0.463),    // #00E676
        dark: Color(red: 0.224, green: 1.0, blue: 0.533)      // #39FF88
    )

    /// Success state — the brand color is also success.
    static let stateOK: Color = .neon

    /// Warning amber.
    static let stateWarn: Color = Color(red: 1.0, green: 0.690, blue: 0.125) // #FFB020

    /// Error coral-red.
    static let stateError = Color(
        light: Color(red: 1.0, green: 0.231, blue: 0.361),    // #FF3B5C
        dark: Color(red: 1.0, green: 0.361, blue: 0.478)      // #FF5C7A
    )
}

extension ShapeStyle where Self == Color {
    static var bg: Color { .bg }
    static var surface: Color { .surface }
    static var surfaceRaised: Color { .surfaceRaised }
    static var ink: Color { .ink }
    static var inkMuted: Color { .inkMuted }
    static var inkSubtle: Color { .inkSubtle }
    static var hairline: Color { .hairline }
    static var neon: Color { .neon }
    static var stateOK: Color { .stateOK }
    static var stateWarn: Color { .stateWarn }
    static var stateError: Color { .stateError }
}

private extension Color {
    /// Adaptive Color helper — resolves to `light` or `dark` per appearance.
    init(light: Color, dark: Color) {
        #if canImport(UIKit)
        self = Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
        #elseif canImport(AppKit)
        self = Color(NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return isDark ? NSColor(dark) : NSColor(light)
        })
        #else
        self = light
        #endif
    }
}
