public import Foundation
public import VeyrandiApplication

public struct CloudCaptureExtractor: NativeCaptureExtractor {
    let service: any NativeAIService
    let provider: NativeAIProvider
    let model: String
    let credentialHandle: UUID

    public init(service: any NativeAIService, provider: NativeAIProvider, model: String, credentialHandle: UUID) {
        self.credentialHandle = credentialHandle
        self.service = service; self.provider = provider; self.model = model
    }

    static let passage = NativeJSONSchema.object([
        .init("quote", .string), .init("name", .string), .init("isIncome", .boolean), .init("category", .string),
    ])
    static let schema = NativeJSONSchema.object([.init("passages", .array(passage))])
    static let passageLimit = 12

    public func extract(_ input: NativeCaptureInput) async throws -> NativeCaptureResult {
        try Task.checkCancellation()
        let baseline = NativeCaptureParser.parse(input)
        guard !baseline.items.isEmpty else { return baseline }
        struct Answer: Decodable { let passages: [NativeCaptureProposal] }
        do {
            let response = try await service.generate(try request(input), provider: provider)
            guard let answer = try? JSONDecoder().decode(Answer.self, from: response.json) else {
                throw NativeCaptureFailure.cloudRefused
            }
            var result = NativeCaptureProposals.merge(
                baseline, proposals: Array(answer.passages.prefix(Self.passageLimit)), input: input)
            result.usage = response.usage
            return result
        } catch let failure as NativeAIFailure {
            throw failure == .missingKey ? NativeCaptureFailure.cloudCredentialChanged : NativeCaptureFailure(failure)
        }
    }

    public func countInputTokens(_ input: NativeCaptureInput) async throws -> Int? {
        guard !NativeCaptureParser.parse(input).items.isEmpty else { return 0 }
        do {
            return try await service.countInputTokens(try request(input), provider: provider)
        } catch let failure as NativeAIFailure {
            throw failure == .missingKey ? NativeCaptureFailure.cloudCredentialChanged : NativeCaptureFailure(failure)
        }
    }

    func request(_ input: NativeCaptureInput) throws -> NativeAIStructuredRequest {
        .init(
            model: model, instructions: NativeCaptureProposals.instructions,
            input: try NativeCaptureProposals.prompt(input), schemaName: "capture_passages", schema: Self.schema,
            credentialHandle: credentialHandle)
    }
}

public struct CloudAnalysisModel: Sendable {
    let service: any NativeAIService

    public init(service: any NativeAIService) { self.service = service }
}

extension CloudAnalysisModel {
    func converse(
        _ input: NativeConversationInput, provider: NativeAIProvider,
        partial: (@Sendable ([NativeConversationReply.Sentence]) async -> Void)? = nil
    ) async throws -> NativeAnalysisSelection {
        struct Sentence: Decodable { let text: String; let evidence: [String] }
        struct Change: Decodable {
            let record: String; let kind: String; let category: String; let tags: [String]; let account: String
        }
        struct Answer: Decodable { let sentences: [Sentence]; let changes: [Change] }
        do {
            let request = try input.request()
            let response =
                if let partial {
                    try await service.generate(request, provider: provider) { text in
                        await partial(NativeConversationProvisional.partialReply(text))
                    }
                } else {
                    try await service.generate(request, provider: provider)
                }
            guard let answer = try? JSONDecoder().decode(Answer.self, from: response.json) else {
                throw NativeAnalysisFailure.invalidOutput
            }
            return .init(
                reply: .init(
                    sentences: answer.sentences.map { .init(text: $0.text, evidence: $0.evidence) },
                    changes: answer.changes.map {
                        .init(
                            record: $0.record, kind: $0.kind, category: $0.category, tags: $0.tags,
                            account: $0.account)
                    }),
                usage: response.usage)
        } catch let failure as NativeAIFailure {
            if provider == .chatGPTPlan {
                if failure == .spendLimit { throw NativeAnalysisFailure.planLimitReached }
                if [.keyRejected, .permissionDenied, .missingKey].contains(failure) {
                    throw NativeAnalysisFailure.planUsageUnavailable
                }
            }
            throw failure == .missingKey ? NativeAnalysisFailure.routeChanged : NativeAnalysisFailure(failure)
        }
    }
}

extension NativeAnalysisFailure {
    private static let cloud: [NativeAIFailure: NativeAnalysisFailure] = [
        .missingKey: .cloudNotConfigured, .keyStoreUnavailable: .cloudNotConfigured,
        .keyRejected: .keyRejected, .permissionDenied: .keyRejected, .signInFailed: .keyRejected,
        .creditExhausted: .creditExhausted, .spendLimit: .creditExhausted,
        .rateLimited: .rateLimited, .overloaded: .rateLimited, .timedOut: .timedOut, .connectionLost: .timedOut,
        .offline: .offline,
        .refused: .refused, .modelUnavailable: .modelUnavailable, .noPermittedEndpoint: .modelUnavailable,
        .truncated: .invalidOutput, .invalidOutput: .invalidOutput, .cancelled: .cancelled,
        .routeChanged: .answeredByAnotherModel, .overLimit: .overLimit, .limitUnchecked: .limitUnchecked,
    ]

