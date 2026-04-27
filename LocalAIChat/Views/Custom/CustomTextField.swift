//
//  CustomTextField.swift
//  LocalAIChat
//
//  Single-line custom text input with focus-ring glow. Used inside modals.
//

import SwiftUI

struct CustomTextField: View {
    @Binding var text: String
    let placeholder: String
    var onSubmit: (() -> Void)? = nil

    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(
            "",
            text: $text,
            prompt: Text(placeholder).foregroundColor(.inkMuted)
        )
        .textFieldStyle(.plain)
        .font(.body)
        .foregroundStyle(.ink)
        .focused($isFocused)
        .onSubmit { onSubmit?() }
        .padding(.horizontal, Spacing.sm + 2)
        .padding(.vertical, 9)
        .background(Color.surface, in: .rect(cornerRadius: 8, style: .continuous))
        .focusRing(isFocused: isFocused, radius: 8)
        .onAppear { isFocused = true }
    }
}

#Preview {
    VStack {
        CustomTextField(text: .constant(""), placeholder: "Title")
        CustomTextField(text: .constant("Filled value"), placeholder: "Title")
    }
    .padding()
    .background(Color.bg)
}
