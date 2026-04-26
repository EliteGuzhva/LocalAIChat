//
//  MLXService.swift
//  MLXChatExample
//

import Foundation
import HuggingFace
import MLX
import MLXHuggingFace
import MLXLLM
import MLXLMCommon
import MLXVLM
import Tokenizers

/// A service class that manages machine learning models for text and vision-language tasks.
/// This class handles model loading, caching, and text generation using various LLM and VLM models.
@Observable
class MLXService {
    /// List of available models that can be used for generation.
    /// Includes both language models (LLM) and vision-language models (VLM).
    static let availableModels: [LMModel] = [
        LMModel(
            name: "qwen3.5:4b",
            configuration: ModelConfiguration(id: "mlx-community/Qwen3.5-4B-MLX-4bit"),
            type: .llm,
            thinkingControl: .qwenTemplateFlag),
        LMModel(
            name: "qwen3.5:9b",
            configuration: ModelConfiguration(id: "mlx-community/Qwen3.5-9B-MLX-4bit"),
            type: .llm,
            thinkingControl: .qwenTemplateFlag),
        LMModel(
            name: "gemma4:E4B",
            configuration: LLMRegistry.gemma4_e4b_it_4bit,
            type: .llm,
            thinkingControl: .none),
        LMModel(
            name: "nemotron3-nano:4b",
            configuration: ModelConfiguration(id: "mlx-community/NVIDIA-Nemotron-3-Nano-4B-4bit"),
            type: .llm,
            thinkingControl: .nemotronSystemDirective),
    ]

    /// Cache to store loaded model containers to avoid reloading.
    private let modelCache = NSCache<NSString, ModelContainer>()

    /// Returns names of `availableModels` whose files appear to be fully present in the HF
    /// hub cache. Uses `CacheLocationProvider.environment` so we land on the same path the
    /// downloader actually writes to (e.g. sandboxed macOS → `Library/Caches/huggingface/hub`).
    /// A model is considered downloaded when its `snapshots/<revision>/` subdir is non-empty
    /// — the lock/blobs/snapshots scaffolding is created up-front, but snapshot symlinks only
    /// appear after files resolve.
    static func downloadedModelNames() -> Set<String> {
        guard let hubBase = CacheLocationProvider.environment.resolve() else { return [] }

        var found = Set<String>()
        for model in availableModels {
            let hubID = model.configuration.name
            let dirName = "models--\(hubID.replacingOccurrences(of: "/", with: "--"))"
            let modelDir = hubBase.appendingPathComponent(dirName)
            if isModelPopulated(at: modelDir) { found.insert(model.name) }
        }
        return found
    }

    private static func isModelPopulated(at modelDir: URL) -> Bool {
        let snapshots = modelDir.appendingPathComponent("snapshots")
        guard
            let revisions = try? FileManager.default.contentsOfDirectory(
                at: snapshots, includingPropertiesForKeys: nil)
        else { return false }
        for revision in revisions {
            if let entries = try? FileManager.default.contentsOfDirectory(
                at: revision, includingPropertiesForKeys: nil), !entries.isEmpty
            {
                return true
            }
        }
        return false
    }

    /// Tracks the current model download progress.
    /// Access this property to monitor model download status.
    @MainActor
    private(set) var modelDownloadProgress: Progress?

    /// Whether a model load is in flight (covers both fresh downloads and cached loads).
    @MainActor
    private(set) var isLoadingModel: Bool = false

    /// Loads a model from the hub or retrieves it from cache.
    /// - Parameter model: The model configuration to load
    /// - Returns: A ModelContainer instance containing the loaded model
    /// - Throws: Errors that might occur during model loading
    private func load(model: LMModel) async throws -> ModelContainer {
        // Set GPU memory limit to prevent out of memory issues
        Memory.cacheLimit = 20 * 1024 * 1024

        // Return cached model if available to avoid reloading
        if let container = modelCache.object(forKey: model.name as NSString) {
            return container
        }

        // Reset stale progress from any prior load and mark loading active
        await MainActor.run {
            self.modelDownloadProgress = nil
            self.isLoadingModel = true
        }

        do {
            // Select appropriate factory based on model type
            let factory: ModelFactory =
                switch model.type {
                case .llm:
                    LLMModelFactory.shared
                case .vlm:
                    VLMModelFactory.shared
                }

            let downloader = #hubDownloader()
            let loader = #huggingFaceTokenizerLoader()

            // Load model and track download progress
            let container = try await factory.loadContainer(
                from: downloader,
                using: loader,
                configuration: model.configuration
            ) { progress in
                Task { @MainActor in
                    self.modelDownloadProgress = progress
                }
            }

            // Cache the loaded model for future use
            modelCache.setObject(container, forKey: model.name as NSString)

            await MainActor.run {
                self.isLoadingModel = false
                self.modelDownloadProgress = nil
            }
            return container
        } catch {
            await MainActor.run {
                self.isLoadingModel = false
                self.modelDownloadProgress = nil
            }
            throw error
        }
    }

