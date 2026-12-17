public import Foundation
public import VeyrandiCore

public enum NativeAIProvider: String, CaseIterable, Hashable, Sendable, Codable {
    case openAI = "openai"
    case chatGPTPlan = "chatgpt-plan"
    case anthropic
    case openRouter = "openrouter"

    public var serviceID: String { self == .chatGPTPlan ? Self.openAI.rawValue : rawValue }
    public var recipientName: String { self == .chatGPTPlan ? "OpenAI" : name }

    public var route: ServiceRoute { self == .openRouter ? .providerHosted : .direct }

    public var apiHost: String {
        switch self {
        case .openAI, .chatGPTPlan: "api.openai.com"
        case .anthropic: "api.anthropic.com"
        case .openRouter: "openrouter.ai"
        }
    }

    public var keyPage: URL? {
        switch self {
        case .openAI: URL(string: "https://platform.openai.com/api-keys")
        case .anthropic: URL(string: "https://console.anthropic.com/settings/keys")
        case .openRouter: URL(string: "https://openrouter.ai/settings/keys")
        case .chatGPTPlan: nil
        }
    }

    public var countsTokens: Bool { self != .openRouter && self != .chatGPTPlan }

    public var name: String {
        switch self {
        case .chatGPTPlan: "ChatGPT"
        case .openAI: "OpenAI"
        case .anthropic: "Anthropic"
        case .openRouter: "OpenRouter"
        }
    }

    public var defaultModel: String? {
        switch self {
        case .openAI: "gpt-6.1-terra"
        case .anthropic: "claude-haiku-5-5"
        case .openRouter, .chatGPTPlan: nil
        }
    }

    public func upstreamAuthor(model: String) -> String? {
        guard self == .openRouter else { return nil }
        return model.split(separator: "/").first.map(String.init) ?? "unknown"
    }

    public func recipients(model: String) -> Set<String> {
        guard let author = upstreamAuthor(model: model) else { return [serviceID] }
        return [serviceID, "upstream:" + author]
    }
}

public enum NativeAIRoute: Hashable, Sendable {
    case off, onDevice
    case cloud(NativeAIProvider)

    public var provider: NativeAIProvider? {
        if case .cloud(let provider) = self { provider } else { nil }
    }
}

public enum NativeAIKeyOrigin: String, Hashable, Sendable, Codable { case pasted, signIn }

public struct NativeAICredentialStatus: Hashable, Sendable {
    public let handle: UUID
    public let suffix: String
    public let origin: NativeAIKeyOrigin
    public let validatedAt: Date
    public init(handle: UUID = UUID(), suffix: String, origin: NativeAIKeyOrigin, validatedAt: Date) {
        self.handle = handle; self.suffix = suffix; self.origin = origin; self.validatedAt = validatedAt
    }
}

public struct NativeAIPreferences: Hashable, Sendable {
    public var route: NativeAIRoute
    public var models: [NativeAIProvider: String]
    public var reviewsBeforeSending: Bool
    public var credentials: [NativeAIProvider: NativeAICredentialStatus]
    public var reviews: [NativeAIReviewPolicy]
    public var monthlyLimitUSD: Decimal?
    public let revision: Revision

    public init(
        route: NativeAIRoute = .onDevice, models: [NativeAIProvider: String] = [:], reviewsBeforeSending: Bool = true,
        credentials: [NativeAIProvider: NativeAICredentialStatus] = [:], reviews: [NativeAIReviewPolicy] = [],
        monthlyLimitUSD: Decimal? = nil, revision: Revision = .initial
    ) {
        self.route = route; self.models = models; self.reviewsBeforeSending = reviewsBeforeSending
        self.credentials = credentials; self.reviews = reviews; self.monthlyLimitUSD = monthlyLimitUSD
        self.revision = revision
    }

    public var cloud: NativeAICloudSelection? {
        guard let provider = route.provider, let credential = credentials[provider],
            let model = models[provider], !model.isEmpty
        else { return nil }
        return .init(provider: provider, model: model, credential: credential)
    }

    public func withRevision(_ revision: Revision) -> Self {
        .init(
            route: route, models: models, reviewsBeforeSending: reviewsBeforeSending, credentials: credentials,
            reviews: reviews, monthlyLimitUSD: monthlyLimitUSD, revision: revision)
    }
}

public struct NativeAICloudSelection: Hashable, Sendable {
    public let provider: NativeAIProvider
    public let model: String
    public let credential: NativeAICredentialStatus
    public init(provider: NativeAIProvider, model: String, credential: NativeAICredentialStatus) {
        self.provider = provider; self.model = model; self.credential = credential
    }
    public var recipients: Set<String> { provider.recipients(model: model) }
}

public protocol NativeAIPreferencesStore: Sendable {
    func read() async throws -> NativeAIPreferences
    func save(_ value: NativeAIPreferences, expectedRevision: Revision) async throws -> NativeAIPreferences
    func catalog(for provider: NativeAIProvider, matching handle: UUID?) async throws -> NativeAIModelCatalog?
    func saveCatalog(_ catalog: NativeAIModelCatalog) async throws -> NativeAIModelCatalog
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) async throws -> NativeAIUsageTotal?
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) async throws
    func hold(
        _ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth, limit: Decimal
    ) async throws -> Bool
    func recordUnknownCharge(
        approximateUSD: Decimal?, provider: NativeAIProvider, month: NativeAIUsageMonth
    ) async throws
    func release(_ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth) async throws
}
