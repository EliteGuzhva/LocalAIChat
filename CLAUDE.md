# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build / run

The Xcode project is **xcodegen-managed** — `project.yml` is the source of truth, `LocalAIChat.xcodeproj/` is regenerated from it.

```bash
# Regenerate the .xcodeproj after editing project.yml or adding/renaming/deleting files.
# Sources are globbed (target.sources: LocalAIChat), so new files in any subdirectory are
# auto-picked up — but you must regenerate before they show up in Xcode/xcodebuild.
xcodegen generate

# Build for macOS (no signing needed — entitlements use ad-hoc signing).
xcodebuild -scheme LocalAIChat -destination 'platform=macOS,arch=arm64' CODE_SIGNING_ALLOWED=NO build

# Build for iOS Simulator.
xcodebuild -scheme LocalAIChat -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO build
```

There is no test target. There is no linter beyond `swiftc` warnings.

Deployment floor: **macOS 15.0 / iOS 18.0** — features that require iOS 17+/macOS 14+ APIs (e.g. `.scrollPosition(id:)`, `@Observable`, SwiftData) are fair game.

## Architecture

**MVVM + SwiftData**, single shared `ChatViewModel` injected at the app root.

```
LocalAIChatApp ── @State ChatViewModel ──┐
       │                                 │
       ▼                                 ▼
 .modelContainer(for:)             ChatView (NavigationSplitView)
 [Chat, PersistedMessage]          │  ├── ChatListView (sidebar, @Query Chat)
                                   │  └── ConversationView (detail, .id(chatID))
                                   │       └── MessageView → ThinkingBlockView
                                   └── ChatToolbarView (model picker, thinking toggle)
```

### Single source of truth
- **`ChatViewModel`** (`@MainActor`, `@Observable`) owns: current chat selection, prompt, generation task, model selection, thinking-toggle, in-memory per-chat scroll memo. It receives the `SwiftData.ModelContext` via `.task` from `ChatView` (not via init — the context lives on the View tree).
- All persisted state lives in **`Chat`** + **`PersistedMessage`** (`Models/Persisted.swift`). UI scalars (last model, thinking toggle, last chat id) live in `UserDefaults` — single scalars don't earn a SwiftData row.

### MLX integration (`Services/MLXService.swift`)
- `availableModels` is a hard-coded list of `LMModel` (name + `MLXLMCommon.ModelConfiguration` + `.llm`/`.vlm` + `ThinkingControl` strategy).
- Models are loaded via `LLMModelFactory`/`VLMModelFactory` from `mlx-swift-lm`, downloaded from HuggingFace Hub via `swift-huggingface`'s `#hubDownloader()` macro, and cached in an `NSCache<NSString, ModelContainer>` keyed by `LMModel.name`.
- **HF cache discovery** must go through `CacheLocationProvider.environment.resolve()` — on sandboxed macOS the actual path is `~/Library/Containers/{bundle}/Data/Library/Caches/huggingface/hub/`, NOT `~/Downloads/huggingface/`. `Support/HubApi+default.swift` is dead code from the upstream example; do not use it for path probing. A model is considered downloaded only when `models--{org}--{repo}/snapshots/<rev>/` is non-empty (the lock/blobs scaffolding is created up-front and would yield false positives).
- **Thinking-mode toggle** is per-model-family via `LMModel.ThinkingControl`:
  - `.qwenTemplateFlag` — passes `enable_thinking=false` as a chat-template kwarg via `UserInput.additionalContext` (Qwen3+ canonical switch).
  - `.nemotronSystemDirective` — prepends `detailed thinking off` as a system-prompt directive.
  - `.none` — UI toggle is disabled.
  Strategy is applied in `applyThinkingControl(...)` to a `PreparedMessage` snapshot, never mutating the live `PersistedMessage`.

### SwiftData gotchas
- `Chat.messages` is an unordered `@Relationship`. **Always read `chat.orderedMessages`** (sorts by `createdAt`) — the raw array order is undefined.
- `PersistedMessage` has three `@Transient` fields (`images`, `videos`, `expectsThinking`) that exist for the duration of a generation turn and are never written to disk. Security-scoped URLs from `fileImporter` can't survive a launch without bookmark data, and chat history doesn't replay attachments.
- `expectsThinking` is set true when the chat template implicitly primes `<think>` (Qwen with thinking toggle on) so `ParsedAssistantContent.parse` can fold tag-less content as in-progress thoughts. Cleared at end-of-generation so a never-closed `</think>` doesn't permanently hide content.

### Streaming flow (`ChatViewModel.generate()`)
1. Materialize a `Chat` if `currentChat == nil`.
2. Append user `PersistedMessage` + empty assistant `PersistedMessage` to `chat.messages`.
3. Snapshot `chat.orderedMessages` for the model — must include the just-appended turn.
4. Stream chunks into `assistantMessage.content` (SwiftUI auto-observes via `@Model`).
5. `try? modelContext.save()` once at end-of-generation (not per chunk).

### Scroll position
- `ConversationView` is tagged with `.id(vm.currentChat?.persistentModelID)` in `ChatView` so each chat gets a fresh view instance — `onAppear`/`onDisappear` cleanly bracket the per-chat lifecycle.
- Anchor memory is in `ChatViewModel.scrollMemo: [PersistentIdentifier: UUID]`, marked `@ObservationIgnored` so reads/writes don't churn observers. Process-lifetime only, not persisted.
- `.scrollPosition(id: $scrolledID, anchor: .bottom)` does double duty: read direction reports the message at the bottom edge (saved continuously into the memo), write direction restores from the memo on appear.

## Adding files

1. Create the file in the appropriate `LocalAIChat/{Models,Services,ViewModels,Views,Views/Toolbar,Support}/` subdirectory.
2. Run `xcodegen generate` from the repo root.
3. Build to verify.

The xcodegen sources entry globs the whole `LocalAIChat/` directory — there is no enumeration to update.
