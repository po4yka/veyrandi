---
name: foundation-models
description: Apple's on-device Foundation Models framework in Veyrandi, with LanguageModelSession, guided generation, tools, availability, and limits. Use when code calls the Apple on-device model. Private Cloud Compute and third-party providers follow the project note in the skill.
last_verified: 2026-07-16
review_by: 2027-06-22
os_version: iOS 27 / macOS 27
---

# Foundation Models

> **Veyrandi override.** The on-device model is the default. `docs/ai/foundation-models.md` and feature F-160 own model selection.
> Private Cloud Compute is allowed only under F-188 with F-076 consent. Third-party models are allowed only under `docs/ai/byok-providers.md`, also with F-076 consent.
> A local failure never moves a request off the device.
> A session transcript holds private financial text. Do not attach it to a feedback report without a review under `../ios-privacy/SKILL.md`.
> The utilities package (`utilities-package.md`) is not a Veyrandi dependency. Adding it needs owner approval and a full revision pin, never a branch.
> The snippets have comments. Remove each comment when you copy a snippet into Swift code (`docs/adr/0001-no-code-comments.md`).
> Veyrandi targets iOS 27.0 and macOS 26.0: write no iOS gate for iOS 27.0 or earlier APIs, and gate macOS 26.4 and macOS 27 APIs in code that builds for the Mac.

Integrate Apple's on-device LLM into your apps for privacy-preserving AI features. Companion references: **safety-and-guardrails.md** (model limits, prompt design, the four-layer safety stack), **models-and-agents.md** (Private Cloud Compute, `LanguageModel` protocol, vision input, `DynamicProfile` agentic sessions — the iOS 27 wave), and **utilities-package.md** (Apple's open-source utilities package: OpenAI-compatible endpoints, just-in-time Skills, history compression).

## When This Skill Activates

- User wants AI text generation features
- User needs structured data from natural language
- User asks about prompting or LLM integration
- User wants to implement AI assistants or agentic features (tool loops, multi-profile sessions)
- User needs content summarization or extraction
- User asks about Private Cloud Compute, guardrails, or model safety

## Model Fit — Check Before Building

The on-device model is ~3B parameters (2-bit quantized): built for **summarization, extraction, classification, tagging, revision, short chat** — not math, code generation, facts, or world knowledge (WWDC25 248). For capability boundaries, prompt-design rules, and the safety stack, read `safety-and-guardrails.md` first. For anything bigger, `PrivateCloudComputeLanguageModel` (32k context, reasoning) and third-party backends are in `models-and-agents.md`.

## Quick Start

### 1. Check Availability

```swift
import FoundationModels

struct IntelligentView: View {
    private var model = SystemLanguageModel.default

    var body: some View {
        switch model.availability {
        case .available:
            ContentView()
        case .unavailable(.deviceNotEligible):
            UnsupportedDeviceView()
        case .unavailable(.appleIntelligenceNotEnabled):
            EnableIntelligenceView()
        case .unavailable(.modelNotReady):
            ModelDownloadingView()
        case .unavailable(let reason):
            ErrorView(reason: reason)
        }
    }
}
```

### 2. Create a Session

```swift
// Simple session
let session = LanguageModelSession()

// Session with instructions
let session = LanguageModelSession(instructions: """
    You are a helpful cooking assistant.
    Provide concise, practical advice for home cooks.
    """)
```

### 3. Generate Response

```swift
let response = try await session.respond(to: "What's a quick dinner idea?")
print(response.content)
```

## Prompt Engineering Best Practices

### The Instruction Formula

Instructions set the model's persona and constraints. They're prioritized over prompts.

```
[Role] + [Task] + [Style] + [Safety]
```

**Example:**
```swift
let instructions = """
    You are a fitness coach specializing in home workouts.
    Help users create exercise routines based on their equipment and goals.
    Keep responses under 100 words and use bullet points for exercises.
    Decline requests for medical advice and suggest consulting a doctor.
    """
```

