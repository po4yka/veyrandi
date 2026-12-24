# Apple Foundation Models integration plan

Status: the on-device route is in the app; Apple Private Cloud Compute is planned. Research checked on 2026-10-03. This note defines integration boundaries; it does not prove device execution or entitlement approval.

## Platforms and readiness

The application floor is iOS 27. `SystemLanguageModel` provides on-device Apple generation from iOS 26. Current documentation separates models for 26.0–26.3, 26.4, and 27.0. Prompts need checks against each supported model version. The current framework also supports server models, so a framework-wide claim that all generation is offline would be incorrect. [SystemLanguageModel](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel), [updates](https://developer.apple.com/documentation/updates/foundationmodels).

Operating system support does not establish device eligibility. Apple Intelligence requires supported hardware, region, language, enabled settings, and ready model resources. Current Apple support includes iPhone 15 Pro models, iPhone 16 models or later, and iPhone Air; it does not include every iPhone that runs iOS 26. Check runtime availability before each task and distinguish ineligible, disabled, and model-not-ready states. Downloads and system settings remain user/system actions. [Apple Intelligence requirements](https://support.apple.com/en-us/121115), [task readiness](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models).

Check runtime language support for input and requested output, including schema descriptions. Interface localization is separate. Russian is absent from the current Apple support language list. Do not silently translate inputs or promise Russian generation; offer ordinary reports or an explicit eligible choice. [Language and locale support](https://developer.apple.com/documentation/foundationmodels/supporting-languages-and-locales-with-foundation-models).

## Local sessions and capacity

A `LanguageModelSession` is stateful: its transcript retains prompts, responses, and tool interactions. Use a fresh session for an independent task; retain it for an authorized follow-up only. Permit one response at a time per session, honor cancellation, and invalidate stale results after scope or source changes. [LanguageModelSession](https://developer.apple.com/documentation/foundationmodels/languagemodelsession).

Budget instructions, prompts, history, guided schemas, tool definitions and results, and output together. The older technical note describes 4,096 tokens. The current WWDC26 sample shows 4,096 on iOS 26, 8,192 on iOS 27 on newer devices, and 32,768 for PCC. These are qualified examples, not universal capacities. Query the selected model's runtime capacity. The concrete `SystemLanguageModel.contextSize` getter returns `Int` synchronously; the PCC getter is asynchronous and throwing. [Context technical note](https://developer.apple.com/documentation/technotes/tn3193-managing-the-on-device-foundation-model-s-context-window), [current capacity examples](https://developer.apple.com/videos/play/wwdc2026/319/).

The current on-device `contextSize` declaration is back-deployed before iOS 26.4; its DocC availability starts at 26.0. `tokenCount(for:)` starts at 26.4 and supports prompts, instructions, schemas, tools, and transcript entries. Use SDK and runtime guards correctly; do not infer the same back-deployment for token counting. Character counts are estimates, not token measurements. [contextSize](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel/contextsize), [tokenCount](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel/tokencount(for:)).

F-164 owns evidence selection. F-183 budgets local sessions and bounded chunks. Reserve output capacity, preserve source identifiers and coverage, and obtain exact totals from original records. A generated chunk summary cannot establish full-data coverage or replace deterministic calculations.

## Structured output, tools, and safety

Guided generation constrains output to Swift types and schema rules; it does not guarantee factual correctness. Validate evidence references, units, dates, totals, and coverage through F-165. Apple warns that summarization and classification fit the model better than arithmetic. Tools can access local databases or networks and can have side effects; the planned analysis allowlist permits only scoped local reads and deterministic calculations. Validate every argument and enforce authorization outside the model. [Task suitability](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models), [guided generation](https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation), [tool calling](https://developer.apple.com/documentation/foundationmodels/expanding-generation-with-tool-calling).

The app handles `LanguageModelError` (iOS 27, macOS 27) and `LanguageModelSession.GenerationError`, because the Mac app also runs on macOS 26. Code that the Mac app shares needs an availability check for `LanguageModelError`. [Legacy errors](https://developer.apple.com/documentation/foundationmodels/languagemodelsession/generationerror), [new errors](https://developer.apple.com/documentation/foundationmodels/languagemodelerror).

Keep untrusted notes and imports outside trusted instructions. Handle refusals and guardrail errors as unavailable analysis. Apple states that built-in safety needs application-specific boundaries; a refusal is not a reason to bypass guardrails. [Output safety](https://developer.apple.com/documentation/foundationmodels/improving-the-safety-of-generative-model-output).

Apple's acceptable-use policy prohibits inaccurate or dangerous outputs and unsupervised decisions with material rights impact in high-risk domains, including finance. It does not state a blanket prohibition on personal spending explanations. This plan permits read-only, evidence-bound explanation and excludes model financial execution or rights-impacting decisions. License Agreement section 3.3.11(A) requires reasonable guardrails supporting those requirements. [Acceptable use](https://developer.apple.com/support/terms/acceptable-use-requirements-for-the-foundation-models-framework/), [developer agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/).

## Conditional Apple cloud path

`PrivateCloudComputeLanguageModel` starts at iOS 27. It sends requests to Apple's PCC service, requires a network and runtime eligibility, and has a per-user daily quota; iCloud+ can provide more usage. A larger context does not remove scope and evidence limits. Apple's non-retention claims describe its service, not this application's optional result history. [PCC model](https://developer.apple.com/documentation/foundationmodels/privatecloudcomputelanguagemodel), [PCC session](https://developer.apple.com/videos/play/wwdc2026/319/).

Developer access requires Small Business Program enrollment, fewer than two million first-time downloads from any developer app, and an assigned managed entitlement. Eligibility can end; approval has not been obtained by this plan. [PCC access conditions](https://developer.apple.com/private-cloud-compute/).

F-188 uses F-160 routing and F-076 recipient-specific consent. Show selected minimized context and Apple as recipient before sending. A local failure never silently routes to PCC. Keep earlier operating systems, offline use, denied consent, quota exhaustion, and missing entitlement functional through ordinary reports or an explicitly selected eligible alternative.
