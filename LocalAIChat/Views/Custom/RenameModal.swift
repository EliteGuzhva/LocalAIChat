//
//  RenameModal.swift
//  LocalAIChat
//
//  Custom modal that owns the draft title state for renaming a chat.
//

import SwiftUI

struct RenameModal: View {
    let chat: Chat
    @Binding var isPresented: Bool
    let onSave: (String) -> Void

    @State private var draftTitle: String

    init(chat: Chat, isPresented: Binding<Bool>, onSave: @escaping (String) -> Void) {
        self.chat = chat
        self._isPresented = isPresented
        self.onSave = onSave
        self._draftTitle = State(initialValue: chat.title)
    }

    var body: some View {
        CustomModal(isPresented: $isPresented, title: "Rename Chat") {
            VStack(alignment: .trailing, spacing: Spacing.md) {
                CustomTextField(
                    text: $draftTitle,
                    placeholder: "Title",
                    onSubmit: save
                )
                HStack(spacing: Spacing.sm) {
                    Spacer()
                    CustomButton(title: "Cancel", role: .cancel) {
                        isPresented = false
                    }
                    CustomButton(title: "Save", role: .primary, action: save)
                }
            }
        }
    }

    private func save() {
        let trimmed = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        onSave(trimmed)
        isPresented = false
    }
}
