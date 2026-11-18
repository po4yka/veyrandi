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
    /// The usage that a cloud provider reported, kept with the result.
    let inputTokens: Int?
    let outputTokens: Int?
    let reportedCostUSD: String?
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
        inputTokens = value.selection?.usage?.inputTokens; outputTokens = value.selection?.usage?.outputTokens
        reportedCostUSD = value.selection?.usage?.reportedCostUSD
        estimateUSD = prepared.estimateUSD.map { "\($0)" }
        failure = value.failure?.rawValue; revision = value.revision.rawValue
    }
    private var usage: NativeAIUsage? {
        guard inputTokens != nil || outputTokens != nil || reportedCostUSD != nil else { return nil }
        let usage = NativeAIUsage(
            inputTokens: inputTokens, outputTokens: outputTokens, reportedCostUSD: reportedCostUSD)
        // A calculated charge is not stored: it comes again from the dated price table of the same model.
        return usage.priced(
            provider.flatMap(NativeAIProvider.init(rawValue:)).flatMap {
                NativeAIPriceList.pricing(provider: $0, model: model)
            })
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
            selection: reply.map { .init(reply: $0.value(), usage: usage) },
            failure: decodedFailure, revision: .init(revision))
        try record.validate()
        return record
    }
}
