public import Foundation
public import VeyrandiCore

public enum NativeAnalysisProvenance: Hashable, Sendable {
    case checked(records: Int)
}

public struct NativeConversationDetails: Hashable, Sendable {
    public enum Warning: Hashable, Sendable {
        case approximate
        case noRecords
        case categoriesLeftOut(Int)
    }

    public let period: FinancialDateRange
    public let previous: FinancialDateRange?
    public let cutoff: FinancialDate
    public let capturedAt: Date
    public let currency: Currency
    public let converted: Bool
    public let recordsRead: Int
    public let domains: [NativeConversationDomain: Int]
    public let warnings: [Warning]
    public let modelID: String
    public let provider: NativeAIProvider?
}

public struct NativeAnalysisRunInspection: Hashable, Sendable {
    public enum Payer: Hashable, Sendable {
        case nobody
        case yourAccount(NativeAIProvider)
    }

    public let question: String
    public let accounts: [String]
    public let turn: Int
    public let turns: Int
    public let details: NativeConversationDetails
    public let recipients: [NativeAIProvider]
    public let payer: Payer
}

public enum NativeAnalysisStaleness: Hashable, Sendable {
    case current, recordsChanged, earlierScope
}

public extension NativeAnalysisPrepared {
    var recordsRead: Int {
        var events = Set(spending.categories.flatMap(\.events))
        events.formUnion(conversation.records.map(\.event))
        return events.count
    }

    var details: NativeConversationDetails {
        var warnings: [NativeConversationDetails.Warning] = []
        if !spending.complete { warnings.append(.approximate) }
        if recordsRead == 0 && request.spending.period.requiresAccounts { warnings.append(.noRecords) }
        let leftOut = spending.categories.count - NativeSpendingFacts.modelLimit
        if leftOut > 0 { warnings.append(.categoriesLeftOut(leftOut)) }
        var domains: [NativeConversationDomain: Int] = [:]
        for domain in request.domains {
            domains[domain] =
                switch domain {
                case .budgets: conversation.budgets.count
                case .subscriptions: spending.forecast?.subscriptions ?? conversation.subscriptions.count
                case .planned: conversation.planned.count
                }
        }
        return .init(
            period: spending.window.current, previous: spending.window.previous, cutoff: request.cutoff,
            capturedAt: capturedAt, currency: spending.currency,
            converted: spending.converted,
            recordsRead: recordsRead, domains: domains, warnings: warnings, modelID: model.modelID,
            provider: model.provider)
    }

    func staleness(basis: CalculationReadBasis?) -> NativeAnalysisStaleness {
        source == basis ? .current : .recordsChanged
    }

    func staleness(
        basis: CalculationReadBasis?, units: Set<EntityID<AccountUnit>>, period: NativeSpendingRequest.Period,
        domains: Set<NativeConversationDomain>
    ) -> NativeAnalysisStaleness {
        guard request.selectedUnits == units, request.spending.period == period, request.domains == domains else {
            return .earlierScope
        }
        return staleness(basis: basis)
    }
}

public extension NativeAnalysisRecord {
    var provenance: NativeAnalysisProvenance? {
        guard let answer, !answer.sentences.isEmpty, prepared.recordsRead > 0 else { return nil }
        return .checked(records: prepared.recordsRead)
    }

    func inspection(thread: [NativeAnalysisRecord]) -> NativeAnalysisRunInspection {
        let conversation = prepared.request.run.conversation.id
        let turns = thread.filter { $0.prepared.request.run.conversation.id == conversation }
            .sorted { $0.prepared.capturedAt < $1.prepared.capturedAt }
        let index = turns.firstIndex { $0.prepared.request.run.id == prepared.request.run.id }
        return .init(
            question: prepared.request.conversation.question, accounts: prepared.facts.map(\.accountName),
            turn: (index ?? turns.count) + 1, turns: max(turns.count, 1), details: prepared.details,
            recipients: prepared.model.provider.map { [$0] } ?? [],
            payer: prepared.model.provider.map { .yourAccount($0) } ?? .nobody)
    }
}

public struct NativeAnalysisApproval: Hashable, Sendable {
    private let modelID: String
    private let provider: NativeAIProvider
    private let keyHandle: UUID?
    private let space: SpaceID
    private let units: Set<EntityID<AccountUnit>>
    private let period: NativeSpendingRequest.Period
    private let currency: Currency?
    private let domains: Set<NativeConversationDomain>
    private let language: NativeAnalysisLanguage
    private let priceDate: Date?

    public init?(_ prepared: NativeAnalysisPrepared, pricing: NativeAIPricing?) {
        guard let provider = prepared.model.provider else { return nil }
        let request = prepared.request
        modelID = prepared.model.modelID; self.provider = provider; keyHandle = prepared.model.keyHandle
        space = prepared.source.spaceID; units = request.selectedUnits; period = request.spending.period
        currency = request.spending.currency; domains = request.domains; language = request.language
        priceDate = pricing?.listedAt
    }

    public func covers(_ prepared: NativeAnalysisPrepared, pricing: NativeAIPricing?) -> Bool {
        Self(prepared, pricing: pricing) == self
    }

    public static func needsReview(
        _ prepared: NativeAnalysisPrepared, pricing: NativeAIPricing?, reviewsBeforeSending: Bool,
        approval: Self?
    ) -> Bool {
        if prepared.request.spending.period.workComparison != nil { return true }
        guard prepared.model.provider != nil else { return false }
        return reviewsBeforeSending || approval?.covers(prepared, pricing: pricing) != true
    }
}
