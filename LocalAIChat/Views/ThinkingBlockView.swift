import SwiftUI

/// Result of splitting a streamed assistant message into thinking and visible parts.
struct ParsedAssistantContent {
    let thinking: String?
    let isThinkingComplete: Bool
    let visibleContent: String

    static func parse(_ content: String, expectsThinking: Bool = false) -> ParsedAssistantContent {
        let openRange = content.range(of: "<think>")
        let closeRange = content.range(of: "</think>")

        // Both tags present — standard case.
        if let openRange, let closeRange, openRange.upperBound <= closeRange.lowerBound {
            let preThink = String(content[..<openRange.lowerBound])
            let thinking = String(content[openRange.upperBound..<closeRange.lowerBound])
            let after = String(content[closeRange.upperBound...])
            let visible = (preThink + after)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return ParsedAssistantContent(
                thinking: thinking.trimmingCharacters(in: .whitespacesAndNewlines),
                isThinkingComplete: true,
                visibleContent: visible)
        }

        // Only opening tag — mid-stream, thoughts still being produced.
        if let openRange {
            let preThink = String(content[..<openRange.lowerBound])
            let thinking = String(content[openRange.upperBound...])
            return ParsedAssistantContent(
                thinking: thinking.trimmingCharacters(in: .whitespacesAndNewlines),
                isThinkingComplete: false,
                visibleContent: preThink.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        // Only closing tag — chat template primed `<think>` implicitly. Treat everything
        // before `</think>` as the (now complete) thinking block.
        if let closeRange {
            let thinking = String(content[..<closeRange.lowerBound])
            let after = String(content[closeRange.upperBound...])
            return ParsedAssistantContent(
                thinking: thinking.trimmingCharacters(in: .whitespacesAndNewlines),
                isThinkingComplete: true,
                visibleContent: after.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        // No tags at all. If the assistant turn is expected to begin inside a thinking block
        // (chat template primed `<think>` implicitly), fold the streamed text as in-progress
        // thoughts until `</think>` arrives. Otherwise it's plain text.
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if expectsThinking && !trimmed.isEmpty {
            return ParsedAssistantContent(
                thinking: trimmed, isThinkingComplete: false, visibleContent: "")
        }
        return ParsedAssistantContent(
            thinking: nil, isThinkingComplete: false, visibleContent: content)
    }
}

/// Soft, tinted disclosure block for the model's chain-of-thought.
/// Variable-color icon while reasoning; blooms green when complete.
/// Uses `.animation(_:value: isExpanded)` (not `.animation` over the whole view)
/// so streamed chunks arriving inside `thinking` do not animate the container's height.
struct ThinkingBlockView: View {
    let thinking: String
    let isComplete: Bool

    @State private var isExpanded: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            header
            if isExpanded {
                Text(thinking)
                    .font(.callout)
                    .foregroundStyle(.inkMuted)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, Spacing.xs)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .move(edge: .top)),
                        removal: .opacity
                    ))
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            (isComplete ? Color.stateOK : Color.neon).opacity(0.08),
            in: .rect(cornerRadius: Radius.md, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                .strokeBorder(
                    (isComplete ? Color.stateOK : Color.neon).opacity(0.30),
                    lineWidth: 1)
        )
        .glow(.neon, radius: 6, intensity: isComplete ? 0 : 0.30, pulses: !isComplete)
        .animation(.smooth, value: isComplete)
        .animation(.springEntrance, value: isExpanded)
        .celebrate(on: isComplete, color: .stateOK)
        .hapticSelection(trigger: isExpanded)
    }

    private var header: some View {
        Button {
            isExpanded.toggle()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isComplete ? "sparkles" : "brain")
                    .font(.callout)
                    .foregroundStyle(.tint)
                    .variableColorActive(!isComplete)
                    .bouncy(on: isComplete)
                Text(isComplete ? "Thoughts" : "Thinking…")
                    .font(.body.weight(.medium))
                    .foregroundStyle(.ink)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.inkMuted)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    .animation(.morph, value: isExpanded)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview("Thinking in progress") {
    ThinkingBlockView(thinking: "Hmm, the user is asking about…", isComplete: false)
        .padding()
        .frame(width: 480)
}

#Preview("Thinking complete") {
    ThinkingBlockView(
        thinking: "Step 1: parse the request.\nStep 2: form the answer.",
        isComplete: true
    )
    .padding()
    .frame(width: 480)
}