### Instruction Components

| Component | Purpose | Example |
|-----------|---------|---------|
| **Role** | Define persona | "You are a travel expert" |
| **Task** | What to do | "Help plan itineraries" |
| **Style** | Output format | "Use bullet points, be concise" |
| **Safety** | Boundaries | "Don't provide medical advice" |

### Effective Prompts

Prompts are user inputs. Make them:

| Principle | Bad | Good |
|-----------|-----|------|
| **Specific** | "Help with cooking" | "Suggest a 30-minute vegetarian dinner" |
| **Constrained** | "Tell me about dogs" | "Describe Golden Retrievers in 3 sentences" |
| **Focused** | "I need help with many things" | "What ingredients substitute for eggs in baking?" |

### Prompt Patterns

**Question Pattern:**
```swift
let prompt = "What are three ways to reduce food waste at home?"
```

**Command Pattern:**
```swift
let prompt = "Create a weekly meal plan for a family of four, budget-friendly."
```

**Extraction Pattern:**
```swift
let prompt = """
    Extract the following from this email:
    - Sender name
    - Meeting date
    - Action items

    Email: \(emailContent)
    """
```

**Transformation Pattern:**
```swift
let prompt = "Rewrite this text to be more formal: \(casualText)"
```

## Structured Output with @Generable

Get typed Swift data instead of raw strings.

### Define Generable Types

```swift
@Generable(description: "A recipe suggestion")
struct Recipe {
    var name: String

    @Guide(description: "Cooking time in minutes", .range(5...180))
    var cookingTime: Int

    @Guide(description: "Difficulty level", .anyOf(["Easy", "Medium", "Hard"]))
    var difficulty: String

    @Guide(description: "List of ingredients", .count(3...15))
    var ingredients: [String]

    @Guide(description: "Step-by-step instructions")
    var instructions: [String]
}
```

### @Guide Constraints

| Constraint | Use Case | Example |
|------------|----------|---------|
| `.range(min...max)` | Numeric bounds | `.range(1...100)` |
| `.anyOf([...])` | Enum-like string choices | `.anyOf(["Low", "Medium", "High"])` |
| `.constant(value)` | Fixed string | `.constant("v1")` |
| `.pattern(regex)` | String format | `.pattern(/[A-Z]{3}/)` |
| `.count(n)` | Exact array length | `.count(5)` |
| `.count(min...max)` | Array length range | `.count(3...10)` |

### Two Rules the Macro Hides (WWDC25 301)

- **Don't re-describe your schema in the prompt.** The framework injects your `@Generable` type's details "in a specific format that the model has been trained on" — hand-written "respond in JSON with fields…" text duplicates it and wastes tokens. Constrained decoding masks invalid tokens per-step, so structural correctness is guaranteed, not prompted for.
- **Property order is generation order.** "Properties are generated in the order they are declared on your Swift struct… you may find that the model produces the best summaries when they're the last property" (WWDC25 286). Put conditioning fields (context, inputs, reasoning) *before* the properties that should depend on them; put summaries last. This affects output quality *and* streaming animations.

For schemas only known at runtime, build a `DynamicGenerationSchema` (supports `arrayOf:` and `referenceTo:` cross-references), validate with `GenerationSchema(root:dependencies:)` (throws on unresolved references), respond via `session.respond(to:schema:)`, and read untyped values with `response.content.value(String.self, forProperty: "question")`.

### Generate Structured Data

```swift
let session = LanguageModelSession(instructions: """
    You are a recipe assistant. Generate practical, home-cook friendly recipes.
    """)

let recipe = try await session.respond(
    to: "Suggest a quick pasta dish",
    generating: Recipe.self
)

print("Recipe: \(recipe.content.name)")
print("Time: \(recipe.content.cookingTime) minutes")
print("Ingredients: \(recipe.content.ingredients.joined(separator: ", "))")
```

