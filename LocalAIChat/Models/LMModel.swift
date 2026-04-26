//
//  LMModel.swift
//  MLXChatExample
//

import MLXLMCommon

/// Represents a language model configuration with its associated properties and type.
/// Can represent either a large language model (LLM) or a vision-language model (VLM).
struct LMModel {
    /// Name of the model
    let name: String

    /// Configuration settings for model initialization
    let configuration: ModelConfiguration

    /// Type of the model (language or vision-language)
    let type: ModelType

    /// How this model's thinking output can be disabled
    let thinkingControl: ThinkingControl

    init(
        name: String,
        configuration: ModelConfiguration,
        type: ModelType,
        thinkingControl: ThinkingControl = .none
    ) {
        self.name = name
        self.configuration = configuration
        self.type = type
        self.thinkingControl = thinkingControl
    }

    /// Defines the type of language model
    enum ModelType {
        /// Large language model (text-only)
        case llm
        /// Vision-language model (supports images and text)
        case vlm
    }

    /// Strategy for toggling chain-of-thought emission per model family.
    enum ThinkingControl {
        /// Pass `enable_thinking=false` as a chat-template kwarg (Qwen3+ canonical switch).
        case qwenTemplateFlag
        /// Prepend `detailed thinking off` as a system-prompt directive (NVIDIA Nemotron).
        case nemotronSystemDirective
        /// No native thinking mode — toggle is a no-op.
        case none
    }

    /// Whether the model supports a real thinking toggle (UI hint).
    var supportsThinkingToggle: Bool {
        thinkingControl != .none
    }
}

// MARK: - Helpers

extension LMModel {
    /// Display name with additional "(Vision)" suffix for vision models
    var displayName: String {
        if isVisionModel {
            "\(name) (Vision)"
        } else {
            name
        }
    }

    /// Whether the model is a large language model
    var isLanguageModel: Bool {
        type == .llm
    }

    /// Whether the model is a vision-language model
    var isVisionModel: Bool {
        type == .vlm
    }
}

extension LMModel: Identifiable, Hashable {
    var id: String {
        name
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(name)
    }
}
