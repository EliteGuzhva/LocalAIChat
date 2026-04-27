//
//  MessageView.swift
//  LocalAIChat
//

import AVKit
import SwiftUI

/// A single chat turn rendered as a glass bubble.
/// User messages: high-contrast ink-colored bubble, right-aligned, blooms on appear.
/// Assistant messages: translucent material bubble, left-aligned, pulses neon while
/// streaming and blooms green on completion.
/// System messages: quiet centered italic line.
struct MessageView: View {
    let message: PersistedMessage
    /// True only for the assistant message currently receiving streamed tokens.
    let isStreaming: Bool
    /// Current generation rate — drives the streaming border pulse frequency.
    let tokensPerSecond: Double

    init(_ message: PersistedMessage, isStreaming: Bool = false, tokensPerSecond: Double = 0) {
        self.message = message
        self.isStreaming = isStreaming
        self.tokensPerSecond = tokensPerSecond
    }

    var body: some View {
        switch message.role {
        case .user:
            userBody
        case .assistant:
            assistantBody
        case .system:
            systemBody
        }
    }

    // MARK: - User

    private var userBody: some View {
        HStack(alignment: .bottom, spacing: 0) {
            Spacer(minLength: Spacing.xl)
            VStack(alignment: .trailing, spacing: Spacing.sm) {
                if let firstImage = message.images.first {
                    AsyncImage(url: firstImage) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        ProgressView()
                    }
                    .frame(maxWidth: 280, maxHeight: 200)
                    .clipShape(.rect(cornerRadius: Radius.md))
                    .softShadow(radius: 10, y: 4, opacity: 0.20)
                    .hoverLift(scale: 1.01, glowOnHover: true)
                }

                if let firstVideo = message.videos.first {
                    VideoPlayer(player: AVPlayer(url: firstVideo))
                        .frame(width: 280, height: 320)
                        .clipShape(.rect(cornerRadius: Radius.md))
                        .softShadow(radius: 10, y: 4, opacity: 0.20)
                        .hoverLift(scale: 1.01, glowOnHover: true)
                }

                if !message.content.isEmpty {
                    Text(LocalizedStringKey(message.content))
                        .font(.body)
                        .foregroundStyle(Color.bg)
                        .multilineTextAlignment(.leading)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 14)
                        .background(
                            Color.ink.gradient,
                            in: .rect(cornerRadius: Radius.bubble, style: .continuous))
                        .softShadow(radius: 12, y: 5, opacity: 0.28)
                        .textSelection(.enabled)
                        .appearBloom(
                            color: .neon,
                            enabled: message.createdAt.timeIntervalSinceNow > -3)
                        .hoverLift(scale: 1.01)
                }
            }
        }
    }

    // MARK: - Assistant

    private var assistantBody: some View {
        let parsed = ParsedAssistantContent.parse(
            message.content, expectsThinking: message.expectsThinking)
        let showWaitingDots = isStreaming
            && parsed.visibleContent.isEmpty
            && (parsed.thinking?.isEmpty ?? true)

        return HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                if let thinking = parsed.thinking, !thinking.isEmpty {
                    ThinkingBlockView(thinking: thinking, isComplete: parsed.isThinkingComplete)
                }

                if !parsed.visibleContent.isEmpty {
                    Text(LocalizedStringKey(parsed.visibleContent))
                        .font(.body)
                        .foregroundStyle(.ink)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if isStreaming && !parsed.visibleContent.isEmpty {
                    TypingDots()
                        .padding(.top, 2)
                }

                if showWaitingDots {
                    TypingDots()
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 14)
            .background(Color.surface, in: .rect(cornerRadius: Radius.bubble, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.bubble, style: .continuous)
                    .strokeBorder(Color.hairline, lineWidth: 1)
            )
            .softShadow(radius: 10, y: 4, opacity: 0.10)
            .streamingPulse(isStreaming: isStreaming, tokensPerSecond: tokensPerSecond)
            .celebrate(on: isStreaming, color: .stateOK)
            .hoverLift(scale: 1.005, glowOnHover: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: Spacing.xl)
        }
    }

    // MARK: - System

    private var systemBody: some View {
        HStack(spacing: Spacing.md) {
            Rectangle().fill(Color.hairline).frame(height: 1)
            Text(message.content)
                .font(.callout.italic())
                .foregroundStyle(.inkMuted)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .layoutPriority(1)
                .textSelection(.enabled)
            Rectangle().fill(Color.hairline).frame(height: 1)
        }
        .padding(.vertical, Spacing.xs)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: Spacing.md) {
            MessageView(.system("You are a helpful assistant."))
            MessageView(.user("How does **markdown** rendering work?"))
            MessageView(
                .assistant(
                    "It works by passing the content through `LocalizedStringKey`, which SwiftUI parses for inline markdown."
                ))
            MessageView(.assistant(""), isStreaming: true, tokensPerSecond: 0)
            MessageView(.assistant("Streaming a partial answer"), isStreaming: true, tokensPerSecond: 32)
        }
        .padding(Spacing.lg)
    }
    .frame(width: 560, height: 600)
}