### Complex Nested Structures

```swift
@Generable(description: "A travel itinerary")
struct Itinerary {
    var destination: String

    @Guide(description: "Daily activities for the trip")
    var days: [DayPlan]
}

@Generable(description: "Activities for one day")
struct DayPlan {
    var dayNumber: Int

    @Guide(description: "Morning activity")
    var morning: String

    @Guide(description: "Afternoon activity")
    var afternoon: String

    @Guide(description: "Evening activity")
    var evening: String
}
```

## Tool Calling

Let the model call your code to access data or perform actions.

### Define a Tool

```swift
struct WeatherTool: Tool {
    let name = "getWeather"                              // verb, short, no abbreviations
    let description = "Get current weather for a location"  // ~one sentence

    @Generable
    struct Arguments {
        @Guide(description: "City name")
        var location: String
    }

    // `Output` is any `PromptRepresentable` type: a `String`, or a `@Generable` value.
    func call(arguments: Arguments) async throws -> String {
        let weather = await WeatherService.shared.fetch(for: arguments.location)
        return "Temperature: \(weather.temp)°F, Conditions: \(weather.conditions)"
    }
}
```

Rules from the deep dive (WWDC25 301):
- **Name = verb, description = one sentence.** "These strings are put verbatim in your prompt. So longer strings means more tokens, which can increase the latency." No abbreviations, no implementation details.
- **Arguments are `@Generable`** — guided generation guarantees valid arguments; nest `@Generable` enums to give the model a closed set of options.
- **The session holds one instance for its whole lifetime** — tools may be stateful (e.g. track already-returned results to avoid repeats).
- **Tools can be called in parallel within a single request** — tool state must be concurrency-safe.
- Tool output lands in the transcript like model output — it consumes context window.

### Use Tools in Session

```swift
let weatherTool = WeatherTool()
let session = LanguageModelSession(
    tools: [weatherTool],
    instructions: "You help users plan outdoor activities based on weather."
)

// Model automatically calls tool when needed
let response = try await session.respond(
    to: "Should I go hiking in San Francisco today?"
)
```

### Tool Error Handling

```swift
do {
    let response = try await session.respond(to: prompt)
} catch let error as LanguageModelSession.ToolCallError {
    print("Tool '\(error.tool.name)' failed: \(error.underlyingError)")
} catch {
    print("Generation error: \(error)")
}
```

## Snapshot Streaming

Show responses as they generate for better UX.

### Stream to SwiftUI

```swift
@Generable
struct StoryIdea {
    var title: String

    @Guide(description: "A brief plot summary")
    var plot: String

    @Guide(description: "Main characters", .count(2...4))
    var characters: [String]
}

struct StreamingView: View {
    @State private var partial: StoryIdea.PartiallyGenerated?
    @State private var isGenerating = false

    var body: some View {
        VStack(alignment: .leading) {
            if let partial {
                if let title = partial.title {
                    Text(title).font(.headline)
                }
                if let plot = partial.plot {
                    Text(plot)
                }
                if let characters = partial.characters {
                    ForEach(characters, id: \.self) { char in
                        Text("• \(char)")
                    }
                }
            }

            Button("Generate Story Idea") {
                Task { await generateStory() }
            }
            .disabled(isGenerating)
        }
    }

    func generateStory() async {
        isGenerating = true
        defer { isGenerating = false }

        let session = LanguageModelSession()
        let stream = session.streamResponse(
            to: "Create a sci-fi story idea",
            generating: StoryIdea.self
        )

        do {
            // Each element is a `ResponseStream<StoryIdea>.Snapshot`; `content` is the partial value.
            for try await snapshot in stream {
                partial = snapshot.content
            }
        } catch {
            partial = nil
        }
    }
}
```

## Multi-Turn Conversations

Reuse sessions to maintain context.

