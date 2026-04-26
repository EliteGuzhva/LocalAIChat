//
//  ChatViewModel.swift
//  LocalAIChat
//

import Foundation
import MLXLMCommon
import SwiftData
import UniformTypeIdentifiers

private enum DefaultsKey {
    static let lastModelName = "lastModelName"
    static let isThinkingEnabled = "isThinkingEnabled"
    static let lastChatID = "lastChatID"
}

/// ViewModel that manages the chat interface and coordinates with MLXService for text generation.
/// Holds a reference to the currently-selected `Chat` (SwiftData) — messages live on the chat.
@Observable
@MainActor
class ChatViewModel {
    private let mlxService: MLXService

    /// SwiftData context, injected from the View layer once `.onAppear` fires.
    /// All persistence operations require this to be set.
    var modelContext: SwiftData.ModelContext?

    /// In-memory per-chat scroll memory: maps a chat's persistent id to the message id
    /// that was at the bottom edge of the viewport when the user last left the chat.
    /// Lives only for the lifetime of the process — by design, not persisted.
    /// `@ObservationIgnored` keeps reads/writes from triggering observer churn on the VM.
    @ObservationIgnored
    private var scrollMemo: [PersistentIdentifier: UUID] = [:]

    func scrollAnchor(for chatID: PersistentIdentifier?) -> UUID? {
        guard let chatID else { return nil }
        return scrollMemo[chatID]
    }

    func saveScrollAnchor(_ id: UUID?, for chatID: PersistentIdentifier?) {
        guard let chatID else { return }
        if let id {
            scrollMemo[chatID] = id
        } else {
            scrollMemo.removeValue(forKey: chatID)
        }
    }

    init(mlxService: MLXService) {
        self.mlxService = mlxService

        let defaults = UserDefaults.standard
        let savedName = defaults.string(forKey: DefaultsKey.lastModelName)
        self.selectedModel = MLXService.availableModels.first(where: { $0.name == savedName })
            ?? MLXService.availableModels.first!

        if let saved = defaults.object(forKey: DefaultsKey.isThinkingEnabled) as? Bool {
            self.isThinkingEnabled = saved
        } else {
            self.isThinkingEnabled = true
        }
    }

    /// Current user input text
    var prompt: String = ""

    /// The conversation currently shown in the detail pane. `nil` = empty state /
    /// "new chat in the wings" — the next `generate()` call will materialize a fresh `Chat`.
    var currentChat: Chat?

    /// Chronologically-ordered messages for the current chat (or empty when no chat is selected).
    var messages: [PersistedMessage] {
        currentChat?.orderedMessages ?? []
    }

    /// Currently selected language model for generation. Persists to UserDefaults.
    var selectedModel: LMModel {
        didSet {
            UserDefaults.standard.set(selectedModel.name, forKey: DefaultsKey.lastModelName)
        }
    }

