//
//  IconButton.swift
//  LocalAIChat
//
//  Pressable circular icon button. Hover-lifts, glows when active or pulsing.
//  Used everywhere in place of system toolbar buttons.
//

import SwiftUI

struct IconButton: View {
    let systemName: String
    let action: () -> Void

    var size: CGFloat = 38
    var iconSize: CGFloat? = nil
    var iconColor: Color = .ink
    var glowColor: Color = .neon
    var isActive: Bool = false
    var isPulsing: Bool = false
    var symbolEffect: SymbolEffectKind = .none

    enum SymbolEffectKind {
        case none, bounce, wiggle, breathe, variableColor
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize ?? (size * 0.40), weight: .medium))
                .foregroundStyle(isActive ? glowColor : iconColor)
                .modifier(SymbolEffectApplier(kind: symbolEffect, isActive: isActive || isPulsing))
                .frame(width: size, height: size)
                .background {
                    Circle()
                        .fill(isActive ? glowColor.opacity(0.15) : Color.clear)
                }
                .overlay(
                    Circle().strokeBorder(
                        isActive ? glowColor.opacity(0.5) : Color.hairline,
                        lineWidth: 1)
                )
                .contentShape(Rectangle())
                .glow(glowColor, radius: 8, intensity: isActive || isPulsing ? 0.5 : 0, pulses: isPulsing)
                .animation(.snappy, value: isActive)
        }
        .buttonStyle(PressablePlainStyle())
        .hoverLift(scale: 1.08, glowOnHover: true, glowColor: glowColor)
    }
}

private struct SymbolEffectApplier: ViewModifier {
    let kind: IconButton.SymbolEffectKind
    let isActive: Bool

    func body(content: Content) -> some View {
        switch kind {
        case .none:
            content
        case .bounce:
            content.symbolEffect(.bounce, value: isActive)
        case .wiggle:
            content.symbolEffect(.wiggle, value: isActive)
        case .breathe:
            content.symbolEffect(.breathe, options: .repeating, isActive: isActive)
        case .variableColor:
            content.symbolEffect(.variableColor.iterative, options: .repeating, isActive: isActive)
        }
    }
}

#Preview {
    HStack(spacing: 12) {
        IconButton(systemName: "sidebar.left", action: {})
        IconButton(systemName: "sidebar.left", action: {}, isActive: true)
        IconButton(systemName: "exclamationmark.triangle.fill", action: {}, iconColor: .stateError, glowColor: .stateError, isPulsing: true, symbolEffect: .wiggle)
        IconButton(systemName: "square.and.pencil", action: {}, isPulsing: true)
    }
    .padding()
    .background(Color.bg)
}
