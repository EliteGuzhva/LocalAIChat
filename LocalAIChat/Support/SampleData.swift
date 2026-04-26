//
//  SampleData.swift
//  LocalAIChat
//

@MainActor
struct SampleData {
    static let conversation: [PersistedMessage] = [
        .system("You are a helpful assistant specializing in SwiftUI development."),
        .user("I need help building a weather app in SwiftUI. Where should I start?"),
        .assistant(
            "I'll help you create a weather app! Let's break it down into steps. First, we'll need to design the main view to display current weather conditions. Would you like to start with that?"
        ),
        .user("Yes, that sounds good. What components should I use for the main view?"),
        .assistant(
            "For the main weather view, I recommend using a VStack as the container."
        ),
    ]
}
