public import Foundation

/// One model that a provider lists. Catalog presence is not proof of account permission.
public struct NativeAIModelDescriptor: Hashable, Sendable, Codable, Identifiable {
    public let id: String
    public let displayName: String
    public let contextTokens: Int?
    /// The provider must report a retention requirement, for example a model that keeps data for 30 days.
    public let requiresRetention: Bool
    /// Prices as the exact decimal text of US dollars per token, when the catalog reports them.
    public let promptPriceUSD: String?
    public let completionPriceUSD: String?

    public init(
        id: String, displayName: String, contextTokens: Int? = nil, requiresRetention: Bool = false,
        promptPriceUSD: String? = nil, completionPriceUSD: String? = nil
    ) {
        self.id = id; self.displayName = displayName; self.contextTokens = contextTokens
        self.requiresRetention = requiresRetention
        self.promptPriceUSD = promptPriceUSD; self.completionPriceUSD = completionPriceUSD
    }
}

/// The models of one provider that support structured output, with the time of the read.
public struct NativeAIModelCatalog: Hashable, Sendable, Codable {
    public static let freshness: TimeInterval = 7 * 24 * 60 * 60
    public let provider: NativeAIProvider
    public let models: [NativeAIModelDescriptor]
    public let fetchedAt: Date

    public init(provider: NativeAIProvider, models: [NativeAIModelDescriptor], fetchedAt: Date) {
        self.provider = provider
        self.models = models.sorted { $0.id < $1.id }
        self.fetchedAt = fetchedAt
    }

    public func isStale(at instant: Date) -> Bool { instant.timeIntervalSince(fetchedAt) > Self.freshness }

    /// The default model when the catalog lists it, otherwise nothing: the person chooses.
    public var defaultModel: String? {
        provider.defaultModel.flatMap { id in models.contains { $0.id == id } ? id : nil }
    }
}
