//
//  ChatListContent.swift
//  LocalAIChat
//
//  Custom chat list — header with monoCaps "CHATS" label + new-chat icon button,
//  hairline divider, ScrollView of ChatRowButtons, custom empty state.
//

import SwiftData
import SwiftUI

struct ChatListContent: View {
    @Query(sort: \Chat.updatedAt, order: .reverse) private var chats: [Chat]
    @Binding var selection: Chat?
    let onNewChat: () -> Void
    let onDelete: (Chat) -> Void
    let onRename: (Chat) -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Color.hairline).frame(height: 1)
            scroll
        }
        .hapticImpact(trigger: chats.count)
    }

    private var header: some View {
        HStack(spacing: Spacing.sm) {
            Text("CHATS")
                .font(.monoCaps)
                .foregroundStyle(.inkSubtle)
                .padding(.leading, Spacing.sm)
            Spacer()
            IconButton(
                systemName: "square.and.pencil",
                action: onNewChat,
                size: 34,
                isPulsing: chats.isEmpty
            )
            .help("New Chat (\u{2318}N)")
            .keyboardShortcut("n", modifiers: [.command])
            IconButton(
                systemName: "xmark",
                action: onClose,
                size: 34,
                iconSize: 13
            )
            .help("Close (Esc)")
        }
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.sm)
    }

    @ViewBuilder
    private var scroll: some View {
        if chats.isEmpty {
            EmptyChatList()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(chats) { chat in
                        ChatRowButton(
                            chat: chat,
                            isSelected: chat == selection,
                            onTap: { selection = chat },
                            onDelete: { onDelete(chat) },
                            onRename: { onRename(chat) }
                        )
                        .transition(.opacity.combined(with: .move(edge: .leading)))
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, Spacing.sm)
            }
        }
    }
}

/// Game-y empty state — slow lazy bouncing glyph + display title + italic hint.
struct EmptyChatList: View {
    var body: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(.inkSubtle)
                .symbolEffect(.bounce, options: .repeating.speed(0.35))
                .padding(.top, Spacing.xl)
            Text("No chats yet")
                .font(.display)
                .foregroundStyle(.ink)
            Text("Press \u{2318}N to start.")
                .font(.callout.italic())
                .foregroundStyle(.inkMuted)
        }
        .padding(.vertical, Spacing.lg)
    }
}
