import Foundation
import VeyrandiCore

struct LedgerWireRepeatingPaymentTerms: Codable {
    let recurrence: LedgerWireSubscriptionRecurrence
    let amount: LedgerWireMoney
    let isEstimate: Bool
    let account: LedgerWireReference
    let category: LedgerWireReference?
    let note: String?
    init(_ value: RepeatingPaymentTerms) {
        recurrence = .init(value.recurrence); amount = .init(value.amount); isEstimate = value.isEstimate
        account = .init(value.account); category = value.category.map(LedgerWireReference.init); note = value.note
    }
    func value() throws -> RepeatingPaymentTerms {
        try .init(
            recurrence: recurrence.value(), amount: amount.value(), isEstimate: isEstimate,
            account: account.value(), category: category?.value(), note: note)
    }
}

struct LedgerWireOccurrenceKey: Codable {
    let rule: LedgerWireReference
    let terms: LedgerWireReference
    let slot: LedgerWireDay
    init(_ value: OccurrenceKey) { rule = .init(value.rule); terms = .init(value.terms); slot = .init(value.slot) }
    func value() throws -> OccurrenceKey { try .init(rule: rule.value(), terms: terms.value(), slot: slot.value()) }
}

struct LedgerWireCalendarOverride: Codable {
    let key: LedgerWireOccurrenceKey
    let dueDate: LedgerWireDay?
    let skipped: Bool
    let amount: LedgerWireMoney?
    init(_ value: CalendarOverride) {
        key = .init(value.key); dueDate = value.dueDate.map(LedgerWireDay.init); skipped = value.skipped
        amount = value.amount.map(LedgerWireMoney.init)
    }
    func value() throws -> CalendarOverride {
        try .init(key: key.value(), dueDate: dueDate?.value(), skipped: skipped, amount: amount?.value())
    }
}

struct LedgerWirePaymentOccurrence: Codable {
    enum Outcome: Codable { case obligation(LedgerWireReference), actual(LedgerWireReference), unsupported }
    let id: UUID
    let metadata: LedgerWireMetadata
    let key: LedgerWireOccurrenceKey
    let outcome: Outcome
    /// The plan accepts only an obligation or an actual, so `value()` rejects anything else on read.
    init(_ value: Occurrence) {
        id = value.id.rawValue; metadata = .init(value.metadata); key = .init(value.key)
        switch value.outcome {
        case .obligation(let reference): outcome = .obligation(.init(reference))
        case .actual(let reference): outcome = .actual(.init(reference))
        default: outcome = .unsupported
        }
    }
    func value() throws -> Occurrence {
        let outcome: OccurrenceOutcome =
            switch self.outcome {
            case .obligation(let reference): .obligation(reference.value())
            case .actual(let reference): .actual(reference.value())
            case .unsupported: throw LedgerPersistenceError.invalidArchive
            }
        return try .init(id: .init(id), metadata: metadata.value(), key: key.value(), outcome: outcome)
    }
}

struct LedgerWirePaymentObligation: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let due: LedgerWireMoney
    let dueDate: LedgerWireDay
    init(_ value: Obligation) {
        id = value.id.rawValue; metadata = .init(value.metadata); due = .init(value.terms.due)
        dueDate = .init(value.terms.dueDate)
    }
    func value() throws -> Obligation {
        try .init(
            id: .init(id), metadata: metadata.value(),
            terms: .init(direction: .payable, due: due.value(), dueDate: dueDate.value()))
    }
}

struct LedgerWirePaymentCoverage: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let obligation: LedgerWireReference
    let component: LedgerWireReference
    /// The part of the obligation that the link settles, in the currency of the obligation.
    let obligationMoney: LedgerWireMoney
    /// The amount of the payment, in its own currency.
    let money: LedgerWireMoney
    /// The rate between the two amounts, when the payment has another currency.
    let rate: LedgerWireRate?
    init(_ value: PaidCoverage) {
        id = value.id.rawValue; metadata = .init(value.metadata); obligation = .init(value.obligation)
        component = .init(value.actualComponent); obligationMoney = .init(value.amounts.obligationMoney)
        money = .init(value.amounts.actualMoney); rate = value.amounts.exchangeRate.map(LedgerWireRate.init)
    }
    func value() throws -> PaidCoverage {
        try .init(
            id: .init(id), metadata: metadata.value(), obligation: obligation.value(),
            actualComponent: component.value(),
            amounts: .init(
                obligationMoney: obligationMoney.value(), actualMoney: money.value(), exchangeRate: rate?.value()))
    }
}

struct LedgerWireRepeatingPayment: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let lastDay: LedgerWireDay?
    let ruleID: UUID
    let ruleMetadata: LedgerWireMetadata
    let ruleName: String
    let ruleTerms: [LedgerWireReference]
    let terms: [LedgerWireRepeatingPaymentTerms]
    let overrides: [LedgerWireCalendarOverride]
    let occurrences: [LedgerWirePaymentOccurrence]
    let obligations: [LedgerWirePaymentObligation]
    let coverage: [LedgerWirePaymentCoverage]
    init(_ value: RepeatingPaymentPlan) {
        id = value.payment.id.rawValue; metadata = .init(value.payment.metadata)
        lastDay = value.payment.lastDay.map(LedgerWireDay.init)
        ruleID = value.rule.id.rawValue; ruleMetadata = .init(value.rule.metadata); ruleName = value.rule.name
        ruleTerms = value.rule.terms.map(LedgerWireReference.init)
        terms = value.terms.map(LedgerWireRepeatingPaymentTerms.init)
        overrides = value.overrides.map(LedgerWireCalendarOverride.init)
        occurrences = value.occurrences.map(LedgerWirePaymentOccurrence.init)
        obligations = value.obligations.map(LedgerWirePaymentObligation.init)
        coverage = value.coverage.map(LedgerWirePaymentCoverage.init)
    }
    func value() throws -> RepeatingPaymentPlan {
        let metadata = try metadata.value()
        return try .init(
            payment: .init(
                id: .init(id), metadata: metadata,
                rule: .init(spaceID: metadata.spaceID, id: .init(ruleID)), lastDay: lastDay?.value()),
            rule: .init(
                id: .init(ruleID), metadata: ruleMetadata.value(), name: ruleName,
                terms: ruleTerms.map { $0.value() }),
            terms: terms.map { try $0.value() }, overrides: overrides.map { try $0.value() },
            occurrences: occurrences.map { try $0.value() }, obligations: obligations.map { try $0.value() },
            coverage: coverage.map { try $0.value() })
    }
}
