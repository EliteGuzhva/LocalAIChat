//
//  MediaPreviewView.swift
//  LocalAIChat
//

import AVFoundation
import AVKit
import SwiftUI

/// Horizontal scrollable list of attached media previews. Blooms once on attach/remove.
struct MediaPreviewsView: View {
    let mediaSelection: MediaSelection

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                ForEach(mediaSelection.images, id: \.self) { imageURL in
                    MediaPreviewView(
                        mediaURL: imageURL,
                        type: .image,
                        onRemove: {
                            mediaSelection.images.removeAll(where: { $0 == imageURL })
                        }
                    )
                    .transition(.scale.combined(with: .opacity))
                }
                ForEach(mediaSelection.videos, id: \.self) { videoURL in
                    MediaPreviewView(
                        mediaURL: videoURL,
                        type: .video,
                        onRemove: {
                            mediaSelection.videos.removeAll(where: { $0 == videoURL })
                        }
                    )
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, Spacing.md)
        }
        .padding(.top, Spacing.sm)
        .celebrate(on: totalCount, color: .neon)
        .hapticImpact(trigger: totalCount)
    }

    private var totalCount: Int {
        mediaSelection.images.count + mediaSelection.videos.count
    }
}

/// A single attached media item with a glass remove button overlay.
struct MediaPreviewView: View {
    let mediaURL: URL
    let type: MediaPreviewType
    let onRemove: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            switch type {
            case .image:
                AsyncImage(url: mediaURL) { image in
                    image
                        .resizable()
                        .scaledToFit()
                        .frame(height: 100)
                        .clipShape(.rect(cornerRadius: Radius.md, style: .continuous))
                } placeholder: {
                    ProgressView()
                        .frame(width: 150, height: 100)
                }
            case .video:
                VideoPlayer(player: AVPlayer(url: mediaURL))
                    .frame(width: 150, height: 100)
                    .clipShape(.rect(cornerRadius: Radius.md, style: .continuous))
            }

            RemoveButton(action: onRemove)
        }
        .softShadow(radius: 8, y: 3, opacity: 0.18)
        .hoverLift(scale: 1.04, glowOnHover: true)
    }
}

/// Remove button — small glass capsule with an xmark. Hovers red on macOS to
/// preview the destructive action.
struct RemoveButton: View {
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(
                    Circle().fill(
                        isHovered
                            ? Color.stateError.opacity(0.85)
                            : Color.black.opacity(0.65))
                )
                .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5))
                .glow(
                    isHovered ? .stateError : .clear,
                    radius: 6,
                    intensity: isHovered ? 0.6 : 0)
                .animation(.snappy, value: isHovered)
        }
        .buttonStyle(PressablePlainStyle())
        #if os(macOS)
        .onHover { isHovered = $0 }
        #endif
        .padding(6)
    }
}

extension MediaPreviewView {
    enum MediaPreviewType {
        case image
        case video
    }
}

#Preview("Remove Button") {
    RemoveButton {}
        .padding()
        .background(Color.gray)
}
