//
//  ConversationView.swift
//  LocalAIChat
//

import SwiftData
import SwiftUI

/// Displays the chat conversation as a scrollable list of messages.
///
/// The parent applies `.id(chatID)` so each chat gets its own view instance.
/// That makes save/restore unambiguous: `onDisappear` writes the dying view's
/// last-known anchor, `task` restores the new view's saved anchor on appear.
struct ConversationView: View {
    let messages: [PersistedMessage]
    let chatID: PersistentIdentifier?
    let getSavedAnchor: (PersistentIdentifier?) -> UUID?
    let saveAnchor: (UUID?, PersistentIdentifier?) -> Void

    @State private var scrolledID: UUID?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(messages) { message in
                    MessageView(message)
                        .padding(.horizontal, 12)
                        .id(message.id)
                }
            }
            .scrollTargetLayout()
        }
        .padding(.vertical, 8)
        .scrollPosition(id: $scrolledID, anchor: .bottom)
        .task {
            // Layout needs a tick to settle on the new content size before we can
            // scroll to a meaningful target.
            try? await Task.sleep(for: .milliseconds(50))
            scrolledID = getSavedAnchor(chatID) ?? messages.last?.id
        }
        .onChange(of: messages.count) { _, _ in
            withAnimation(.easeOut(duration: 0.2)) {
                scrolledID = messages.last?.id
            }
        }
        .onChange(of: messages.last?.content) { _, _ in
            // Streaming: stick to the last message so token-by-token growth keeps
            // the bottom in view.
            scrolledID = messages.last?.id
        }
        .onChange(of: scrolledID) { _, newID in
            // Continuously mirror the user's scroll position into the parent's memo
            // so a sudden teardown (parent remounts) doesn't lose the anchor.
            saveAnchor(newID, chatID)
        }
        .onDisappear {
            saveAnchor(scrolledID, chatID)
        }
    }
}

#Preview {
    ConversationView(
        messages: SampleData.conversation,
        chatID: nil,
        getSavedAnchor: { _ in nil },
        saveAnchor: { _, _ in }
    )
}
