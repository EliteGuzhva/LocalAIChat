import SwiftData
import SwiftUI

@main
struct LocalAIChatApp: App {
    @State private var viewModel = ChatViewModel(mlxService: MLXService())

    var body: some Scene {
        WindowGroup {
            ChatView(viewModel: viewModel)
        }
        .modelContainer(for: [Chat.self, PersistedMessage.self])
    }
}
