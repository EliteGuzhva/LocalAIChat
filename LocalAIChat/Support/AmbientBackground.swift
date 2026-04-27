//
//  AmbientBackground.swift
//  LocalAIChat
//
//  Slow-drifting MeshGradient that sits behind the conversation. Drifts at 30Hz
//  while `isActive`; freezes (no re-tick) when idle to save GPU/battery.
//

import SwiftUI

struct AmbientBackground: View {
    var isActive: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0/30.0)) { ctx in
            // Freeze the phase when idle — render once, no animation.
            let t = isActive ? ctx.date.timeIntervalSinceReferenceDate : 0
            let phase = t * 0.12  // very slow drift

            let neonOpacity: Double = isActive ? 0.18 : 0.07

            MeshGradient(
                width: 3,
                height: 3,
                points: meshPoints(phase: phase),
                colors: meshColors(neonOpacity: neonOpacity)
            )
        }
        .ignoresSafeArea()
    }

    private func meshPoints(phase: Double) -> [SIMD2<Float>] {
        let s = { (a: Double) in Float(0.5 + a) }
        return [
            SIMD2(0.0, 0.0),
            SIMD2(s(0.05 * sin(phase)),         0.0),
            SIMD2(1.0, 0.0),
            SIMD2(0.0,                          s(0.05 * cos(phase * 1.3))),
            SIMD2(s(0.04 * sin(phase * 0.7)),   s(0.04 * cos(phase * 0.9))),
            SIMD2(1.0,                          s(0.05 * sin(phase * 1.1))),
            SIMD2(0.0, 1.0),
            SIMD2(s(0.05 * cos(phase * 0.6)),   1.0),
            SIMD2(1.0, 1.0),
        ]
    }

    private func meshColors(neonOpacity: Double) -> [Color] {
        [
            .bg,                          .neon.opacity(neonOpacity),       .bg,
            .neon.opacity(neonOpacity * 0.8), .bg,                          .neon.opacity(neonOpacity * 0.6),
            .bg,                          .neon.opacity(neonOpacity * 0.7), .bg,
        ]
    }
}

#Preview("Idle") {
    AmbientBackground(isActive: false)
        .frame(width: 600, height: 400)
}

#Preview("Active") {
    AmbientBackground(isActive: true)
        .frame(width: 600, height: 400)
}