```swift
@Observable
final class ChatViewModel {
    private var session: LanguageModelSession?
    var messages: [ChatMessage] = []

    func startConversation() {
        session = LanguageModelSession(instructions: """
            You are a helpful assistant. Remember context from earlier in our conversation.
            """)
    }

    func send(_ message: String) async throws {
        guard let session else { return }

        messages.append(ChatMessage(role: .user, content: message))

        let response = try await session.respond(to: message)

        messages.append(ChatMessage(role: .assistant, content: response.content))
    }
}
```

## Error Handling

⚠️ **`LanguageModelSession.GenerationError` is deprecated in iOS 27.** It is not removed. Apple's note: apps built with Xcode 26 keep catching it until you rebuild; after you rebuild with Xcode 27, the framework throws the new error types on iOS 27. On iOS 26 devices, `GenerationError` is still the only type. So an app that supports iOS 26 needs **two paths**. Its nine cases were split across **three** enums by concern (`LanguageModelError`, `LanguageModelSession.Error`, `SystemLanguageModel.Error`), all iOS 27+.

```swift
do {
    let response = try await session.respond(to: prompt)
    show(response.content)
} catch is CancellationError {
    // Cancellation is never a model error — let the caller's task end.
} catch {
    if #available(iOS 27, macOS 27, visionOS 27, *) {
        handleModelError(error)
    } else {
        handleGenerationError(error)
    }
}

@available(iOS 27, macOS 27, visionOS 27, *)
func handleModelError(_ error: any Error) {
    switch error {
    // ── LanguageModelError — model-level, backend-agnostic (any LanguageModel) ──
    case LanguageModelError.contextSizeExceeded(let e):
        print(e.contextSize, e.tokenCount)   // recover by condensing the transcript (below)
    case LanguageModelError.guardrailViolation:
        break  // proactive features ignore silently; user-initiated features explain (safety-and-guardrails.md)
    case LanguageModelError.refusal:
        break  // NOT a safety block — the model declined. Its `explanation` says why; don't retry blindly.
    case LanguageModelError.rateLimited:
        break  // server-backed models only
    case LanguageModelError.unsupportedLanguageOrLocale:
        break  // also pre-check SystemLanguageModel.default.supportedLanguages
    case LanguageModelError.unsupportedCapability:
        break  // the backend doesn't do tools / vision / reasoning / guided generation (models-and-agents.md)
    case LanguageModelError.timeout:
        break
    // ── LanguageModelSession.Error — you drove the session wrong ──
    case LanguageModelSession.Error.concurrentRequests:
        break  // gate submit on session.isResponding — one request per session
    case LanguageModelSession.Error.transcriptMutationWhileResponding:
        break  // mutate session.transcript only while isResponding == false
    // ── SystemLanguageModel.Error — on-device assets ──
    case SystemLanguageModel.Error.assetsUnavailable:
        break  // model assets not on device — check availability first (Quick Start)
    // ── PrivateCloudComputeLanguageModel.Error — server model only ──
    case PrivateCloudComputeLanguageModel.Error.networkFailure,
         PrivateCloudComputeLanguageModel.Error.quotaLimitReached,
         PrivateCloudComputeLanguageModel.Error.serviceUnavailable:
        break  // fall back to the on-device model or tell the user (models-and-agents.md)
    default:
        print("Unexpected error: \(error)")
    }
}

// macOS 26 path. Leave it out of iOS-only code.
func handleGenerationError(_ error: any Error) {
    switch error {
    case LanguageModelSession.GenerationError.exceededContextWindowSize:
        break  // condense the transcript (below)
    case LanguageModelSession.GenerationError.guardrailViolation:
        break
    default:
        print("Unexpected error: \(error)")
    }
}
```

### Migrating off `GenerationError`

