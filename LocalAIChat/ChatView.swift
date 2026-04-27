//
//  ChatView.swift
//  LocalAIChat
//

import AVFoundation
import AVKit
import SwiftData
import SwiftUI

/// Fully custom shell — top bar + conversation canvas + floating drawer + bottom
/// prompt. No NavigationSplitView, no system toolbar, no Apple chrome anywhere
/// inside the window. Modals overlay at root level.
struct ChatView: View {
    @Bindable private var vm: ChatViewModel
    @Environment(\.modelContext) private var modelContext

    @State private var sidebarSelection: Chat?
    @State private var isDrawerOpen = false
    @State private var renamingChat: Chat?
    @State private var showError = false
    @State private var downloadedNames: Set<String> = []

    init(viewModel: ChatViewModel) {
        self.vm = viewModel
    }

    var body: some View {
        ZStack {
            Color.bg.ignoresSafeArea()
            AmbientBackground(isActive: vm.isGenerating || vm.isLoadingModel)

            VStack(spacing: 0) {
                TopBar(
                    vm: vm,
                    isDrawerOpen: $isDrawerOpen,
                    downloadedNames: downloadedNames,
                    onErrorTap: { showError = true }
                )
                .zIndex(10)  // Keeps the model dropdown's overlay above the conversation.

                LoadingBannerView(
                    progress: vm.modelDownloadProgress,
                    isLoadingModel: vm.isLoadingModel,
                    isWarmingUp: isWarmingUp
                )

                if vm.currentChat == nil {
                    EmptyConversation(onNewChat: { vm.newChat() })
                } else {
                    ConversationView(
                        messages: vm.messages,
                        chatID: vm.currentChat?.persistentModelID,
                        isGenerating: vm.isGenerating,
                        tokensPerSecond: vm.tokensPerSecond,
                        getSavedAnchor: { vm.scrollAnchor(for: $0) },
                        saveAnchor: { vm.saveScrollAnchor($0, for: $1) }
                    )
                    .id(vm.currentChat?.persistentModelID)
                }

                if !vm.mediaSelection.isEmpty {
                    MediaPreviewsView(mediaSelection: vm.mediaSelection)
                }

                PromptField(
                    prompt: $vm.prompt,
                    sendButtonAction: vm.generate,
                    mediaButtonAction: vm.selectedModel.isVisionModel
                        ? { vm.mediaSelection.isShowing = true } : nil
                )
                .padding(.horizontal, Spacing.md)
                .padding(.bottom, Spacing.md)
                .padding(.top, Spacing.sm)
            }

            SidebarDrawer(
                isOpen: $isDrawerOpen,
                selection: $sidebarSelection,
                onNewChat: {
                    vm.newChat()
                    sidebarSelection = nil
                },
                onDelete: { chat in
                    if sidebarSelection?.id == chat.id { sidebarSelection = nil }
                    vm.deleteChat(chat)
                },
                onRename: { chat in renamingChat = chat }
            )

            if showError, let error = vm.errorMessage {
                CustomModal(isPresented: $showError, title: "Error") {
                    VStack(alignment: .trailing, spacing: Spacing.md) {
                        Text(error)
                            .font(.body)
                            .foregroundStyle(.ink)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        HStack {
                            Spacer()
                            CustomButton(title: "Dismiss", role: .cancel) {
                                showError = false
                            }
                        }
                    }
                }
            }
            if let chat = renamingChat {
                RenameModal(
                    chat: chat,
                    isPresented: Binding(
                        get: { true },
                        set: { if !$0 { renamingChat = nil } }),
                    onSave: { newTitle in vm.renameChat(chat, to: newTitle) }
                )
            }
        }
        .onChange(of: sidebarSelection) { _, newChat in
            vm.selectChat(newChat)
        }
        .task {
            vm.modelContext = modelContext
            vm.restoreLastChat()
            sidebarSelection = vm.currentChat
            downloadedNames = MLXService.downloadedModelNames()
        }
        .onChange(of: vm.selectedModel) { _, _ in
            downloadedNames = MLXService.downloadedModelNames()
        }
        .fileImporter(
            isPresented: $vm.mediaSelection.isShowing,
            allowedContentTypes: [.image, .movie],
            onCompletion: vm.addMedia
        )
        .hapticSuccess(trigger: vm.currentChat?.persistentModelID)
        .background {
            Button("Toggle drawer") { isDrawerOpen.toggle() }
                .keyboardShortcut("b", modifiers: [.command])
                .opacity(0)
                .frame(width: 0, height: 0)
        }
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
