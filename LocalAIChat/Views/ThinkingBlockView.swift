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

/// Collapsible disclosure block that shows the model's chain-of-thought.
/// Starts collapsed by default; the user clicks to peek at the reasoning.
struct ThinkingBlockView: View {
    let thinking: String
    let isComplete: Bool

    @State private var isExpanded: Bool = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            Text(thinking)
                .font(.callout)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isComplete ? "brain" : "ellipsis.circle")
                    .foregroundStyle(.tint)
                Text(isComplete ? "Thoughts" : "Thinking…")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.4), in: .rect(cornerRadius: 10))
    }
}

#Preview("Thinking in progress") {
    ThinkingBlockView(thinking: "Hmm, the user is asking about…", isComplete: false)
        .padding()
}

#Preview("Thinking complete") {
    ThinkingBlockView(
        thinking: "Step 1: parse the request.\nStep 2: form the answer.",
        isComplete: true
    )
    .padding()
}
