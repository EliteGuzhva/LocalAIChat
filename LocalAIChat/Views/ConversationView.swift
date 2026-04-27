//
//  ConversationView.swift
//  LocalAIChat
//

import SwiftData
import SwiftUI

/// Displays the chat conversation as a scrollable list of bubbles.
///
/// The parent applies `.id(chatID)` so each chat gets its own view instance.
/// `hasAppeared` gates entrance animations so opening a chat doesn't fly every
/// historical message in from the bottom — we set the scroll target without
/// animation first, then enable transitions for any subsequently-arriving
/// messages.
struct ConversationView: View {
    let messages: [PersistedMessage]
    let chatID: PersistentIdentifier?
    let isGenerating: Bool
    let tokensPerSecond: Double
    let getSavedAnchor: (PersistentIdentifier?) -> UUID?
    let saveAnchor: (UUID?, PersistentIdentifier?) -> Void

    @State private var scrolledID: UUID?
    @State private var hasAppeared = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: Spacing.md) {
                ForEach(messages) { message in
                    MessageView(
                        message,
                        isStreaming: isGenerating
                            && message.role == .assistant
                            && message.id == messages.last?.id,
                        tokensPerSecond: tokensPerSecond
                    )
                    .padding(.horizontal, Spacing.md)
                    .id(message.id)
                    .transition(
                        hasAppeared
                            ? .asymmetric(
                                insertion: .move(edge: .bottom).combined(with: .opacity),
                                removal: .opacity)
                            : .identity
                    )
                }
            }
            .scrollTargetLayout()
            .padding(.vertical, Spacing.md)
        }
        .scrollPosition(id: $scrolledID, anchor: .bottom)
        .task {
            // Layout needs a tick to settle on the new content size before we can
            // scroll to a meaningful target. Set it directly (no animation) so the
            // initial restore is a snap-cut, not a cascade.
            try? await Task.sleep(for: .milliseconds(80))
            scrolledID = getSavedAnchor(chatID) ?? messages.last?.id
            // Enable entrance transitions only after the initial layout settles.
            try? await Task.sleep(for: .milliseconds(120))
            hasAppeared = true
        }
        .onChange(of: messages.count) { _, _ in
            // New message arrived — animate the bottom-stick only after first appear.
            if hasAppeared {
                withAnimation(.springEntrance) {
                    scrolledID = messages.last?.id
                }
            } else {
                scrolledID = messages.last?.id
            }
        }
        .onChange(of: messages.last?.content) { _, _ in
            // Streaming: stick to the last message so token-by-token growth keeps
            // the bottom in view. Must NOT be wrapped in withAnimation — animating
            // every chunk fights the tokenizer for frames.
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
        .hapticTap(trigger: hasAppeared ? messages.count : 0)
    }
}

#Preview {
    ConversationView(
        messages: SampleData.conversation,
        chatID: nil,
        isGenerating: false,
        tokensPerSecond: 0,
        getSavedAnchor: { _ in nil },
        saveAnchor: { _, _ in }
    )
}
