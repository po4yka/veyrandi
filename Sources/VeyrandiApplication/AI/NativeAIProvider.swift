public import Foundation
public import VeyrandiCore

/// A cloud model service that the person pays with their own account. The app never holds a publisher key.
public enum NativeAIProvider: String, CaseIterable, Hashable, Sendable, Codable {
    case openAI = "openai"
    case anthropic
    case openRouter = "openrouter"

    public var serviceID: String { rawValue }

    /// OpenAI and Anthropic receive the request themselves. OpenRouter forwards it to another endpoint.
    public var route: ServiceRoute { self == .openRouter ? .providerHosted : .direct }

    /// OpenAI and Anthropic count input tokens without a model run. OpenRouter has no count endpoint.
    public var countsTokens: Bool { self != .openRouter }

    /// The brand name. It is the same in every language.
    public var name: String {
        switch self {
        case .openAI: "OpenAI"
        case .anthropic: "Anthropic"
        case .openRouter: "OpenRouter"
        }
    }

    /// A default is used only when the live catalog lists it. OpenRouter has no default: the person chooses.
    public var defaultModel: String? {
        switch self {
        case .openAI: "gpt-6.1-terra"
        case .anthropic: "claude-haiku-5-5"
        case .openRouter: nil
        }
    }

    /// The author of the model that receives a forwarded request, or nil when the provider itself receives it.
    public func upstreamAuthor(model: String) -> String? {
        guard self == .openRouter else { return nil }
        return model.split(separator: "/").first.map(String.init) ?? "unknown"
    }

    /// Every service that receives the request. OpenRouter forwards it to an endpoint that serves the model of
    /// this author; that endpoint can be another host.
    public func recipients(model: String) -> Set<String> {
        guard let author = upstreamAuthor(model: model) else { return [serviceID] }
        return [serviceID, "upstream:" + author]
    }
}

/// Where AI work runs. A changed route never applies to a request that was already reviewed.
public enum NativeAIRoute: Hashable, Sendable {
    case off, onDevice
    case cloud(NativeAIProvider)

    public var provider: NativeAIProvider? {
        if case .cloud(let provider) = self { provider } else { nil }
    }
}

public enum NativeAIKeyOrigin: String, Hashable, Sendable, Codable { case pasted, signIn }

/// What the app shows about a stored key. The key itself stays in the Keychain.
public struct NativeAICredentialStatus: Hashable, Sendable {
    public let handle: UUID
    /// The last four characters, the only part of the key that the app shows.
    public let suffix: String
    public let origin: NativeAIKeyOrigin
    public let validatedAt: Date
    public init(handle: UUID = UUID(), suffix: String, origin: NativeAIKeyOrigin, validatedAt: Date) {
        self.handle = handle; self.suffix = suffix; self.origin = origin; self.validatedAt = validatedAt
    }
}

/// The person's AI choices on this device. They are not part of a data archive, so a restored device asks for
/// keys again.
public struct NativeAIPreferences: Hashable, Sendable {
    public var route: NativeAIRoute
    public var models: [NativeAIProvider: String]
    public var reviewsBeforeSending: Bool
    public var credentials: [NativeAIProvider: NativeAICredentialStatus]
    /// The periodic reviews of every space on this device.
    public var reviews: [NativeAIReviewPolicy]
    /// The most that cloud requests of this device may cost in one calendar month, in US dollars. Nil sets no limit.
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

    /// The cloud route that can run now: a provider with a stored key and a chosen model.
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

/// One resolved cloud route. A request reviewed for this selection runs only on this selection.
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
    func catalog(for provider: NativeAIProvider) async throws -> NativeAIModelCatalog?
    func saveCatalog(_ catalog: NativeAIModelCatalog) async throws
    /// The use of one provider in one month of this device, or nil when nothing was recorded.
    func usageTotal(for provider: NativeAIProvider, month: NativeAIUsageMonth) async throws -> NativeAIUsageTotal?
    func recordUsage(_ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth) async throws
    /// Adds `estimate` to the held amount of the provider's month, only when the charges and held amounts of every
    /// provider in that month plus the estimate stay within `limit`. One critical section, so two sends cannot both
    /// take the last room.
    func hold(
        _ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth, limit: Decimal
    ) async throws -> Bool
    /// Counts a request whose charge stays unknown, with the approximate charge from the key's usage when known.
    func recordUnknownCharge(
        approximateUSD: Decimal?, provider: NativeAIProvider, month: NativeAIUsageMonth
    ) async throws
    /// Removes an estimate that `hold` added.
    func release(_ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth) async throws
}
