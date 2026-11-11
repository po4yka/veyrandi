public import Foundation
public import VeyrandiCore

/// What an answer was checked against. The model writes no number, so no amount is ever corrected: each amount
/// is a value that the app calculated.
public enum NativeAnalysisProvenance: Hashable, Sendable {
    case checked(records: Int)
}

/// The facts behind an answer: its periods, cutoff, coverage, warnings and model.
public struct NativeConversationDetails: Hashable, Sendable {
    public enum Warning: Hashable, Sendable {
        /// A value of either period is missing or rounded, so the totals are approximate.
        case approximate
        /// The scope holds no spending record.
        case noRecords
        /// Categories past the model limit are not sent.
        case categoriesLeftOut(Int)
    }

    public let period: FinancialDateRange
    public let previous: FinancialDateRange
    public let cutoff: FinancialDate
    public let capturedAt: Date
    public let currency: Currency
    /// True when accounts in several currencies were converted at the rates of Settings.
    public let converted: Bool
    public let recordsRead: Int
    /// The items of each Data scope domain that the run read.
    public let domains: [NativeConversationDomain: Int]
    public let warnings: [Warning]
    public let modelID: String
    public let provider: NativeAIProvider?
}

/// The immutable facts of one run, for its detail page.
public struct NativeAnalysisRunInspection: Hashable, Sendable {
    public enum Payer: Hashable, Sendable {
        /// The device route has no charge.
        case nobody
        /// A cloud route charges the person's own provider account.
        case yourAccount(NativeAIProvider)
    }

    public let question: String
    public let accounts: [String]
    /// The place of the run in its conversation, from 1.
    public let turn: Int
    public let turns: Int
    public let details: NativeConversationDetails
    public let recipients: [NativeAIProvider]
    public let payer: Payer
}

/// Why an answer may no longer match what the page would ask now.
public enum NativeAnalysisStaleness: Hashable, Sendable {
    case current, recordsChanged, earlierScope
}

public extension NativeAnalysisPrepared {
    /// The distinct spending records of both periods and the records that the run sent.
    var recordsRead: Int {
        var events = Set(spending.categories.flatMap(\.events))
        events.formUnion(conversation.records.map(\.event))
        return events.count
    }

    var details: NativeConversationDetails {
        var warnings: [NativeConversationDetails.Warning] = []
        if !spending.complete { warnings.append(.approximate) }
        if recordsRead == 0 { warnings.append(.noRecords) }
        let leftOut = spending.categories.count - NativeSpendingFacts.modelLimit
        if leftOut > 0 { warnings.append(.categoriesLeftOut(leftOut)) }
        var domains: [NativeConversationDomain: Int] = [:]
        for domain in request.domains {
            domains[domain] =
                switch domain {
                case .budgets: conversation.budgets.count
                case .subscriptions: conversation.subscriptions.count
                case .planned: conversation.planned.count
                }
        }
        return .init(
            period: spending.window.current, previous: spending.window.previous, cutoff: request.cutoff,
            capturedAt: capturedAt, currency: spending.currency,
            converted: !request.spending.rates.isEmpty
                && Set(facts.map(\.unit.currency)).count > 1,
            recordsRead: recordsRead, domains: domains, warnings: warnings, modelID: model.modelID,
            provider: model.provider)
    }

    /// The records check of a history detail.
    func staleness(basis: CalculationReadBasis?) -> NativeAnalysisStaleness {
        source == basis ? .current : .recordsChanged
    }

    /// The check of the Ask AI page: a scope that differs from the run's comes first.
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
    /// The footer of a checked answer with a claim. A scope without records has none.
    var provenance: NativeAnalysisProvenance? {
        guard let answer, !answer.sentences.isEmpty, prepared.recordsRead > 0 else { return nil }
        return .checked(records: prepared.recordsRead)
    }

    /// The detail of this run; `thread` holds the runs of its conversation.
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

/// A cloud request that the person reviewed and sent. With the review switch of Settings off, a later question on
/// the same route, key, scope and price date sends without a new review; any change opens the review again.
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

    /// Nil on the device route, which sends nothing.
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

    /// The device route never reviews. A cloud route reviews each request while the switch is on, and otherwise
    /// when no approval covers the request.
    public static func needsReview(
        _ prepared: NativeAnalysisPrepared, pricing: NativeAIPricing?, reviewsBeforeSending: Bool,
        approval: Self?
    ) -> Bool {
        guard prepared.model.provider != nil else { return false }
        return reviewsBeforeSending || approval?.covers(prepared, pricing: pricing) != true
    }
}