| iOS 26 `GenerationError` | iOS 27 replacement |
|---|---|
| `exceededContextWindowSize` | `LanguageModelError.contextSizeExceeded` — now carries `contextSize` **and** `tokenCount` |
| `guardrailViolation` | `LanguageModelError.guardrailViolation` |
| `refusal` | `LanguageModelError.refusal` |
| `rateLimited` | `LanguageModelError.rateLimited` — now carries `resetDate` |
| `unsupportedGuide` | `LanguageModelError.unsupportedGenerationGuide` (renamed) |
| `unsupportedLanguageOrLocale` | `LanguageModelError.unsupportedLanguageOrLocale` |
| `concurrentRequests` | `LanguageModelSession.Error.concurrentRequests` (moved) |
| `assetsUnavailable` | `SystemLanguageModel.Error.assetsUnavailable` (moved) |
| `decodingFailure` | `GeneratedContent.ParsingError` (the SDK deprecation message names it) |

New in iOS 27 with no iOS 26 equivalent: `LanguageModelError.timeout`, `.unsupportedCapability`, `.unsupportedTranscriptContent`, and `LanguageModelSession.Error.transcriptMutationWhileResponding`.

❌ There is **no** `.cancelled` case — on any of these enums, in any OS version. Cancellation surfaces as Swift's `CancellationError`, so `catch is CancellationError` (or just let it propagate).

### Context-Overflow Recovery: Condense, Don't Discard (WWDC25 301)

Apple's shown heuristic keeps the **first** transcript entry (the instructions — dropping it silently drops your persona *and* safety wording) plus the **last** entry:

```swift
private func newSession(previousSession: LanguageModelSession) -> LanguageModelSession {
    let allEntries = Array(previousSession.transcript)   // `Transcript` is a collection of entries
    var condensed = [Transcript.Entry]()
    if let first = allEntries.first {
        condensed.append(first)                          // instructions live here
        if allEntries.count > 1, let last = allEntries.last {
            condensed.append(last)
        }
    }
    return LanguageModelSession(transcript: Transcript(entries: condensed))
}
```

## Context Window Management

### Get Context Size Programmatically

Don't hardcode `4096` — query the model at runtime:

```swift
let model = SystemLanguageModel.default
let contextSize = model.contextSize   // synchronous; no `try` or `await`
print("Context size: \(contextSize)")
// 4,096 on the first-generation model; 8,192 on the rebuilt iOS 27 on-device model;
// 32,000 on PrivateCloudComputeLanguageModel (WWDC26 241) — always query, never hardcode
```

> `contextSize` is marked `@backDeployed(before: iOS 26.4, macOS 26.4, visionOS 26.4)`.

### Measure Token Usage at Runtime (iOS 26.4+)

Use `tokenCount(for:)` to measure the exact token cost of each component instead of guessing. It is `async throws`, returns an `Int`, and needs iOS 26.4 / macOS 26.4. It has overloads for a prompt, `Instructions`, `[any Tool]`, a `GenerationSchema`, and transcript entries. There is no combined overload: add the parts.

```swift
@available(iOS 26.4, macOS 26.4, visionOS 26.4, *)
func measure(model: SystemLanguageModel, tools: [any Tool]) async throws {
    let instructions = Instructions("You're a helpful assistant that generates haiku.")
    let instructionTokens = try await model.tokenCount(for: instructions)

    // Tools are serialized into the prompt — measure them too
    let toolTokens = try await model.tokenCount(for: tools)
    print(instructionTokens + toolTokens)

    let prompt = Prompt("Generate a haiku about Swift")
    let promptTokens = try await model.tokenCount(for: prompt)

    // Track cumulative usage in a multi-turn session
    let session = LanguageModelSession(model: model, tools: tools, instructions: instructions)
    _ = try await session.respond(to: prompt)
    let transcriptTokens = try await model.tokenCount(for: session.transcript)
    print(promptTokens, transcriptTokens)
}
```

On macOS 26.0 to 26.3, guard the call with `if #available(macOS 26.4, *)` and estimate instead.

