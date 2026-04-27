//
//  TopBar.swift
//  LocalAIChat
//
//  Hand-built top bar that replaces the macOS toolbar. Reserves space for
//  traffic lights on macOS, hosts drawer toggle / title / dropdown / info /
//  thinking switch / error glyph.
//

import SwiftUI

struct TopBar: View {
    @Bindable var vm: ChatViewModel
    @Binding var isDrawerOpen: Bool
    let downloadedNames: Set<String>
    let onErrorTap: () -> Void

    var body: some View {
        HStack(spacing: Spacing.sm) {
            #if os(macOS)
            // Reserve space for traffic lights.
            Color.clear.frame(width: 70)
            #endif

            IconButton(
                systemName: "sidebar.left",
                action: { isDrawerOpen.toggle() },
                isActive: isDrawerOpen
            )
            .help("Toggle sidebar (\u{2318}B)")

            // Current chat title — drag region by virtue of being non-interactive on macOS.
            Text(vm.currentChat?.title ?? "Local AI Chat")
                .font(.display)
                .foregroundStyle(.ink)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, Spacing.sm)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 6) {
                Image(systemName: "brain")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(vm.isThinkingEnabled ? .neon : .inkMuted)
                    .breathe(active: vm.isThinkingEnabled && vm.selectedModel.supportsThinkingToggle)
                ToggleSwitch(
                    isOn: $vm.isThinkingEnabled,
                    isEnabled: vm.selectedModel.supportsThinkingToggle
                )
            }
            .help(thinkingHelp)
            .hapticSelection(trigger: vm.isThinkingEnabled)

            GenerationInfoView(
                tokensPerSecond: vm.tokensPerSecond,
                isActive: vm.isGenerating
            )

            Dropdown(
                selection: $vm.selectedModel,
                options: MLXService.availableModels,
                label: { $0.displayName },
                trailing: { downloadedNames.contains($0.name) ? "\u{25CF}" : nil },
                trailingColor: .stateOK
            )
            .hapticSelection(trigger: vm.selectedModel)
            .celebrate(on: vm.selectedModel)

            if vm.errorMessage != nil {
                IconButton(
                    systemName: "exclamationmark.triangle.fill",
                    action: onErrorTap,
                    iconColor: .stateError,
                    glowColor: .stateError,
                    isActive: true,
                    isPulsing: true,
                    symbolEffect: .wiggle
                )
                .hapticImpact(trigger: vm.errorMessage)
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .frame(height: 52)
        .background(Color.surface)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.hairline).frame(height: 1)
        }
    }

    private var thinkingHelp: String {
        guard vm.selectedModel.supportsThinkingToggle else {
            return "This model has no thinking mode to toggle."
        }
        return vm.isThinkingEnabled ? "Thinking mode on" : "Thinking mode off"
    }
}
