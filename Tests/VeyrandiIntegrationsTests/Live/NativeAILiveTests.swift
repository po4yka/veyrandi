import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

/// Opt-in checks against a real model. They compile only with `-DVEYRANDI_LIVE_AI`, so normal lanes, which reject
/// skipped tests, never see them. They need the Apple model on this Mac, or a key that the person puts in the
/// environment. The key stays in memory and goes only to its own provider.
///
///     VEYRANDI_LIVE_ON_DEVICE=1 swift test -Xswiftc -DVEYRANDI_LIVE_AI --filter NativeAILiveTests
///     VEYRANDI_LIVE_AI_PROVIDER=anthropic VEYRANDI_LIVE_AI_MODEL=claude-haiku-5-5 \
///         VEYRANDI_LIVE_AI_KEY=… swift test -Xswiftc -DVEYRANDI_LIVE_AI --filter NativeAILiveTests
#if VEYRANDI_LIVE_AI
    enum NativeAILive {
        static let environment = ProcessInfo.processInfo.environment
        static var onDevice: Bool { environment["VEYRANDI_LIVE_ON_DEVICE"] == "1" }
        static var cloud: (provider: NativeAIProvider, model: String, key: String)? {
            guard let name = environment["VEYRANDI_LIVE_AI_PROVIDER"], let provider = NativeAIProvider(rawValue: name),
                let model = environment["VEYRANDI_LIVE_AI_MODEL"], let key = environment["VEYRANDI_LIVE_AI_KEY"],
                !key.isEmpty
            else { return nil }
            return (provider, model, key)
        }

        /// Synthetic spending: two increases, two decreases, and one unchanged category.
        static let facts: [NativeAnalysisFactDescriptor] = [
            .init(id: UUID().uuidString, kind: .increase, rank: 1),
            .init(id: UUID().uuidString, kind: .decrease, rank: 2),
            .init(id: UUID().uuidString, kind: .increase, rank: 3),
            .init(id: UUID().uuidString, kind: .unchanged, rank: 4),
            .init(id: UUID().uuidString, kind: .decrease, rank: 5),
        ]

        static func input(modelID: String, provider: NativeAIProvider?) -> NativeAnalysisModelInput {
            .init(facts: facts, language: .english, question: .spending, modelID: modelID, provider: provider)
        }

        /// The same rules as the app validation: drivers are increases, offsets are decreases, five at most, each once.
        static func check(_ selection: NativeAnalysisSelection) {
            let kinds = Dictionary(uniqueKeysWithValues: facts.map { ($0.id, $0.kind) })
            let identifiers = selection.blocks.flatMap(\.factIDs)
            #expect(!selection.blocks.isEmpty, "Categories changed, so the answer must select some")
            #expect(Set(identifiers).count == identifiers.count)
            for block in selection.blocks {
                #expect((1...5).contains(block.factIDs.count))
                let expected: NativeAnalysisFactKind? =
                    switch block.section {
                    case .drivers: .increase
                    case .offsets: .decrease
                    default: nil
                    }
                #expect(expected != nil, "Unexpected section \(block.section)")
                for id in block.factIDs { #expect(kinds[id] == expected, "\(id) in \(block.section)") }
            }
        }
    }

    struct NativeAILiveTests {
        @Test(.enabled(if: NativeAILive.onDevice, "Set VEYRANDI_LIVE_ON_DEVICE=1 on a Mac with Apple Intelligence"))
        func appleModelSelectsValidDriversAndOffsets() async throws {
            let model = FoundationModelsAnalysisModel()
            guard case .available(let info) = await model.readiness(language: .english) else {
                Issue.record("The Apple model is not ready: \(await model.readiness(language: .english))")
                return
            }
            NativeAILive.check(try await model.generate(NativeAILive.input(modelID: info.modelID, provider: nil)))
        }

        @Test(
            .enabled(
                if: NativeAILive.cloud != nil,
                "Set VEYRANDI_LIVE_AI_PROVIDER, VEYRANDI_LIVE_AI_MODEL, VEYRANDI_LIVE_AI_KEY"
            ))
        func cloudModelCountsAndSelectsValidDriversAndOffsets() async throws {
            let live = try #require(NativeAILive.cloud)
            let client = try NativeAIClient.live(keys: NativeAIMemoryKeys([live.provider: live.key]))
            let selection = try await CloudAnalysisModel(service: client)
                .generate(NativeAILive.input(modelID: live.model, provider: live.provider), provider: live.provider)
            NativeAILive.check(selection)
            let usage = try #require(selection.usage, "The provider reported no usage")
            #expect((usage.inputTokens ?? 0) > 0 && (usage.outputTokens ?? 0) > 0)
            let catalog = try await client.catalog(live.provider, at: Date())
            #expect(catalog.models.contains { $0.id == live.model }, "The live catalog lists the model")
            if live.provider.countsTokens {
                let request = NativeAIStructuredRequest(
                    model: live.model, instructions: CloudAnalysisModel.instructions, input: #"{"facts":[]}"#,
                    schemaName: "fact_selection", schema: CloudAnalysisModel.schema)
                let counted = try await client.countInputTokens(request, provider: live.provider)
                #expect((counted ?? 0) > 0, "The count endpoint accepted the request")
            }
        }
    }
#endif