### ⚠️ Tools Multiply Token Consumption

Tool definitions are serialized as JSON schemas, which significantly inflates token usage. In Apple's example, adding a single tool raised the instruction cost from about 16 to 79 tokens (nearly 5x). Always measure before adding tools, and consider whether you truly need them for a given session.

### Token Budget Monitoring

Track context usage as a percentage to prevent overflows:

```swift
func formattedPercent(tokens: Int, contextSize: Int) -> String {
    guard contextSize > 0 else { return "0%" }
    let share = Double(tokens) / Double(contextSize)
    return share.formatted(.percent.precision(.fractionLength(0)).rounded(rule: .down))
}
```

### Pre-flight Token Budget Check

Check if a prompt fits before sending, to prevent a context-size error:

```swift
@available(iOS 26.4, macOS 26.4, visionOS 26.4, *)
func canFit(prompt: Prompt, in session: LanguageModelSession, model: SystemLanguageModel) async throws -> Bool {
    let transcriptTokens = try await model.tokenCount(for: session.transcript)
    let promptTokens = try await model.tokenCount(for: prompt)
    return transcriptTokens + promptTokens < model.contextSize
}
```

### Inspect the transcript

During development, read `session.transcript` (a collection of `Transcript.Entry`) and profile a session with the Foundation Models instrument in Instruments to see token use and latency. There is no transcript debug view in the SDK.

### Strategies for Large Content

```swift
// Break content into chunks
func processLargeDocument(_ document: String) async throws -> [Summary] {
    // `chunked(_:maxCharacters:)` is your own helper, not a standard library API.
    let chunks = chunked(document, maxCharacters: 10_000) // ~2500 tokens per chunk
    var summaries: [Summary] = []

    for chunk in chunks {
        let session = LanguageModelSession() // New session per chunk
        let summary = try await session.respond(
            to: "Summarize this section: \(chunk)",
            generating: Summary.self
        )
        summaries.append(summary.content)
    }

    return summaries
}
```

## Generation Options

```swift
// Deterministic output: greedy sampling, not temperature 0
let response = try await session.respond(to: prompt,
    options: GenerationOptions(samplingMode: .greedy))

// Variance dial (scale runs to 2.0 — WWDC25 301)
let lowVariance  = GenerationOptions(temperature: 0.5)
let highVariance = GenerationOptions(temperature: 2.0)
```

⚠️ The `sampling:` label — `GenerationOptions(sampling:)` and the `sampling` property — is **deprecated**; use **`samplingMode`**. Same type, same `.greedy` / `.random(top:seed:)` / `.random(probabilityThreshold:seed:)` values, new name.

| Setting | Use Case |
|-------------|----------|
| `samplingMode: .greedy` | Deterministic outputs (tests, caching) — deterministic only per model version; OS model updates change outputs |
| 0.3-0.7 | Factual extraction, balanced tasks |
| 1.0-2.0 | Creative writing, brainstorming |

## Specialized Use Cases & Dev Tooling (WWDC25 286)

