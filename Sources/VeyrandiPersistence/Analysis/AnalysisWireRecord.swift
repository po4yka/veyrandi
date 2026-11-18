import Foundation
import VeyrandiApplication
import VeyrandiCore

struct AnalysisWireBasis: Codable {
    let space: UUID
    let principal: UUID
    let store: UUID
    let generation: UInt64
    let access: UInt64
    init(_ value: CalculationReadBasis) {
        space = value.spaceID.rawValue; principal = value.principal.rawValue; store = value.storeID
        generation = value.storeGeneration.rawValue; access = value.accessRevision.generation.rawValue
    }
    func value() throws -> CalculationReadBasis {
        try .init(
            spaceID: .init(space), principal: .init(principal), storeID: store,
            storeGeneration: .init(generation), accessRevision: .init(spaceID: .init(space), generation: .init(access)))
    }
}

struct AnalysisWireFact: Codable {
    let unit: LedgerWireUnit
    let name: String
    let kind: String
    let money: LedgerWireMoney?
    let deficit: LedgerWireMoney?
    let snapshot: UUID
    init(_ value: NativeAnalysisFact) {
        unit = .init(value.unit); name = value.accountName; deficit = value.deficit.map(LedgerWireMoney.init)
        snapshot = value.snapshotID.rawValue
        switch value.balance {
        case .anchored(let amount): kind = "anchored"; money = .init(amount)
        case .unknownBeforeOpening: kind = "beforeOpening"; money = nil
        case .unavailableOpening: kind = "missingOpening"; money = nil
        }
    }
    func value() throws -> NativeAnalysisFact {
        let balance: BalanceBasis
        switch kind {
        case "anchored":
            guard let money else { throw LedgerPersistenceError.invalidArchive }
            balance = .anchored(try money.value())
        case "beforeOpening":
            guard money == nil else { throw LedgerPersistenceError.invalidArchive }
            balance = .unknownBeforeOpening
        case "missingOpening":
            guard money == nil else { throw LedgerPersistenceError.invalidArchive }
            balance = .unavailableOpening
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            unit: unit.value(), accountName: name, balance: balance, deficit: deficit?.value(),
            snapshotID: .init(snapshot))
    }
}

struct AnalysisWireRecord: Codable {
    /// The conversation turn: what the run sent besides its facts, and the reply as the model wrote it.
    let conversation: AnalysisWireConversation
    let reply: AnalysisWireReply?
    let format: Int
    let request: AnalysisWireRequest
    let source: AnalysisWireBasis
    let facts: [AnalysisWireFact]
    let captured: Date
    let manifest: UUID
    let model: String
    let provider: String?
    let contextSize: Int?
    let runtime: String
    let state: String
    let spending: AnalysisWireSpending
    /// The usage that a cloud provider reported, kept with the result. A usage that reports no field is still a
    /// usage, so its presence is stored apart from its fields. A record with a reply holds it as the usage of that
    /// reply; a record without one holds it as the usage of a reply that was withheld.
    let hasUsage: Bool
    let inputTokens: Int?
    let outputTokens: Int?
    let reportedCostUSD: String?
    /// The prices of a calculated charge. The charge itself comes again from these prices and the token counts.
    let pricing: AnalysisWirePricing?
    /// The upper estimate of the send at the prices of its review, as exact decimal text in US dollars.
    let estimateUSD: String?
    let failure: String?
    let revision: UInt64
    init(_ value: NativeAnalysisRecord) {
        let prepared = value.prepared
        conversation = .init(prepared.conversation)
        reply = value.selection.map { .init($0.reply) }
        format = 1; request = .init(prepared.request); source = .init(prepared.source)
        facts = prepared.facts.map(AnalysisWireFact.init); captured = prepared.capturedAt
        manifest = prepared.manifestID.rawValue; model = prepared.model.modelID
        provider = prepared.model.provider?.rawValue
        contextSize = prepared.model.contextSize; runtime = prepared.model.runtime
        state = AnalysisWireState.name(value.state)
        spending = .init(prepared.spending)
        hasUsage = value.usage != nil
        pricing = value.usage?.calculatedFrom.map(AnalysisWirePricing.init)
        inputTokens = value.usage?.inputTokens; outputTokens = value.usage?.outputTokens
        reportedCostUSD = value.usage?.reportedCostUSD
        estimateUSD = prepared.estimateUSD.map { "\($0)" }
        failure = value.failure?.rawValue; revision = value.revision.rawValue
    }
    private func usage() throws -> NativeAIUsage? {
        guard hasUsage else {
            guard inputTokens == nil, outputTokens == nil, reportedCostUSD == nil, pricing == nil else {
                throw LedgerPersistenceError.invalidArchive
            }
            return nil
        }
        let usage = NativeAIUsage(
            inputTokens: inputTokens, outputTokens: outputTokens, reportedCostUSD: reportedCostUSD)
        guard let pricing else { return usage }
        // The stored prices give the same charge again. The price table of a later app version can differ, and the
        // model list of a provider is not in the table.
        let priced = usage.priced(try pricing.value())
        guard priced.calculatedFrom != nil else { throw LedgerPersistenceError.invalidArchive }
        return priced
    }