    /// Whether the model should produce visible chain-of-thought (`<think>` blocks).
    /// Persists to UserDefaults.
    var isThinkingEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isThinkingEnabled, forKey: DefaultsKey.isThinkingEnabled)
        }
    }

    /// Manages image and video attachments for the current message
    var mediaSelection = MediaSelection()

    /// Indicates if text generation is in progress
    var isGenerating = false

    /// Current generation task, used for cancellation
    private var generateTask: Task<Void, any Error>?

    /// Stores performance metrics from the current generation
    private var generateCompletionInfo: GenerateCompletionInfo?

    /// Current generation speed in tokens per second
    var tokensPerSecond: Double {
        generateCompletionInfo?.tokensPerSecond ?? 0
    }

    /// Progress of the current model download, if any
    var modelDownloadProgress: Progress? {
        mlxService.modelDownloadProgress
    }

    /// Whether a model load (download or cached) is in flight
    var isLoadingModel: Bool {
        mlxService.isLoadingModel
    }

    /// Most recent error message, if any
    var errorMessage: String?

    // MARK: - Chat lifecycle

    func selectChat(_ chat: Chat?) {
        currentChat = chat
        UserDefaults.standard.set(chat?.id.uuidString, forKey: DefaultsKey.lastChatID)
        clear(.prompt)
        clear(.meta)
        errorMessage = nil
    }

    /// Clear the current chat selection. The next `generate()` call materializes a new `Chat`.
    func newChat() {
        currentChat = nil
        UserDefaults.standard.removeObject(forKey: DefaultsKey.lastChatID)
        clear(.prompt)
        clear(.meta)
        errorMessage = nil
    }

    func deleteChat(_ chat: Chat) {
        guard let modelContext else { return }
        let isCurrent = currentChat?.id == chat.id
        modelContext.delete(chat)
        try? modelContext.save()
        if isCurrent { newChat() }
    }

    func renameChat(_ chat: Chat, to newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        chat.title = trimmed
        try? modelContext?.save()
    }

    /// Restore a previously-opened chat, if any, from UserDefaults.
    func restoreLastChat() {
        guard currentChat == nil,
            let modelContext,
            let raw = UserDefaults.standard.string(forKey: DefaultsKey.lastChatID),
            let uuid = UUID(uuidString: raw)
        else { return }

        let descriptor = FetchDescriptor<Chat>(predicate: #Predicate { $0.id == uuid })
        if let chat = try? modelContext.fetch(descriptor).first {
            currentChat = chat
        }
    }

    // MARK: - Generation

    /// Generates response for the current prompt and media attachments
    func generate() async {
        guard let modelContext else {
            errorMessage = "Storage not ready."
            return
        }

        // Cancel any existing generation task
        if let existingTask = generateTask {
            existingTask.cancel()
            generateTask = nil
        }

        // Capture the prompt before we clear it.
        let userPrompt = prompt
        let pendingImages = mediaSelection.images
        let pendingVideos = mediaSelection.videos

        guard !userPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }

        isGenerating = true

        // Materialize a chat on demand for the very first message of a new conversation.
        if currentChat == nil {
            let chat = Chat(title: "New Chat", modelName: selectedModel.name)
            chat.messages.append(.system("You are a helpful assistant!"))
            modelContext.insert(chat)
            currentChat = chat
            UserDefaults.standard.set(chat.id.uuidString, forKey: DefaultsKey.lastChatID)
        }
        guard let chat = currentChat else {
            isGenerating = false
            return
        }

        // Auto-derive a title from the first user message if still default.
        if chat.title == "New Chat" || chat.title.isEmpty {
            let derived = String(userPrompt.prefix(40))
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !derived.isEmpty { chat.title = derived }
        }

        // Append user message + empty assistant message to the chat's history.
        let userMessage = PersistedMessage.user(
            userPrompt, images: pendingImages, videos: pendingVideos)
        chat.messages.append(userMessage)

        let assistantMessage = PersistedMessage.assistant("")
        // Streaming-fold hint: when the model has a thinking toggle and it's on, the chat
        // template primes `<think>` implicitly so the stream starts mid-thinking with no
        // opening tag — fold tag-less content as in-progress thoughts in the UI.
        assistantMessage.expectsThinking =
            selectedModel.supportsThinkingToggle && isThinkingEnabled
        chat.messages.append(assistantMessage)

        chat.updatedAt = .now

        // Snapshot the message list for the model — must include the messages we just appended.
        let messagesForModel = chat.orderedMessages

        clear(.prompt)

        generateTask = Task {
            // Process generation chunks and update UI
            for await generation in try await mlxService.generate(
                messages: messagesForModel,
                model: selectedModel,
                thinkingEnabled: isThinkingEnabled)
            {
                switch generation {
                case .chunk(let chunk):
                    assistantMessage.content += chunk
                case .info(let info):
                    generateCompletionInfo = info
                case .toolCall:
                    break
                }
            }
        }

        do {
            // Handle task completion and cancellation
            try await withTaskCancellationHandler {
                try await generateTask?.value
            } onCancel: {
                Task { @MainActor in
                    generateTask?.cancel()
                    assistantMessage.content += "\n[Cancelled]"
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        // Clear the streaming-fold hint so a message that never emitted `</think>` doesn't
        // permanently hide its content as plain text.
        assistantMessage.expectsThinking = false
        chat.updatedAt = .now
        try? modelContext.save()

        isGenerating = false
        generateTask = nil
    }

    /// Processes and adds media attachments to the current message
    func addMedia(_ result: Result<URL, any Error>) {
        do {
            let url = try result.get()

            // Determine media type and add to appropriate collection
            if let mediaType = UTType(filenameExtension: url.pathExtension) {
                if mediaType.conforms(to: .image) {
                    mediaSelection.images = [url]
                } else if mediaType.conforms(to: .movie) {
                    mediaSelection.videos = [url]
                }
            }
        } catch {
            errorMessage = "Failed to load media item.\n\nError: \(error)"
        }
    }

    /// Clears various aspects of the chat state based on provided options
    func clear(_ options: ClearOption) {
        if options.contains(.prompt) {
            prompt = ""
            mediaSelection = .init()
        }

        if options.contains(.chat) {
            generateTask?.cancel()
            // "Clearing the chat" used to wipe the in-memory message array; with persistence
            // the equivalent is "deselect" — the user explicitly deletes via the sidebar.
            newChat()
        }

        if options.contains(.meta) {
            generateCompletionInfo = nil
        }

        errorMessage = nil
    }
}

/// Manages the state of media attachments in the chat
@Observable
class MediaSelection {
    /// Controls visibility of media selection UI
    var isShowing = false

    /// Currently selected image URLs
    var images: [URL] = [] {
        didSet {
            didSetURLs(oldValue, images)
        }
    }

    /// Currently selected video URLs
    var videos: [URL] = [] {
        didSet {
            didSetURLs(oldValue, videos)
        }
    }

    /// Whether any media is currently selected
    var isEmpty: Bool {
        images.isEmpty && videos.isEmpty
    }

    private func didSetURLs(_ old: [URL], _ new: [URL]) {
        // the urls we get from fileImporter require SSB calls to access
        new.filter { !old.contains($0) }.forEach { _ = $0.startAccessingSecurityScopedResource() }
        old.filter { !new.contains($0) }.forEach { $0.stopAccessingSecurityScopedResource() }
    }
}

/// Options for clearing different aspects of the chat state
struct ClearOption: RawRepresentable, OptionSet {
    let rawValue: Int

    /// Clears current prompt and media selection
    static let prompt = ClearOption(rawValue: 1 << 0)
    /// Deselects the current chat (does not delete it).
    static let chat = ClearOption(rawValue: 1 << 1)
    /// Clears generation metadata
    static let meta = ClearOption(rawValue: 1 << 2)
}
