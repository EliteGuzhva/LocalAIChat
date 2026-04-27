//
//  ToggleSwitch.swift
//  LocalAIChat
//
//  Custom sliding-knob switch — neon-fill on, surface-fill off.
//

import SwiftUI

struct ToggleSwitch: View {
    @Binding var isOn: Bool
    var isEnabled: Bool = true

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            ZStack {
                Capsule()
                    .fill(isOn ? Color.neon.opacity(0.30) : Color.surface)
                    .overlay(
                        Capsule().strokeBorder(
                            isOn ? Color.neon.opacity(0.7) : Color.hairline,
                            lineWidth: 1)
                    )
                    .frame(width: 36, height: 20)
                    .glow(.neon, radius: 6, intensity: isOn ? 0.4 : 0)

                Circle()
                    .fill(isOn ? Color.neon : Color.inkSubtle)
                    .frame(width: 14, height: 14)
                    .glow(.neon, radius: 5, intensity: isOn ? 0.7 : 0)
                    .offset(x: isOn ? 8 : -8)
            }
            .animation(.morph, value: isOn)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressablePlainStyle())
        .disabled(!isEnabled)
        .saturation(isEnabled ? 1 : 0)
        .opacity(isEnabled ? 1 : 0.4)
    }
}

#Preview {
    VStack(spacing: 12) {
        ToggleSwitch(isOn: .constant(false))
        ToggleSwitch(isOn: .constant(true))
        ToggleSwitch(isOn: .constant(true), isEnabled: false)
    }
    .padding()
    .background(Color.bg)
}
