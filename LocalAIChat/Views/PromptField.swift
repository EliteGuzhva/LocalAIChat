//
//  PromptField.swift
//  LocalAIChat
//

import SwiftUI

struct PromptField: View {
    @Binding var prompt: String
    @State private var task: Task<Void, Never>?
    @FocusState private var isFocused: Bool

    let sendButtonAction: () async -> Void
    let mediaButtonAction: (() -> Void)?

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.sm) {
            if let mediaButtonAction {
                Button(action: mediaButtonAction) {
                    Image(systemName: "photo.badge.plus")
                        .font(.body)
                        .foregroundStyle(.inkMuted)
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressablePlainStyle())
                .hoverLift(scale: 1.08, glowOnHover: true)
                .help("Attach image or video")
            }

            TextField(
                "",
                text: $prompt,
                prompt: Text("Message").foregroundColor(.inkMuted),
                axis: .vertical
            )
            .textFieldStyle(.plain)
            .font(.body)
            .foregroundStyle(.ink)
            .lineLimit(1...6)
            .focused($isFocused)
            .submitLabel(.send)
            .onSubmit { triggerSend() }

            sendButton
        }
        .padding(.leading, Spacing.md)
        .padding(.trailing, 4)
        .padding(.vertical, 4)
        .background(.surface, in: .rect(cornerRadius: Radius.capsule, style: .continuous))
        .focusRing(isFocused: isFocused, radius: Radius.capsule)
        .softShadow(radius: 12, y: 4, opacity: 0.10)
        .hapticSelection(trigger: isFocused)
    }

    @ViewBuilder
    private var sendButton: some View {
        let isEmpty = prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let isInactive = !isRunning && isEmpty

        Button(action: triggerSend) {
            Image(systemName: isRunning ? "stop.fill" : "arrow.up")
                .font(.body.weight(.bold))
                .foregroundStyle(.ink)
                .frame(width: 32, height: 32)
                .background(
                    (isRunning ? Color.stateError : Color.neon).gradient,
                    in: .circle)
                .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5))
                .contentTransition(.symbolEffect(.replace))
                .bouncy(on: isRunning)
                .glow(
                    isRunning ? .stateError : .neon,
                    radius: isRunning ? 14 : 12,
                    intensity: isRunning ? 0.7 : (isEmpty ? 0 : 0.65),
                    pulses: !isRunning && !isEmpty)
                .animation(.morph, value: isRunning)
        }
        .buttonStyle(PressablePlainStyle())
        .keyboardShortcut(isRunning ? .cancelAction : .defaultAction)
        .disabled(isInactive)
        .saturation(isInactive ? 0 : 1)
        .opacity(isInactive ? 0.5 : 1)
        .animation(.morph, value: isEmpty)
        .hapticImpact(trigger: isRunning)
    }

    private func triggerSend() {
        if isRunning {
            task?.cancel()
            removeTask()
        } else {
            guard !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            task = Task {
                await sendButtonAction()
                removeTask()
            }
        }
    }

    private var isRunning: Bool {
        task != nil && !(task!.isCancelled)
    }

    private func removeTask() {
        task = nil
    }
}

#Preview {
    VStack {
        PromptField(prompt: .constant(""), sendButtonAction: {}, mediaButtonAction: {})
        PromptField(prompt: .constant("draft message"), sendButtonAction: {}, mediaButtonAction: nil)
    }
    .padding()
    .frame(width: 520)
}
