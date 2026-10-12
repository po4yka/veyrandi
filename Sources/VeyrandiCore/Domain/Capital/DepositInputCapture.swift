import Foundation

/// Captures every deposit input that changes a result, so two evaluations with different values never share inputs.
enum DepositInputCapture {
    static func inputs(_ input: DepositCalculationInput, closeEarly: Bool) throws -> [CalculationInputRevision] {
        let linked = Set(input.agreement.receivedInterest.map(\.id))
        let events = input.events.filter { event in event.components.contains { linked.contains($0.id) } }
        return try [agreementRecord(input, closeEarly: closeEarly)] + input.terms.map(termsRecord)
            + CapitalArithmetic.inputs(events)
    }

    private static func agreementRecord(
        _ input: DepositCalculationInput, closeEarly: Bool
    ) throws -> CalculationInputRevision {
        let agreement = input.agreement
        var values: [CalculationInputValue] = [
            .date(name: "opened", value: input.opened),
            .date(name: "maturity", value: input.maturity),
            .money(name: "principal", value: agreement.principal),
            .label(name: "closeEarly", value: String(closeEarly)),
        ]
        let flows = input.cashFlows.sorted { ($0.date, $0.money.amount) < ($1.date, $1.money.amount) }
        for (index, flow) in flows.enumerated() {
            values.append(.date(name: "cashFlow.\(index).date", value: flow.date))
            values.append(.money(name: "cashFlow.\(index).amount", value: flow.money))
        }
        let interest = agreement.receivedInterest.map(\.id.rawValue.uuidString).sorted()
        if !interest.isEmpty { values.append(.label(name: "receivedInterest", value: interest.joined(separator: ","))) }
        return try FinancialInputCapture.record(
            ScopedReference(spaceID: agreement.metadata.spaceID, id: agreement.id), metadata: agreement.metadata,
            values: values)
    }

    private static func termsRecord(_ terms: DepositTerms) throws -> CalculationInputRevision {
        let policy = terms.policy
        var values: [CalculationInputValue] = [
            .date(name: "start", value: terms.effective.start), .date(name: "end", value: terms.effective.end),
            .quantity(name: "annualRate", value: policy.annualRate),
            .quantity(name: "userTaxRate", value: policy.userTaxRate),
            .label(name: "dayCount", value: policy.dayCount.rawValue),
            .label(name: "interest", value: interest(policy.interest)),
        ]
        switch policy.earlyWithdrawal {
        case .prohibited: values.append(.label(name: "earlyWithdrawal", value: "prohibited"))
        case .allowed: values.append(.label(name: "earlyWithdrawal", value: "allowed"))
        case .fee(let fee):
            values.append(.label(name: "earlyWithdrawal", value: "fee"))
            values.append(.money(name: "earlyFee", value: fee))
        case .replacementAnnualRate(let rate):
            values.append(.label(name: "earlyWithdrawal", value: "replacementAnnualRate"))
            values.append(.quantity(name: "earlyReplacementRate", value: rate))
        }
        return try FinancialInputCapture.record(
            ScopedReference(spaceID: terms.metadata.spaceID, id: terms.id), metadata: terms.metadata, values: values)
    }

    private static func interest(_ interest: DepositInterest) -> String {
        switch interest {
        case .simple: return "simple"
        case .compound(let schedule): return "compound:" + String(describing: schedule)
        }
    }
}
