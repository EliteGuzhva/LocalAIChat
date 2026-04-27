//
//  GenerationInfoView.swift
//  LocalAIChat
//

import SwiftUI

/// HUD-style readout: pulsing status dot + numeric tok/s + uppercased mono "TOK/S".
struct GenerationInfoView: View {
    let tokensPerSecond: Double
    var isActive: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(isActive ? Color.neon : Color.inkSubtle)
                .frame(width: 6, height: 6)
                .glow(.neon, radius: 6, intensity: isActive ? 0.7 : 0, pulses: isActive)

            Text(tokensPerSecond, format: .number.precision(.fractionLength(2)))
                .font(.mono)
                .foregroundStyle(.inkMuted)
                .monospacedDigit()
                .contentTransition(.numericText(value: tokensPerSecond))

            Text("TOK/S")
                .font(.monoCaps)
                .foregroundStyle(.inkSubtle)
        }
    }
}

#Preview("Idle") {
    GenerationInfoView(tokensPerSecond: 0, isActive: false)
        .padding()
}

#Preview("Active") {
    GenerationInfoView(tokensPerSecond: 58.5834, isActive: true)
        .padding()
}
