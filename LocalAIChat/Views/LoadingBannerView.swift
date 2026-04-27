import SwiftUI

/// Floating glass card surfacing model-loading state. Sits at the top of the detail
/// pane with breathing room around it; appears only when there's something to say.
/// Breathes neon while active and blooms green on completion.
struct LoadingBannerView: View {
    let progress: Progress?
    let isLoadingModel: Bool
    let isWarmingUp: Bool

    var body: some View {
        if isLoadingModel {
            if let progress, hasActiveProgress(progress) {
                card { downloadingContent(progress) }
            } else {
                card { simpleContent("Loading model\u{2026}", icon: "arrow.down.circle.fill") }
            }
        } else if isWarmingUp {
            card { simpleContent("Warming up\u{2026}", icon: "wand.and.stars") }
        }
    }

    private func hasActiveProgress(_ progress: Progress) -> Bool {
        guard !progress.isFinished, progress.totalUnitCount > 0 else { return false }
        return progress.completedUnitCount < progress.totalUnitCount
    }

    @ViewBuilder
    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm + 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surface, in: .rect(cornerRadius: Radius.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                    .strokeBorder(Color.hairline, lineWidth: 1)
            )
            .softShadow(radius: 14, y: 6, opacity: 0.18)
            .glow(.neon, radius: 16, intensity: 0.4, pulses: true)
            .padding(.horizontal, Spacing.md)
            .padding(.top, Spacing.sm)
            .celebrate(on: isLoadingModel, color: .stateOK)
            .transition(
                .move(edge: .top)
                    .combined(with: .opacity)
                    .combined(with: .scale(scale: 0.92, anchor: .top))
            )
            .hapticSuccess(trigger: isLoadingModel)
    }

    private func downloadingContent(_ progress: Progress) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.body)
                    .foregroundStyle(.tint)
                    .variableColorActive(true)
                Text("Loading model")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.ink)
                Spacer()
                Text(percent(progress.fractionCompleted))
                    .font(.mono)
                    .foregroundStyle(.inkMuted)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: progress.fractionCompleted))
            }
            ShimmerProgressBar(fraction: progress.fractionCompleted.isFinite ? progress.fractionCompleted : 0)
                .frame(height: 6)
            let detail = progress.localizedAdditionalDescription ?? ""
            if !detail.isEmpty {
                Text(detail)
                    .font(.label)
                    .foregroundStyle(.inkMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
    }

    private func simpleContent(_ label: String, icon: String) -> some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.tint)
                .variableColorActive(true)
            Text(label)
                .font(.body)
                .foregroundStyle(.ink)
            Spacer()
            ProgressView().controlSize(.small)
        }
    }

    private func percent(_ fraction: Double) -> String {
        guard fraction.isFinite else { return "\u{2014}" }
        return "\(Int((fraction * 100).rounded()))%"
    }
}

/// Custom progress capsule with neon→ok gradient fill and a sweeping shimmer band.
struct ShimmerProgressBar: View {
    var fraction: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.surface)
                Capsule()
                    .fill(LinearGradient(
                        colors: [.neon, .stateOK],
                        startPoint: .leading,
                        endPoint: .trailing))
                    .frame(width: max(0, geo.size.width * max(0, min(1, fraction))))
                    .overlay(shimmer(width: geo.size.width).clipShape(Capsule()))
                    .animation(.smooth, value: fraction)
            }
        }
    }

    @ViewBuilder
    private func shimmer(width: CGFloat) -> some View {
        TimelineView(.animation) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let phase = t.truncatingRemainder(dividingBy: 2.0) / 2.0
            let bandWidth = max(40, width * 0.3)
            let pos = -bandWidth + (width + bandWidth) * phase

            Rectangle()
                .fill(LinearGradient(
                    colors: [.clear, Color.white.opacity(0.55), .clear],
                    startPoint: .leading,
                    endPoint: .trailing))
                .frame(width: bandWidth)
                .offset(x: pos)
        }
    }
}

#Preview("Downloading") {
    let p = Progress(totalUnitCount: 100)
    p.completedUnitCount = 37
    return LoadingBannerView(progress: p, isLoadingModel: true, isWarmingUp: false)
        .frame(width: 560)
        .padding(.bottom)
}

#Preview("Loading cached") {
    LoadingBannerView(progress: nil, isLoadingModel: true, isWarmingUp: false)
        .frame(width: 560)
        .padding(.bottom)
}

#Preview("Warming up") {
    LoadingBannerView(progress: nil, isLoadingModel: false, isWarmingUp: true)
        .frame(width: 560)
        .padding(.bottom)
}
