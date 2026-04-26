//
//  MessageView.swift
//  LocalAIChat
//

import AVKit
import SwiftUI

/// A view that displays a single message in the chat interface.
/// Supports different message roles (user, assistant, system) and media attachments.
struct MessageView: View {
    let message: PersistedMessage

    init(_ message: PersistedMessage) {
        self.message = message
    }

    var body: some View {
        switch message.role {
        case .user:
            // User messages are right-aligned with blue background
            HStack {
                Spacer()
                VStack(alignment: .trailing, spacing: 8) {
                    if let firstImage = message.images.first {
                        AsyncImage(url: firstImage) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            ProgressView()
                        }
                        .frame(maxWidth: 250, maxHeight: 200)
                        .clipShape(.rect(cornerRadius: 12))
                    }

                    if let firstVideo = message.videos.first {
                        VideoPlayer(player: AVPlayer(url: firstVideo))
                            .frame(width: 250, height: 340)
                            .clipShape(.rect(cornerRadius: 12))
                    }

                    Text(LocalizedStringKey(message.content))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .background(.tint, in: .rect(cornerRadius: 16))
                        .textSelection(.enabled)
                }
            }

        case .assistant:
            assistantBody

        case .system:
            Label(message.content, systemImage: "desktopcomputer")
                .font(.headline)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private var assistantBody: some View {
        let parsed = ParsedAssistantContent.parse(
            message.content, expectsThinking: message.expectsThinking)
        return HStack {
            VStack(alignment: .leading, spacing: 8) {
                if let thinking = parsed.thinking, !thinking.isEmpty {
                    ThinkingBlockView(thinking: thinking, isComplete: parsed.isThinkingComplete)
                }
                if !parsed.visibleContent.isEmpty {
                    Text(LocalizedStringKey(parsed.visibleContent))
                        .textSelection(.enabled)
                }
            }
            Spacer()
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        MessageView(.system("You are a helpful assistant."))
        MessageView(.user("Hello!"))
        MessageView(.assistant("Hi! How can I help?"))
    }
    .padding()
}
