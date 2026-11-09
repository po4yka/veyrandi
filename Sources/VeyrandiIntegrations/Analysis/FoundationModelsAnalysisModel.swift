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
    public func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection {
        try await converse(input, partial: nil)
    }

    /// Streams the reply. A sentence is complete when the model has started the next one; the last waits for the
    /// whole reply.
    public func converse(
        _ input: NativeConversationInput,
        partial: @escaping @Sendable ([NativeConversationReply.Sentence]) async -> Void
    ) async throws -> NativeAnalysisSelection {
        try await converse(input, partial: Optional(partial))
    }

    private func converse(
        _ input: NativeConversationInput, partial: (@Sendable ([NativeConversationReply.Sentence]) async -> Void)?
    ) async throws -> NativeAnalysisSelection {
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
                model: model, instructions: instructions, prompt: prompt,
                fallbackBytes: NativeConversationInput.instructions.utf8.count + bytes.count,
                schema: OnDeviceConversationReply.generationSchema)
            let session = LanguageModelSession(model: model, instructions: instructions)
            let options = GenerationOptions(samplingMode: .greedy, maximumResponseTokens: 1024)
            let response: LanguageModelSession.Response<OnDeviceConversationReply>
            if let partial {
                let stream = session.streamResponse(
                    to: prompt, generating: OnDeviceConversationReply.self, options: options)
                for try await snapshot in stream {
                    let started = snapshot.content.sentences ?? []
                    let complete = started.dropLast().compactMap { sentence -> NativeConversationReply.Sentence? in
                        guard let text = sentence.text else { return nil }
                        return .init(text: text, evidence: sentence.evidence ?? [])
                    }
                    await partial(complete)
                }
                response = try await stream.collect()
            } else {
                response = try await session.respond(
                    to: prompt, generating: OnDeviceConversationReply.self, options: options)
            }
            try Task.checkCancellation()
            return .init(
                reply: .init(
                    sentences: response.content.sentences.map { .init(text: $0.text, evidence: $0.evidence) },
                    changes: response.content.changes.map {
                        .init(
                            record: $0.record, kind: $0.kind, category: $0.category, tags: $0.tags,
                            account: $0.account)
                    }))
        } catch { throw Self.failure(error) }
    }

    private func requireCapacity(
        model: SystemLanguageModel, instructions: Instructions, prompt: Prompt, fallbackBytes: Int,
        schema: GenerationSchema
    ) async throws {
        let inputSize: Int
        if #available(iOS 26.4, macOS 26.4, visionOS 26.4, *) {
            inputSize =
                try await model.tokenCount(for: instructions) + model.tokenCount(for: prompt)
                + model.tokenCount(for: schema)
        } else {
            // Conservative byte upper bound, not reported as measured token usage.
            inputSize = fallbackBytes + (try JSONEncoder().encode(schema).count)
        }
        guard inputSize + 1024 + 256 <= model.contextSize else { throw NativeAnalysisFailure.capacityExceeded }
    }
}
