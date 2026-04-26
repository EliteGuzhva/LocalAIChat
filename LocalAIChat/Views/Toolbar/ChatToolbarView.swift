//
//  ChatToolbarView.swift
//  LocalAIChat
//

import SwiftUI

/// Toolbar view for the chat interface that displays error messages, download progress,
/// generation statistics, and model selection controls.
struct ChatToolbarView: View {
    @Bindable var vm: ChatViewModel

    @State private var downloadedNames: Set<String> = []

    var body: some View {
        if let errorMessage = vm.errorMessage {
            ErrorView(errorMessage: errorMessage)
        }

        Button {
            vm.clear([.chat, .meta])
        } label: {
            GenerationInfoView(tokensPerSecond: vm.tokensPerSecond)
        }
        .help("Start a new chat")

        Picker("Model", selection: $vm.selectedModel) {
            ForEach(MLXService.availableModels) { model in
                Text(
                    downloadedNames.contains(model.name)
                        ? "\(model.displayName)  ✓"
                        : model.displayName
                )
                .tag(model)
            }
        }
        .task { refreshDownloaded() }
        .onChange(of: vm.selectedModel) { _, _ in refreshDownloaded() }

        Toggle(isOn: $vm.isThinkingEnabled) {
            Label("Thinking", systemImage: "brain")
        }
        .toggleStyle(.button)
        .disabled(!vm.selectedModel.supportsThinkingToggle)
        .help(thinkingHelp)
    }

    private func refreshDownloaded() {
        downloadedNames = MLXService.downloadedModelNames()
    }

    private var thinkingHelp: String {
        guard vm.selectedModel.supportsThinkingToggle else {
            return "This model has no thinking mode to toggle."
        }
        return vm.isThinkingEnabled ? "Thinking mode on" : "Thinking mode off"
    }
}
