//
//  ChatView.swift
//  LocalAIChat
//

import AVFoundation
import AVKit
import SwiftData
import SwiftUI

/// Main chat interface. Sidebar = list of chats, detail = the active conversation.
struct ChatView: View {
    @Bindable private var vm: ChatViewModel
    @Environment(\.modelContext) private var modelContext

    @State private var sidebarSelection: Chat?

    init(viewModel: ChatViewModel) {
        self.vm = viewModel
    }

    var body: some View {
        NavigationSplitView {
            ChatListView(
                selection: $sidebarSelection,
                onNewChat: {
                    vm.newChat()
                    sidebarSelection = nil
                },
                onDelete: { chat in
                    if sidebarSelection?.id == chat.id { sidebarSelection = nil }
                    vm.deleteChat(chat)
                },
                onRename: { chat, newTitle in
                    vm.renameChat(chat, to: newTitle)
                }
            )
            .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } detail: {
            detailBody
        }
        .onChange(of: sidebarSelection) { _, newChat in
            vm.selectChat(newChat)
        }
        .task {
            vm.modelContext = modelContext
            vm.restoreLastChat()
            sidebarSelection = vm.currentChat
        }
    }

    @ViewBuilder
    private var detailBody: some View {
        VStack(spacing: 0) {
            LoadingBannerView(
                progress: vm.modelDownloadProgress,
                isLoadingModel: vm.isLoadingModel,
                isWarmingUp: isWarmingUp
            )

            if vm.currentChat == nil {
                ContentUnavailableView(
                    "Pick a chat or start a new one",
                    systemImage: "bubble.left.and.bubble.right",
                    description: Text("Type below to start a new conversation.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ConversationView(
                    messages: vm.messages,
                    chatID: vm.currentChat?.persistentModelID,
                    getSavedAnchor: { vm.scrollAnchor(for: $0) },
                    saveAnchor: { vm.saveScrollAnchor($0, for: $1) }
                )
                .id(vm.currentChat?.persistentModelID)
            }

            Divider()

            if !vm.mediaSelection.isEmpty {
                MediaPreviewsView(mediaSelection: vm.mediaSelection)
            }

            PromptField(
                prompt: $vm.prompt,
                sendButtonAction: vm.generate,
                mediaButtonAction: vm.selectedModel.isVisionModel
                    ? { vm.mediaSelection.isShowing = true } : nil
            )
            .padding()
        }
        .navigationTitle(vm.currentChat?.title ?? "Local AI Chat")
        .toolbar {
            ChatToolbarView(vm: vm)
        }
        .fileImporter(
            isPresented: $vm.mediaSelection.isShowing,
            allowedContentTypes: [.image, .movie],
            onCompletion: vm.addMedia
        )
    }

    private var isWarmingUp: Bool {
        guard !vm.isLoadingModel, vm.isGenerating else { return false }
        return vm.messages.last?.content.isEmpty == true
    }
}

#Preview {
    ChatView(viewModel: ChatViewModel(mlxService: MLXService()))
        .modelContainer(for: [Chat.self, PersistedMessage.self], inMemory: true)
}
