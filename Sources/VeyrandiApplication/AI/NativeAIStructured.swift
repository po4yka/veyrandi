public import Foundation

/// A strict JSON schema: every property is required and no other property is allowed, the shape that the
/// structured output of every provider accepts. Array length keywords are not used, because providers support
/// them differently; the caller limits counts after it decodes the answer.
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

/// One request for JSON that matches a schema. The input is quoted data; the instructions say so.
public struct NativeAIStructuredRequest: Hashable, Sendable {
    /// Reasoning models count hidden reasoning against this limit, so it leaves room beyond the short answer.
    public static let outputTokens = 8_192
    public let model: String
    public let instructions: String
    public let input: String
    public let schemaName: String
    public let schema: NativeJSONSchema
    public let maxOutputTokens: Int
    public init(
        model: String, instructions: String, input: String, schemaName: String, schema: NativeJSONSchema,
        maxOutputTokens: Int = NativeAIStructuredRequest.outputTokens
    ) {
        self.model = model; self.instructions = instructions; self.input = input
        self.schemaName = schemaName; self.schema = schema; self.maxOutputTokens = maxOutputTokens
    }
}

extension NativeAIStructuredRequest {
    /// The input size of the upper estimate: every byte of the instructions, the schema and the input counts as one
    /// token. The limit check and the estimate on screen both use it, so a request whose shown bound fits the
    /// limit is not refused.
    public var estimateBytes: Int {
        instructions.utf8.count + ((try? JSONEncoder().encode(schema).count) ?? 0) + input.utf8.count
    }
}

/// Reported usage. A local estimate is never presented as the provider charge.
public struct NativeAIUsage: Hashable, Sendable {
    /// The reported usage, or nil when the response reports none of its fields.
    public static func reported(inputTokens: Int?, outputTokens: Int?, costUSD: String? = nil) -> Self? {
        guard inputTokens != nil || outputTokens != nil || costUSD != nil else { return nil }
        return .init(inputTokens: inputTokens, outputTokens: outputTokens, reportedCostUSD: costUSD)
    }

    public let inputTokens: Int?
    public let outputTokens: Int?
    /// The charge that the provider reported, as its exact decimal text in US dollars, when it reports one.
    public let reportedCostUSD: String?
    /// The charge of the reported tokens at dated prices, when the provider reports no charge.
    public private(set) var calculatedCostUSD: Decimal?
    /// The prices of `calculatedCostUSD`.
    public private(set) var calculatedFrom: NativeAIPricing?
    public init(inputTokens: Int?, outputTokens: Int?, reportedCostUSD: String? = nil) {
        self.inputTokens = inputTokens; self.outputTokens = outputTokens; self.reportedCostUSD = reportedCostUSD
    }

    /// This usage with its charge calculated at the prices, when the provider reported no charge.
    public func priced(_ pricing: NativeAIPricing?) -> Self {
        guard reportedCostUSD == nil, let pricing, let charge = pricing.charge(of: self)
        else { return self }
        var value = self
        value.calculatedCostUSD = charge; value.calculatedFrom = pricing
        return value
    }

    /// The reported charge as an exact decimal, when the provider reports one.
    public var reportedChargeUSD: Decimal? { NativeAIPricing.decimal(reportedCostUSD) }

    /// The reported charge, else the calculated charge.
    public var chargeUSD: Decimal? { reportedChargeUSD ?? calculatedCostUSD }
}

public struct NativeAIStructuredResponse: Hashable, Sendable {
    /// The JSON text of a complete answer. A truncated or refused answer never reaches this type.
    public let json: Data
    public let returnedModel: String?
    /// The endpoint that served a routed request, when the router reports it.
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

/// Provider failures that the person can act on. None of them switches to another route.
public enum NativeAIFailure: String, Error, Hashable, Sendable {
    case missingKey, keyRejected, permissionDenied, creditExhausted, spendLimit, rateLimited, overloaded
    case timedOut, offline, modelUnavailable, refused, truncated, noPermittedEndpoint, invalidOutput
    case requestRejected, serverError, routeChanged, cancelled, signInFailed, keyStoreUnavailable
    /// The connection failed after the request may have left the device. `offline` means that nothing was sent.
    case connectionLost
    /// The upper estimate of the request would take this month's spend over the person's limit. Nothing was sent.
    case overLimit
    /// A limit is set, but the model has no dated price or the month's spend could not be read. Nothing was sent.
    case limitUnchecked

    /// Only a short wait can help. A key, credit, spend, policy, refusal, or unknown failure never retries.
    /// A server error is not transient: its charge is unknown, so a second send could be a second charge.
    public var isTransient: Bool { [.rateLimited, .overloaded].contains(self) }

    /// The request may have reached the provider, so a charge is possible and unknown.
    public var chargeUnknown: Bool { [.timedOut, .connectionLost, .serverError, .truncated, .refused].contains(self) }

    /// The provider may have charged the request: it answered or may have answered before the failure.
    /// A changed route is found in a complete, paid answer.
    public var mayHaveCharge: Bool { chargeUnknown || [.invalidOutput, .cancelled, .routeChanged].contains(self) }
}

/// What a key check shows. OpenRouter also reports the limit of the key.
public struct NativeAIAccountFacts: Hashable, Sendable {
    public let suffix: String
    public let limitUSD: String?
    public let remainingUSD: String?
    /// Everything that the key has spent, as the provider reports it. OpenRouter only.
    public let usageUSD: String?
    public init(suffix: String, limitUSD: String? = nil, remainingUSD: String? = nil, usageUSD: String? = nil) {
        self.suffix = suffix; self.limitUSD = limitUSD; self.remainingUSD = remainingUSD; self.usageUSD = usageUSD
    }
}

/// The cloud boundary. Keys never leave the adapter: the caller passes only the provider.
public protocol NativeAIService: Sendable {
    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider
    ) async throws -> NativeAIStructuredResponse
    /// The same generation, streamed: `partial` receives the answer text received so far. Only the returned
    /// response is complete and checked.
    func generate(
        _ request: NativeAIStructuredRequest, provider: NativeAIProvider,
        partial: @escaping @Sendable (String) async -> Void
    ) async throws -> NativeAIStructuredResponse
    /// Validates the key with a read that costs nothing and stores it only after the read succeeds.
    func connect(key: String, provider: NativeAIProvider) async throws -> NativeAIAccountFacts
    func account(_ provider: NativeAIProvider) async throws -> NativeAIAccountFacts
    func removeKey(_ provider: NativeAIProvider) async throws
    func catalog(_ provider: NativeAIProvider, at instant: Date) async throws -> NativeAIModelCatalog
    /// Exchanges an OpenRouter sign-in code for a key and stores it like a pasted key.
    func exchangeOpenRouterCode(_ code: String, verifier: String) async throws -> NativeAIAccountFacts
    /// The input tokens of a request as the provider counts them, without a model run, or nil when the provider
    /// has no count. The count request sends the same data to the same provider.
    func countInputTokens(_ request: NativeAIStructuredRequest, provider: NativeAIProvider) async throws -> Int?
}

extension NativeAIService {
    /// A service without a stream answers once.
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