- **Content tagging adapter**: `SystemLanguageModel(useCase: .contentTagging)` — specialized for tag/topic/action/emotion extraction; combine with `@Generable` results and `@Guide(.maximumCount(3))`; works with custom instructions.
- **Custom adapters are removed**: `SystemLanguageModel.Adapter` and `SystemLanguageModel(adapter:guardrails:)` were deprecated in iOS 26.4 and are obsoleted in iOS 27 — code that uses them does not compile with the iOS 27 SDK. Use prompt engineering, guided generation, and tools instead.
- **`#Playground` macro**: prompt the model from any Swift file in your project and see responses in the Xcode canvas (with access to your project's `@Generable` types) — the fastest prompt-iteration loop.
- **Instruments**: the Foundation Models profiling template breaks down request latency — "understanding where latency goes can help you tweak the verbosity of your prompts, or determine when to call useful APIs such as prewarming" (`session.prewarm()` before the user's first request).
- Gate submit buttons on `session.isResponding` — one request per session at a time.

## Common Patterns

### Content Extraction

```swift
@Generable
struct EventDetails {
    var title: String
    var date: String?
    var time: String?
    var location: String?
    var attendees: [String]
}

let session = LanguageModelSession(instructions: """
    Extract event details from text. Use nil for missing information.
    """)

let event = try await session.respond(
    to: "Extract: Team lunch next Friday at noon in Conference Room B with John and Sarah",
    generating: EventDetails.self
)
```

### Summarization

```swift
let session = LanguageModelSession(instructions: """
    Summarize text concisely. Focus on key points and actionable items.
    Maximum 3 bullet points.
    """)

let response = try await session.respond(
    to: "Summarize this email: \(longEmail)"
)
```

### Classification

```swift
@Generable
struct Classification {
    @Guide(description: "Category", .anyOf(["Bug", "Feature", "Question", "Other"]))
    var category: String

    @Guide(description: "Priority", .anyOf(["Low", "Medium", "High"]))
    var priority: String

    @Guide(description: "Brief summary")
    var summary: String
}

let result = try await session.respond(
    to: "Classify this support ticket: \(ticketText)",
    generating: Classification.self
)
```

## Checklist

Before shipping:

- [ ] Check model availability before showing AI features
- [ ] Provide fallback UI for unsupported devices
- [ ] Handle all error cases gracefully
- [ ] Select tests under `docs/testing.md`; live model runs follow its Opt-in live AI checks
- [ ] Verify context window limits aren't exceeded
- [ ] Use @Generable for any structured output
- [ ] Add appropriate loading states for generation
- [ ] Ensure instructions are clear and specific
- [ ] Include safety boundaries in instructions
- [ ] Never interpolate user input into instructions (prompts only — see safety-and-guardrails.md)
- [ ] Conditioning properties declared before dependent ones; summaries last
- [ ] Guardrail errors handled per feature type (silent for proactive, explained for user-initiated)
- [ ] Right model per feature (on-device vs Private Cloud Compute vs third-party — see models-and-agents.md)

## References

- **safety-and-guardrails.md** (this skill) — model limits, prompt design, guardrails, Swiss-cheese safety stack, evals
- **models-and-agents.md** (this skill) — PCC, LanguageModel protocol, capabilities, vision in/out, custom segments, DynamicProfile agents, tool-calling modes, KV-cache rules
- **utilities-package.md** (this skill) — `apple/foundation-models-utilities`: chat-completions endpoints, JIT Skills, history-compression modifiers
- [WWDC25 — Meet the Foundation Models framework](https://developer.apple.com/videos/play/wwdc2025/286/)
- [WWDC25 — Deep dive into the Foundation Models framework](https://developer.apple.com/videos/play/wwdc2025/301/)
- [WWDC26 — What's new in the Foundation Models framework](https://developer.apple.com/videos/play/wwdc2026/241/)
- [Foundation Models Documentation](https://developer.apple.com/documentation/FoundationModels)
- [Generating content and performing tasks](https://developer.apple.com/documentation/FoundationModels/generating-content-and-performing-tasks-with-foundation-models)
- [Guided generation](https://developer.apple.com/documentation/FoundationModels/generating-swift-data-structures-with-guided-generation)
- [Tool calling](https://developer.apple.com/documentation/FoundationModels/expanding-generation-with-tool-calling)
- [HIG: Generative AI](https://developer.apple.com/design/human-interface-guidelines/technologies/generative-ai)
- [TN3193: Managing the on-device foundation model's context window](https://developer.apple.com/documentation/technotes/tn3193-managing-the-on-device-foundation-model-s-context-window)
- [Tracking token usage in Foundation Models](https://artemnovichkov.com/blog/tracking-token-usage-in-foundation-models) — Artem Novichkov
