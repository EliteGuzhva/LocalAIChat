//
//  CustomModal.swift
//  LocalAIChat
//
//  Overlay modal — full-screen dim backdrop + centered panel with neon glow.
//  Pop-in animation, click-outside-to-close, Esc to close.
//

import SwiftUI

struct CustomModal<Content: View>: View {
    @Binding var isPresented: Bool
    var title: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            // Backdrop
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { isPresented = false }
                .transition(.opacity)

            // Panel
            VStack(alignment: .leading, spacing: Spacing.md) {
                if let title {
                    Text(title)
                        .font(.display)
                        .foregroundStyle(.ink)
                }
                content()
            }
            .padding(Spacing.lg)
            .frame(minWidth: 360, idealWidth: 420, maxWidth: 480)
            .background(Color.surfaceRaised, in: .rect(cornerRadius: Radius.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                    .strokeBorder(Color.hairline, lineWidth: 1)
            )
            .softShadow(radius: 32, y: 12, opacity: 0.5)
            .glow(.neon, radius: 24, intensity: 0.30)
            .transition(.scale(scale: 0.92).combined(with: .opacity))
            .onExitCommand { isPresented = false }
        }
        .animation(.smooth, value: isPresented)
    }
}

#Preview {
    CustomModal(isPresented: .constant(true), title: "Rename Chat") {
        VStack(alignment: .trailing, spacing: Spacing.md) {
            CustomTextField(text: .constant("My chat"), placeholder: "Title")
            HStack(spacing: Spacing.sm) {
                Spacer()
                CustomButton(title: "Cancel", role: .cancel) {}
                CustomButton(title: "Save", role: .primary) {}
            }
        }
    }
    .frame(width: 600, height: 400)
    .background(Color.bg)
}