    init(_ failure: NativeAIFailure) { self = Self.cloud[failure] ?? .providerFailed }
}

public actor NativeAIRouter: NativeAnalysisModel, NativeCaptureCloudRouting {
    private let preferences: any NativeAIPreferencesStore
    private let service: any NativeAIService
    private let onDevice: any NativeAnalysisModel
    private let now: @Sendable () -> Date

    public init(
        preferences: any NativeAIPreferencesStore, service: any NativeAIService, onDevice: any NativeAnalysisModel,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.preferences = preferences; self.service = service; self.onDevice = onDevice; self.now = now
    }

    private func read() async -> NativeAIPreferences { (try? await preferences.read()) ?? NativeAIPreferences() }

    public func analysisIsOff() async -> Bool { await read().route == .off }

    public func reviewsBeforeSending() async -> Bool { await read().reviewsBeforeSending }

    public func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness {
        let value = await read()
        switch value.route {
        case .off: return .unavailable(.analysisOff)
        case .onDevice: return await onDevice.readiness(language: language)
        case .cloud(let provider):
            guard let cloud = value.cloud else { return .unavailable(.cloudNotConfigured) }
            let catalog: NativeAIModelCatalog
            do { catalog = try await currentCatalog(provider) } catch {
                return .unavailable(error)
            }
            guard let listed = catalog.models.first(where: { $0.id == cloud.model }) else {
                return .unavailable(.modelUnavailable)
            }
            return .available(
                .init(
                    modelID: cloud.model, contextSize: listed.contextTokens,
                    runtime: provider == .chatGPTPlan ? "ChatGPT plan" : provider.name + " API",
                    provider: provider, keyHandle: cloud.credential.handle, keyOrigin: cloud.credential.origin))
        }
    }

    private func currentCatalog(
        _ provider: NativeAIProvider
    ) async throws(NativeAnalysisFailure) -> NativeAIModelCatalog {
        if let stored = try? await preferences.catalog(for: provider), !stored.isStale(at: now()) { return stored }
        do {
            let fresh = try await service.catalog(provider, at: now())
            try? await preferences.saveCatalog(fresh)
            return fresh
        } catch let failure as NativeAIFailure {
            switch failure {
            case .keyRejected, .permissionDenied, .missingKey:
                throw provider == .chatGPTPlan ? .planUsageUnavailable : .keyRejected
            case .keyStoreUnavailable: throw .cloudNotConfigured
            case .cancelled: throw .cancelled
            default: throw .modelListOutdated
            }
        } catch is CancellationError {
            throw .cancelled
        } catch {
            throw .modelListOutdated
        }
    }

    public func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection {
        try await route(input, partial: nil)
    }

    public func converse(
        _ input: NativeConversationInput,
        partial: @escaping @Sendable ([NativeConversationReply.Sentence]) async -> Void
    ) async throws -> NativeAnalysisSelection {
        try await route(input, partial: partial)
    }

    private func route(
        _ input: NativeConversationInput, partial: (@Sendable ([NativeConversationReply.Sentence]) async -> Void)?
    ) async throws -> NativeAnalysisSelection {
        guard let provider = input.provider else {
            guard let partial else { return try await onDevice.converse(input) }
            return try await onDevice.converse(input, partial: partial)
        }
        let cloud = await read().cloud
        guard let cloud, cloud.provider == provider, cloud.model == input.modelID,
            cloud.credential.handle == input.credentialHandle
        else {
            throw NativeAnalysisFailure.routeChanged
        }
        return try await CloudAnalysisModel(service: service).converse(input, provider: provider, partial: partial)
    }

    public func pricing(model: String, provider: NativeAIProvider) async -> NativeAIPricing? {
        NativeAIPriceList.pricing(
            provider: provider, model: model, catalog: try? await preferences.catalog(for: provider))
    }

    public func current() async -> NativeCaptureCloudRoute? {
        let value = await read()
        guard value.route != .off, value.route.provider != .chatGPTPlan else { return nil }
        let ready = NativeAIProvider.allCases.filter {
            $0 != .chatGPTPlan && value.credentials[$0] != nil && value.models[$0] != nil
        }
        guard let provider = value.route.provider.flatMap({ ready.contains($0) ? $0 : nil }) ?? ready.first,
            let model = value.models[provider], let credential = value.credentials[provider]
        else { return nil }
        let catalog = try? await preferences.catalog(for: provider)
        let listed = catalog?.models.first { $0.id == model }
        let recipient = NativeCaptureRecipient(
            name: provider.name, payer: provider.name, provider: provider, model: model,
            credential: credential, retainsData: listed?.requiresRetention,
            pricing: NativeAIPriceList.pricing(provider: provider, model: model, catalog: catalog))
        let extractor = CloudCaptureExtractor(
            service: service, provider: provider, model: model, credentialHandle: credential.handle)
        let count: (@Sendable (NativeCaptureInput) async throws -> Int?)? =
            provider.countsTokens ? { @Sendable input in try await extractor.countInputTokens(input) } : nil
        return .init(
            recipient: recipient, reviewsBeforeSending: value.reviewsBeforeSending, extractor: extractor,
            isDefault: value.route == .cloud(provider),
            countTokens: count)
    }
}
