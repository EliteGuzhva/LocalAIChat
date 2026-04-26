import SwiftUI

struct LoadingBannerView: View {
    let progress: Progress?
    let isLoadingModel: Bool
    let isWarmingUp: Bool

    var body: some View {
        if isLoadingModel {
            if let progress, hasActiveProgress(progress) {
                loadingProgressView(progress)
            } else {
                spinnerView("Loading model…")
            }
        } else if isWarmingUp {
            spinnerView("Generating…")
        }
    }

    private func hasActiveProgress(_ progress: Progress) -> Bool {
        guard !progress.isFinished, progress.totalUnitCount > 0 else { return false }
        return progress.completedUnitCount < progress.totalUnitCount
    }

    private func loadingProgressView(_ progress: Progress) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.down.circle.fill")
                    .foregroundStyle(.tint)
                Text("Loading model")
                    .fontWeight(.semibold)
                Spacer()
                Text(percent(progress.fractionCompleted))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: progress.fractionCompleted.isFinite ? progress.fractionCompleted : 0)
            let detail = progress.localizedAdditionalDescription ?? ""
            if !detail.isEmpty {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial)
    }

    private func spinnerView(_ label: String) -> some View {
        HStack(spacing: 10) {
            ProgressView().controlSize(.small)
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial)
    }

    private func percent(_ fraction: Double) -> String {
        guard fraction.isFinite else { return "—" }
        return "\(Int((fraction * 100).rounded()))%"
    }
}

#Preview("Downloading") {
    let p = Progress(totalUnitCount: 100)
    p.completedUnitCount = 37
    return LoadingBannerView(progress: p, isLoadingModel: true, isWarmingUp: false)
}

#Preview("Loading cached") {
    LoadingBannerView(progress: nil, isLoadingModel: true, isWarmingUp: false)
}

#Preview("Warming up") {
    LoadingBannerView(progress: nil, isLoadingModel: false, isWarmingUp: true)
}