    /// Generates text based on the provided messages using the specified model.
    /// - Parameters:
    ///   - messages: Array of chat messages including user, assistant, and system messages
    ///   - model: The language model to use for generation
    ///   - thinkingEnabled: When false, appends Qwen's `/no_think` soft switch to the latest user turn
    /// - Returns: An AsyncStream of generated text tokens
    /// - Throws: Errors that might occur during generation
    func generate(
        messages: [PersistedMessage],
        model: LMModel,
        thinkingEnabled: Bool = true
    ) async throws -> AsyncStream<Generation> {
        // Load or retrieve model from cache
        let modelContainer = try await load(model: model)

        // Apply per-model thinking-mode strategy to the message list and template context.
        let (preparedMessages, additionalContext) = applyThinkingControl(
            to: messages, model: model, thinkingEnabled: thinkingEnabled)

        // Map app-specific Message type to MLXLMCommon.Chat.Message for model input
        let chat = preparedMessages.map { message in
            let role: MLXLMCommon.Chat.Message.Role =
                switch message.role {
                case .assistant:
                    .assistant
                case .user:
                    .user
                case .system:
                    .system
                }

            // Process any attached media for VLM models
            let images: [UserInput.Image] = message.images.map { imageURL in .url(imageURL) }
            let videos: [UserInput.Video] = message.videos.map { videoURL in .url(videoURL) }

            return MLXLMCommon.Chat.Message(
                role: role, content: message.content, images: images, videos: videos)
        }

        // Prepare input for model processing
        let userInput = UserInput(
            chat: chat,
            processing: .init(resize: .init(width: 1024, height: 1024)),
            additionalContext: additionalContext.isEmpty ? nil : additionalContext)

        // Generate response using the model
        return try await modelContainer.perform { (context: ModelContext) in
            let lmInput = try await context.processor.prepare(input: userInput)
            // Set temperature for response randomness (0.7 provides good balance)
            let parameters = GenerateParameters(temperature: 0.7)

            return try MLXLMCommon.generate(
                input: lmInput, parameters: parameters, context: context)
        }
    }

    /// Snapshot of a chat message used to apply per-turn rewrites without mutating the
    /// live `PersistedMessage` objects.
    private struct PreparedMessage {
        let role: MessageRole
        let content: String
        let images: [URL]
        let videos: [URL]

        init(_ message: PersistedMessage) {
            self.role = message.role
            self.content = message.content
            self.images = message.images
            self.videos = message.videos
        }

        init(role: MessageRole, content: String, images: [URL] = [], videos: [URL] = []) {
            self.role = role
            self.content = content
            self.images = images
            self.videos = videos
        }
    }

    /// Applies the model's thinking-control strategy. Returns the prepared message list and
    /// any chat-template kwargs that should be passed alongside (Qwen's canonical switch).
    /// Inputs are not mutated.
    private func applyThinkingControl(
        to messages: [PersistedMessage],
        model: LMModel,
        thinkingEnabled: Bool
    ) -> (messages: [PreparedMessage], additionalContext: [String: any Sendable]) {
        var prepared = messages.map(PreparedMessage.init)
        var context: [String: any Sendable] = [:]
        guard !thinkingEnabled else { return (prepared, context) }

        switch model.thinkingControl {
        case .qwenTemplateFlag:
            // Canonical Qwen3+ switch: the chat template's Jinja branch on `enable_thinking`
            // emits an empty `<think></think>` block when this is false.
            context["enable_thinking"] = false

        case .nemotronSystemDirective:
            let directive = "detailed thinking off"
            if let firstSystem = prepared.firstIndex(where: { $0.role == .system }) {
                let original = prepared[firstSystem]
                let newContent = original.content.isEmpty
                    ? directive
                    : "\(directive)\n\n\(original.content)"
                prepared[firstSystem] = PreparedMessage(
                    role: .system, content: newContent)
            } else {
                prepared.insert(PreparedMessage(role: .system, content: directive), at: 0)
            }

        case .none:
            break
        }

        return (prepared, context)
    }
}
