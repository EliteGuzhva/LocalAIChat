//
//  ChatListView.swift
//  LocalAIChat
//

import SwiftData
import SwiftUI

/// Sidebar listing all persisted chats. Selection drives the detail pane.
struct ChatListView: View {
    @Query(sort: \Chat.updatedAt, order: .reverse) private var chats: [Chat]
    @Binding var selection: Chat?
    let onNewChat: () -> Void
    let onDelete: (Chat) -> Void
    let onRename: (Chat, String) -> Void

    @State private var renamingChat: Chat?
    @State private var draftTitle: String = ""

    var body: some View {
        List(selection: $selection) {
            if chats.isEmpty {
                ContentUnavailableView(
                    "No chats yet",
                    systemImage: "bubble.left.and.bubble.right",
                    description: Text("Tap the new-chat button to start.")
                )
                .listRowBackground(Color.clear)
            } else {
                ForEach(chats) { chat in
                    ChatRow(chat: chat)
                        .tag(chat)
                        .contextMenu {
                            Button {
                                draftTitle = chat.title
                                renamingChat = chat
                            } label: {
                                Label("Rename", systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                onDelete(chat)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
                .onDelete { indexSet in
                    for idx in indexSet { onDelete(chats[idx]) }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: onNewChat) {
                    Label("New Chat", systemImage: "square.and.pencil")
                }
                .keyboardShortcut("n", modifiers: [.command])
            }
        }
        .navigationTitle("Chats")
        .alert("Rename Chat", isPresented: Binding(
            get: { renamingChat != nil },
            set: { if !$0 { renamingChat = nil } }
        )) {
            TextField("Title", text: $draftTitle)
            Button("Cancel", role: .cancel) { renamingChat = nil }
            Button("Save") {
                if let chat = renamingChat {
                    onRename(chat, draftTitle)
                }
                renamingChat = nil
            }
        }
    }
}

private struct ChatRow: View {
    let chat: Chat

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(chat.title)
                .lineLimit(1)
                .font(.body)
            HStack(spacing: 6) {
                Text(chat.modelName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text("·")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(chat.updatedAt, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