    func value() throws -> NativeAnalysisRecord {
        let cloud = try provider.map {
            guard let value = NativeAIProvider(rawValue: $0) else { throw LedgerPersistenceError.invalidArchive }
            return value
        }
        guard format == 1, contextSize.map({ $0 > 0 }) ?? true,
            cloud != nil || model == NativeAnalysisModelInfo.onDeviceModelID,
            !model.isEmpty, !runtime.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { throw LedgerPersistenceError.invalidArchive }
        let decodedFailure: NativeAnalysisFailure?
        if let failure {
            guard let known = NativeAnalysisFailure(rawValue: failure) else {
                throw LedgerPersistenceError.invalidArchive
            }
            decodedFailure = known
        } else {
            decodedFailure = nil
        }
        let estimate = try estimateUSD.map { text -> Decimal in
            guard let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")), !value.isNaN,
                value >= 0, "\(value)" == text
            else { throw LedgerPersistenceError.invalidArchive }
            return value
        }
        let request = try request.value()
        // The key reference of a cloud route is stored once, in the reviewed request.
        let credential = request.authorization.provider.credential
        let basis = try source.value()
        let prepared = try NativeAnalysisPrepared(
            request: request, source: basis, facts: facts.map { try $0.value() },
            capturedAt: captured, manifestID: .init(manifest),
            model: .init(
                modelID: model, contextSize: contextSize, runtime: runtime, provider: cloud,
                keyHandle: credential?.handle,
                keyOrigin: credential.map { $0.authentication == .nativeOAuth ? .signIn : .pasted }),
            spending: spending.value(request: request, spaceID: basis.spaceID),
            conversation: conversation.value(spaceID: basis.spaceID), estimateUSD: estimate)
        let record = try NativeAnalysisRecord(
            prepared: prepared, state: AnalysisWireState.value(state),
            selection: try reply.map { .init(reply: $0.value(), usage: try usage()) },
            failure: decodedFailure, withheldUsage: reply == nil ? try usage() : nil, revision: .init(revision))
        try record.validate()
        return record
    }
}

/// The dated prices of a calculated charge, as exact decimal text in US dollars for one token.
struct AnalysisWirePricing: Codable, Equatable {
    let prompt: String
    let completion: String
    let longThreshold: Int?
    let longPrompt: String?
    let longCompletion: String?
    let listedAt: Date
    let source: String

    init(_ value: NativeAIPricing) {
        prompt = "\(value.standard.prompt)"; completion = "\(value.standard.completion)"
        longThreshold = value.longContext?.threshold
        longPrompt = value.longContext.map { "\($0.rates.prompt)" }
        longCompletion = value.longContext.map { "\($0.rates.completion)" }
        listedAt = value.listedAt
        switch value.source {
        case .modelList: source = "model-list"
        case .priceTable: source = "price-table"
        }
    }

    func value() throws -> NativeAIPricing {
        let long: NativeAIPricing.LongContext?
        switch (longThreshold, longPrompt, longCompletion) {
        case (nil, nil, nil): long = nil
        case (let threshold?, let prompt?, let completion?):
            guard threshold > 0 else { throw LedgerPersistenceError.invalidArchive }
            long = .init(
                threshold: threshold,
                rates: .init(prompt: try Self.price(prompt), completion: try Self.price(completion)))
        default: throw LedgerPersistenceError.invalidArchive
        }
        let origin: NativeAIPricing.Source
        switch source {
        case "model-list": origin = .modelList
        case "price-table": origin = .priceTable
        default: throw LedgerPersistenceError.invalidArchive
        }
        return .init(
            standard: .init(prompt: try Self.price(prompt), completion: try Self.price(completion)),
            longContext: long, listedAt: listedAt, source: origin)
    }

    private static func price(_ text: String) throws -> Decimal {
        guard let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")), !value.isNaN, value >= 0,
            "\(value)" == text
        else { throw LedgerPersistenceError.invalidArchive }
        return value
    }
}
