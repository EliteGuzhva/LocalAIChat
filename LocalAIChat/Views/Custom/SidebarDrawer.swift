//
//  SidebarDrawer.swift
//  LocalAIChat
//
//  Sliding overlay drawer hosting the chat list. Backdrop dim catches outside
//  taps to close. Slides from leading edge with a smooth animation.
//

import SwiftUI

struct SidebarDrawer: View {
    @Binding var isOpen: Bool
    @Binding var selection: Chat?
    let onNewChat: () -> Void
    let onDelete: (Chat) -> Void
    let onRename: (Chat) -> Void

    var body: some View {
        ZStack(alignment: .leading) {
            if isOpen {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture { isOpen = false }
                    .transition(.opacity)
            }

            if isOpen {
                ChatListContent(
                    selection: $selection,
                    onNewChat: {
                        onNewChat()
                        isOpen = false
                    },
                    onDelete: onDelete,
                    onRename: { chat in
                        onRename(chat)
                        isOpen = false
                    },
                    onClose: { isOpen = false }
                )
                .frame(width: 320)
                .frame(maxHeight: .infinity)
                .background(Color.surface)
                .overlay(alignment: .trailing) {
                    Rectangle().fill(Color.hairline).frame(width: 1)
                }
                .softShadow(radius: 24, y: 0, opacity: 0.45)
                .transition(.move(edge: .leading))
            }
        }
        .animation(.smooth, value: isOpen)
        .onExitCommand { if isOpen { isOpen = false } }
    }
}
