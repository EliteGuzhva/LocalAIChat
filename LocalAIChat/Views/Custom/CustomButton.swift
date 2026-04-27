//
//  CustomButton.swift
//  LocalAIChat
//
//  Hand-built button with role-based styling. Used in modals and anywhere
//  a labeled action is needed (replaces system Button labels with chrome).
//

import SwiftUI

struct CustomButton: View {
    enum Role { case primary, secondary, destructive, cancel }

    let title: String
    var role: Role = .secondary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.label)
                .foregroundStyle(foreground)
                .padding(.horizontal, Spacing.md + 2)
                .padding(.vertical, 9)
                .background(background, in: .rect(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(border, lineWidth: 1)
                )
                .glow(glowColor, radius: 10, intensity: glowIntensity)
        }
        .buttonStyle(PressablePlainStyle())
        .keyboardShortcut(role == .primary ? .defaultAction : (role == .cancel ? .cancelAction : nil))
        .hoverLift(scale: 1.03, glowOnHover: role == .primary || role == .destructive, glowColor: glowColor)
    }

    private var foreground: Color {
        switch role {
        case .primary: return .ink
        case .destructive: return .stateError
        case .secondary, .cancel: return .ink
        }
    }

    private var background: Color {
        switch role {
        case .primary: return .neon
        case .destructive: return .stateError.opacity(0.12)
        case .secondary, .cancel: return .surface
        }
    }

    private var border: Color {
        switch role {
        case .primary: return .neon
        case .destructive: return .stateError.opacity(0.55)
        case .secondary, .cancel: return .hairline
        }
    }

    private var glowColor: Color {
        switch role {
        case .destructive: return .stateError
        default: return .neon
        }
    }

    private var glowIntensity: Double {
        role == .primary ? 0.5 : 0
    }
}

#Preview {
    HStack(spacing: 8) {
        CustomButton(title: "Cancel", role: .cancel) {}
        CustomButton(title: "Delete", role: .destructive) {}
        CustomButton(title: "Save", role: .primary) {}
    }
    .padding()
    .background(Color.bg)
}
