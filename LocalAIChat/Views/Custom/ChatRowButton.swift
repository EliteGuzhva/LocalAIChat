//
//  ChatRowButton.swift
//  LocalAIChat
//
//  Hand-built chat row — leading neon indicator (animated width), avatar with
//  permanent hue glow, title + model meta, hover-revealed rename / delete icons.
//

import SwiftUI

struct ChatRowButton: View {
    let chat: Chat
    let isSelected: Bool
    let onTap: () -> Void
    let onDelete: () -> Void
    let onRename: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 0) {
            Capsule()
                .fill(Color.neon)
                .frame(width: isSelected ? 3 : 0, height: 30)
                .glow(.neon, radius: 6, intensity: isSelected ? 0.7 : 0)
                .padding(.trailing, isSelected ? 6 : 0)
                .animation(.smooth, value: isSelected)

            Button(action: onTap) {
                HStack(spacing: Spacing.sm) {
                    ModelAvatar(name: chat.modelName)
                        .frame(width: 32, height: 32)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(chat.title)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.ink)
                            .lineLimit(1)
                        Text(chat.modelName.uppercased())
                            .font(.monoCaps)
                            .foregroundStyle(.inkMuted)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    if isHovered {
                        HStack(spacing: 4) {
                            IconButton(
                                systemName: "pencil",
                                action: onRename,
                                size: 32,
                                iconSize: 13
                            )
                            IconButton(
                                systemName: "trash",
                                action: onDelete,
                                size: 32,
                                iconSize: 13,
                                glowColor: .stateError
                            )
                        }
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, Spacing.sm)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    isSelected ? Color.neon.opacity(0.10) :
                        (isHovered ? Color.surfaceRaised : Color.clear),
                    in: .rect(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 2)
        #if os(macOS)
        .onHover { isHovered = $0 }
        #endif
        .animation(.snappy, value: isHovered)
    }
}

/// Tinted gradient disc with model initials. Hashed hue + permanent low-intensity glow.
struct ModelAvatar: View {
    let name: String

    var body: some View {
        Circle()
            .fill(
                LinearGradient(
                    colors: [hue.opacity(0.95), hue.opacity(0.65)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing)
            )
            .overlay(
                Text(initials)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
            )
            .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5))
            .softShadow(radius: 4, y: 2, opacity: 0.15)
            .glow(hue, radius: 8, intensity: 0.4)
    }

    private var initials: String {
        let trimmed = name.replacingOccurrences(of: "-", with: " ")
        let parts = trimmed.split(separator: " ", omittingEmptySubsequences: true)
        let first = parts.first.map { String($0.prefix(1)) } ?? "?"
        let second = parts.count > 1 ? String(parts[1].prefix(1)) : String(name.dropFirst().prefix(1))
        return (first + second).uppercased()
    }

    private var hue: Color {
        var hash: UInt64 = 5381
        for byte in name.utf8 { hash = (hash &* 33) &+ UInt64(byte) }
        let h = Double(hash % 360) / 360.0
        return Color(hue: h, saturation: 0.55, brightness: 0.78)
    }
}
