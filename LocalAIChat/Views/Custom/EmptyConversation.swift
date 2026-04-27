//
//  EmptyConversation.swift
//  LocalAIChat
//
//  Welcome / empty-state for the conversation pane when no chat is selected.
//  Big lazy-bouncing glyph + display title + italic hint + CTA.
//

import SwiftUI

struct EmptyConversation: View {
    let onNewChat: () -> Void

    var body: some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 64, weight: .ultraLight))
                .foregroundStyle(.inkSubtle)
                .symbolEffect(.bounce, options: .repeating.speed(0.3))
                .glow(.neon, radius: 18, intensity: 0.25, pulses: true)

            VStack(spacing: 6) {
                Text("Start a conversation")
                    .font(.display)
                    .foregroundStyle(.ink)
                Text("Type below or pick a chat from the sidebar.")
                    .font(.callout.italic())
                    .foregroundStyle(.inkMuted)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
