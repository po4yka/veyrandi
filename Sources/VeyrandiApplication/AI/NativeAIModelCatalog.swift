public import Foundation

public struct NativeAIModelDescriptor: Hashable, Sendable, Codable, Identifiable {
    public let id: String
    public let displayName: String
    public let contextTokens: Int?
    public let requiresRetention: Bool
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

public struct NativeAIModelCatalog: Hashable, Sendable, Codable {
    public static let freshness: TimeInterval = 7 * 24 * 60 * 60
    public let provider: NativeAIProvider
    public let models: [NativeAIModelDescriptor]
    public let credentialHandle: UUID
    public let fetchedAt: Date

    public init(
        provider: NativeAIProvider, models: [NativeAIModelDescriptor], fetchedAt: Date, credentialHandle: UUID
    ) {
        self.credentialHandle = credentialHandle
        self.provider = provider
        self.models = provider == .chatGPTPlan ? models : models.sorted { $0.id < $1.id }
        self.fetchedAt = fetchedAt
    }

    public func isStale(at instant: Date) -> Bool { instant.timeIntervalSince(fetchedAt) > Self.freshness }

    public func canEnforceLimit(_ limit: Decimal?, for model: String) -> Bool {
        provider == .chatGPTPlan || limit == nil
            || NativeAIPriceList.pricing(provider: provider, model: model, catalog: self) != nil
    }

    public var defaultModel: String? {
        provider.defaultModel.flatMap { id in models.contains { $0.id == id } ? id : nil }
    }
}
