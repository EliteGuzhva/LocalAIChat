import SwiftData
import SwiftUI

@main
struct LocalAIChatApp: App {
    @State private var viewModel = ChatViewModel(mlxService: MLXService())

    var body: some Scene {
        WindowGroup {
            ChatView(viewModel: viewModel)
                .frame(minWidth: 720, minHeight: 540)
        }
        .modelContainer(for: [Chat.self, PersistedMessage.self])
        #if os(macOS)
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unifiedCompact(showsTitle: false))
        #endif
    }
}
