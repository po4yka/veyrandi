import Foundation
import FoundationModels
public import VeyrandiApplication

/// An independent on-device session. No tools, provider credentials or cloud route are available here.
public actor FoundationModelsAnalysisModel: NativeAnalysisModel {
    public init() {}
    public func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        let model = SystemLanguageModel.default
        switch model.availability {
        case .available:
            guard model.supportsLocale(Locale(identifier: language.rawValue)) else {
                return .unavailable(.unsupportedLanguage)
            }
            return .available(
                .init(contextSize: model.contextSize, runtime: ProcessInfo.processInfo.operatingSystemVersionString))
        case .unavailable(.deviceNotEligible): return .unavailable(.ineligible)
        case .unavailable(.appleIntelligenceNotEnabled): return .unavailable(.disabled)
        case .unavailable(.modelNotReady): return .unavailable(.resourcesNotReady)
        case .unavailable: return .unavailable(.unknownUnavailable)
        }
    }
    public func generate(_ input: NativeAnalysisModelInput) async throws -> NativeAnalysisSelection {
        switch readiness(language: input.language) {
        case .unavailable(let failure): throw failure
        case .available: break
        }
        guard input.facts.count <= 32, Set(input.facts.map(\.id)).count == input.facts.count,
            input.facts.allSatisfy({ UUID(uuidString: $0.id)?.uuidString == $0.id })
        else { throw NativeAnalysisFailure.invalidOutput }
        let model = SystemLanguageModel.default
        let instructions = Instructions(Self.instructions)
        let bytes = try input.prompt()
        guard let text = String(data: bytes, encoding: .utf8) else { throw NativeAnalysisFailure.invalidOutput }
        let prompt = Prompt(text)
        do {
            try Task.checkCancellation()
            try await requireCapacity(
                model: model, instructions: instructions, instructionsText: Self.instructions, prompt: prompt,
                promptBytes: bytes.count, schema: OnDeviceAnalysisResult.generationSchema)
            let session = LanguageModelSession(model: model, instructions: instructions)
            let response = try await session.respond(
                to: prompt, generating: OnDeviceAnalysisResult.self,
                options: GenerationOptions(samplingMode: .greedy, maximumResponseTokens: 1024))
            try Task.checkCancellation()
            return .init(blocks: response.content.blocks.map { .init(section: $0.section.value, factIDs: $0.factIDs) })
        } catch { throw Self.failure(error) }
    }

    public func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection {
        switch readiness(language: input.language) {
        case .unavailable(let failure): throw failure
        case .available: break
        }
        let model = SystemLanguageModel.default
        let instructions = Instructions(NativeConversationInput.instructions)
        let bytes = try input.prompt()
        guard let text = String(data: bytes, encoding: .utf8) else { throw NativeAnalysisFailure.invalidOutput }
        let prompt = Prompt(text)
        do {
            try Task.checkCancellation()
            try await requireCapacity(
                model: model, instructions: instructions, instructionsText: NativeConversationInput.instructions,
                prompt: prompt, promptBytes: bytes.count, schema: OnDeviceConversationReply.generationSchema)
            let session = LanguageModelSession(model: model, instructions: instructions)
            let response = try await session.respond(
                to: prompt, generating: OnDeviceConversationReply.self,
                options: GenerationOptions(samplingMode: .greedy, maximumResponseTokens: 1024))
            try Task.checkCancellation()
            return .init(
                blocks: [],
                reply: .init(
                    sentences: response.content.sentences.map { .init(text: $0.text, evidence: $0.evidence) },
                    changes: response.content.changes.map { .init(record: $0.record, category: $0.category) }))
        } catch { throw Self.failure(error) }
    }

    private static let instructions = """
        Select and group the supplied fact identifiers. Do not calculate, invent facts, or provide prose.
        For overview select every fact. For deficits select only deficit facts.
        For missingBalances select only beforeOpening and missingOpening facts.
        Use balances for balance facts, needsReview for deficit facts, coverage for missing facts.
        For spending select increase facts that explain the change into drivers and decrease facts into offsets,
        at most five each, lower rank first. Never select unchanged facts.
        Each selected identifier must appear exactly once. Each section must appear at most once.
        Copy identifiers exactly. Do not output any other identifier. Empty selection means empty blocks.
        """

    private func requireCapacity(
        model: SystemLanguageModel, instructions: Instructions, instructionsText: String, prompt: Prompt,
        promptBytes: Int, schema: GenerationSchema
    ) async throws {
        let inputSize: Int
        if #available(iOS 26.4, macOS 26.4, visionOS 26.4, *) {
            inputSize =
                try await model.tokenCount(for: instructions) + model.tokenCount(for: prompt)
                + model.tokenCount(for: schema)
        } else {
            // Conservative byte upper bound, not reported as measured token usage.
            inputSize = instructionsText.utf8.count + promptBytes + (try JSONEncoder().encode(schema).count)
        }
        guard inputSize + 1024 + 256 <= model.contextSize else { throw NativeAnalysisFailure.capacityExceeded }
    }
}
