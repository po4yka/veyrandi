public import Foundation

public indirect enum NativeJSONSchema: Hashable, Sendable, Encodable {
    public struct Property: Hashable, Sendable {
        public let name: String
        public let schema: NativeJSONSchema
        public init(_ name: String, _ schema: NativeJSONSchema) { self.name = name; self.schema = schema }
    }

    case string(oneOf: [String]?)
    case boolean
    case array(NativeJSONSchema)
    case object([Property])

    public static var string: Self { .string(oneOf: nil) }

    private enum Keys: String, CodingKey {
        case type, `enum`, items, properties, required, additionalProperties
    }

    private struct Name: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init(_ value: String) { stringValue = value }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: Keys.self)
        switch self {
        case .string(let values):
            try container.encode("string", forKey: .type)
            if let values { try container.encode(values, forKey: .enum) }
        case .boolean:
            try container.encode("boolean", forKey: .type)
        case .array(let items):
            try container.encode("array", forKey: .type)
            try container.encode(items, forKey: .items)
        case .object(let properties):
            try container.encode("object", forKey: .type)
            var nested = container.nestedContainer(keyedBy: Name.self, forKey: .properties)
            for property in properties { try nested.encode(property.schema, forKey: Name(property.name)) }
            try container.encode(properties.map(\.name), forKey: .required)
            try container.encode(false, forKey: .additionalProperties)
        }
    }
}

public struct NativeAIStructuredRequest: Hashable, Sendable {
    public static let outputTokens = 8_192
    public let model: String
    public let instructions: String
    public let input: String
    public let schemaName: String
    public let schema: NativeJSONSchema
    public let credentialHandle: UUID?
    public let maxOutputTokens: Int
    public init(
        model: String, instructions: String, input: String, schemaName: String, schema: NativeJSONSchema,
        maxOutputTokens: Int = NativeAIStructuredRequest.outputTokens, credentialHandle: UUID? = nil
    ) {
        self.model = model; self.instructions = instructions; self.input = input
        self.credentialHandle = credentialHandle
        self.schemaName = schemaName; self.schema = schema; self.maxOutputTokens = maxOutputTokens
    }
}

extension NativeAIStructuredRequest {
    private var schemaBytes: Int {
        do {
            return try JSONEncoder().encode(schema).count
        } catch {
            NativeFailureLog.record("AI request schema size", error)
            return 0
        }
    }

    public var estimateBytes: Int {
        instructions.utf8.count + schemaBytes + input.utf8.count
    }
}

public struct NativeAIUsage: Hashable, Sendable {
    public static func reported(inputTokens: Int?, outputTokens: Int?, costUSD: String? = nil) -> Self? {
        guard inputTokens != nil || outputTokens != nil || costUSD != nil else { return nil }
        return .init(inputTokens: inputTokens, outputTokens: outputTokens, reportedCostUSD: costUSD)
    }

    public let inputTokens: Int?
    public let outputTokens: Int?
    public let reportedCostUSD: String?
    public private(set) var calculatedCostUSD: Decimal?
    public private(set) var calculatedFrom: NativeAIPricing?
    public init(inputTokens: Int?, outputTokens: Int?, reportedCostUSD: String? = nil) {
        self.inputTokens = inputTokens; self.outputTokens = outputTokens; self.reportedCostUSD = reportedCostUSD
    }

    public func priced(_ pricing: NativeAIPricing?) -> Self {
        guard reportedCostUSD == nil, let pricing, let charge = pricing.charge(of: self)
        else { return self }
        var value = self
        value.calculatedCostUSD = charge; value.calculatedFrom = pricing
        return value
    }

    public var reportedChargeUSD: Decimal? { NativeAIPricing.decimal(reportedCostUSD) }

    public var chargeUSD: Decimal? { reportedChargeUSD ?? calculatedCostUSD }
}

public struct NativeAIStructuredResponse: Hashable, Sendable {
    public let json: Data
    public let returnedModel: String?
    public let upstream: String?
    public var usage: NativeAIUsage?
    public let requestID: String?
    public init(
        json: Data, returnedModel: String?, upstream: String? = nil, usage: NativeAIUsage? = nil,
        requestID: String? = nil
    ) {
        self.json = json; self.returnedModel = returnedModel; self.upstream = upstream
        self.usage = usage; self.requestID = requestID
    }
}

public enum NativeAIFailure: String, Error, Hashable, Sendable {
    case missingKey, keyRejected, permissionDenied, creditExhausted, spendLimit, rateLimited, overloaded
    case timedOut, offline, modelUnavailable, refused, truncated, noPermittedEndpoint, invalidOutput
    case requestRejected, serverError, routeChanged, cancelled, signInFailed, keyStoreUnavailable
    case cancelledBeforeSend, keyProviderMismatch, incompleteCatalog
    case connectionLost
    case overLimit
    case limitUnchecked

    public var isTransient: Bool { [.rateLimited, .overloaded].contains(self) }

    public var chargeUnknown: Bool { [.timedOut, .connectionLost, .serverError, .truncated, .refused].contains(self) }

    public var mayHaveCharge: Bool { chargeUnknown || [.invalidOutput, .cancelled, .routeChanged].contains(self) }
}

public struct NativeAIAccountFacts: Hashable, Sendable {
    public let suffix: String
    public let limitUSD: String?
    public let remainingUSD: String?
    public let usageUSD: String?
    public var verifiedCatalog: NativeAIModelCatalog?
    public init(suffix: String, limitUSD: String? = nil, remainingUSD: String? = nil, usageUSD: String? = nil) {
        self.suffix = suffix; self.limitUSD = limitUSD; self.remainingUSD = remainingUSD; self.usageUSD = usageUSD
    }
}

public protocol NativeAIService: Sendable {
    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> NativeAIStructuredResponse
    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider,
        partial: @escaping @Sendable (String) async -> Void
    ) async throws -> NativeAIStructuredResponse
    func connect(key: String, provider: NativeAIProvider, handle: UUID) async throws -> NativeAIAccountFacts
    func account(_ provider: NativeAIProvider) async throws -> NativeAIAccountFacts
    func account(_ provider: NativeAIProvider, matching handle: UUID) async throws -> NativeAIAccountFacts
    func storedHandles(_ provider: NativeAIProvider) async throws -> Set<UUID>
    func removeKey(_ provider: NativeAIProvider, handle: UUID) async throws
    func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) async throws -> NativeAIModelCatalog
    func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) async throws -> NativeAIAccountFacts
    func countInputTokens(_ request: NativeAIStructuredRequest, provider: NativeAIProvider) async throws -> Int?
}

extension NativeAIService {
    public func account(_ provider: NativeAIProvider, matching handle: UUID) async throws -> NativeAIAccountFacts {
        throw NativeAIFailure.routeChanged
    }

    public func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider,
        partial: @escaping @Sendable (String) async -> Void
    ) async throws -> NativeAIStructuredResponse {
        try await generate(request, provider: provider)
    }

    public func countInputTokens(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> Int? { nil }
}
