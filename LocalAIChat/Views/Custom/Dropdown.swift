//
//  Dropdown.swift
//  LocalAIChat
//
//  Custom dropdown — the click-handle is a tinted pill; the menu is an overlay
//  panel anchored beneath. Esc / clicking outside / picking a row all close it.
//

import SwiftUI

struct Dropdown<Item: Hashable & Identifiable>: View {
    @Binding var selection: Item
    let options: [Item]
    let label: (Item) -> String
    /// Optional trailing indicator (e.g. "●" for downloaded model).
    var trailing: ((Item) -> String?)? = nil
    /// Optional color for the trailing indicator.
    var trailingColor: Color = .stateOK

    @State private var isOpen = false

    var body: some View {
        Button {
            isOpen.toggle()
        } label: {
            HStack(spacing: 6) {
                Text(label(selection))
                    .font(.label)
                    .foregroundStyle(.ink)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.inkMuted)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
                    .animation(.morph, value: isOpen)
            }
            .padding(.horizontal, Spacing.sm + 2)
            .padding(.vertical, 6)
            .background(
                isOpen ? Color.neon.opacity(0.10) : Color.surface,
                in: .rect(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(
                        isOpen ? Color.neon.opacity(0.6) : Color.hairline,
                        lineWidth: 1)
            )
            .glow(.neon, radius: 8, intensity: isOpen ? 0.4 : 0)
            .animation(.snappy, value: isOpen)
        }
        .buttonStyle(PressablePlainStyle())
        .overlay(alignment: .topLeading) {
            if isOpen {
                DropdownMenu(
                    options: options,
                    selection: $selection,
                    label: label,
                    trailing: trailing,
                    trailingColor: trailingColor,
                    isOpen: $isOpen
                )
                .padding(.top, 38)
                .zIndex(999)
                .transition(.scale(scale: 0.95, anchor: .top).combined(with: .opacity))
            }
        }
        .animation(.morph, value: isOpen)
    }
}

private struct DropdownMenu<Item: Hashable & Identifiable>: View {
    let options: [Item]
    @Binding var selection: Item
    let label: (Item) -> String
    var trailing: ((Item) -> String?)? = nil
    var trailingColor: Color
    @Binding var isOpen: Bool

    var body: some View {
        VStack(spacing: 0) {
            ForEach(options) { option in
                DropdownRow(
                    label: label(option),
                    trailingMark: trailing?(option),
                    trailingColor: trailingColor,
                    isSelected: option == selection,
                    onTap: {
                        selection = option
                        isOpen = false
                    }
                )
            }
        }
        .frame(minWidth: 220)
        .padding(.vertical, 4)
        .background(Color.surfaceRaised, in: .rect(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.hairline, lineWidth: 1)
        )
        .softShadow(radius: 20, y: 8, opacity: 0.35)
    }
}

private struct DropdownRow: View {
    let label: String
    let trailingMark: String?
    let trailingColor: Color
    let isSelected: Bool
    let onTap: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Spacing.sm) {
                if let mark = trailingMark {
                    Text(mark)
                        .font(.system(size: 9))
                        .foregroundStyle(trailingColor)
                        .glow(trailingColor, radius: 4, intensity: 0.6)
                        .frame(width: 10)
                } else {
                    Color.clear.frame(width: 10)
                }
                Text(label)
                    .font(.label)
                    .foregroundStyle(isSelected ? .neon : .ink)
                    .lineLimit(1)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.neon)
                }
            }
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, 7)
            .background(
                isSelected ? Color.neon.opacity(0.10) :
                isHovered ? Color.surface : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        #if os(macOS)
        .onHover { isHovered = $0 }
        #endif
        .animation(.snappy, value: isHovered)
    }
}
