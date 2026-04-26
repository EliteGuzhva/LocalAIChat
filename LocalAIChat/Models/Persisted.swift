import Foundation
import SwiftData

/// Role of a chat message sender.
enum MessageRole: String, Codable, CaseIterable {
    case user
    case assistant
    case system
}

/// A persisted conversation: an ordered list of messages plus the model that produced them.
@Model
final class Chat {
    @Attribute(.unique) var id: UUID
    var title: String
    var modelName: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \PersistedMessage.chat)
    var messages: [PersistedMessage] = []

    init(title: String = "New Chat", modelName: String, createdAt: Date = .now) {
        self.id = UUID()
        self.title = title
        self.modelName = modelName
        self.createdAt = createdAt
        self.updatedAt = createdAt
    }

    /// Messages in chronological order. SwiftData relationship arrays are unordered,
    /// so callers must sort by `createdAt` to render reliably.
    var orderedMessages: [PersistedMessage] {
        messages.sorted { $0.createdAt < $1.createdAt }
    }
}

@Model
final class PersistedMessage {
    @Attribute(.unique) var id: UUID
    var role: MessageRole
    var content: String
    var createdAt: Date
    var chat: Chat?

    /// Live media attachments for the current turn. Not persisted — security-scoped
    /// URLs from `fileImporter` don't survive across launches without bookmark data,
    /// and history doesn't need to replay attachments.
    @Transient var images: [URL] = []
    @Transient var videos: [URL] = []

    /// True while a streaming assistant turn is expected to begin inside a `<think>` block
    /// (chat template primed `<think>` implicitly). Drives the streaming-time fold in
    /// `ParsedAssistantContent.parse`. Cleared once generation completes.
    @Transient var expectsThinking: Bool = false

    init(role: MessageRole, content: String, createdAt: Date = .now) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.createdAt = createdAt
    }
}

extension PersistedMessage {
    static func user(
        _ content: String, images: [URL] = [], videos: [URL] = []
    ) -> PersistedMessage {
        let m = PersistedMessage(role: .user, content: content)
        m.images = images
        m.videos = videos
        return m
    }

    static func assistant(_ content: String) -> PersistedMessage {
        PersistedMessage(role: .assistant, content: content)
    }

    static func system(_ content: String) -> PersistedMessage {
        PersistedMessage(role: .system, content: content)
    }
}
