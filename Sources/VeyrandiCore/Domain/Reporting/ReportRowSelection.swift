import Foundation

enum ReportRowSelection {
    static func rows(
        event: LedgerEvent, component: EventComponent, date: FinancialDate, scope: ReportScope
    ) throws -> [FinancialReportRow] {
        let read = scope.read
        let selection = read.query.selection
        guard selection.purposes.isEmpty || selection.purposes.contains(component.purpose),
            selection.currencies.isEmpty || selection.currencies.contains(component.amount.currency),
            selection.counterparties.isEmpty || component.counterparty.map(selection.counterparties.contains) == true
        else { return [] }
        let ref = ScopedReference(spaceID: event.metadata.spaceID, id: component.id)
        let splits = event.content.classifications.filter { $0.component == ref }
        var rows: [FinancialReportRow] = []
        if splits.isEmpty {
            rows += try makeRows(event: event, component: component, split: nil, date: date, scope: scope)
        } else {
            for split in splits {
                rows += try makeRows(
                    event: event, component: component, split: split, date: date, scope: scope)
            }
        }
        return rows
    }

    private static func makeRows(
        event: LedgerEvent, component: EventComponent, split: ClassificationSplit?,
        date: FinancialDate, scope: ReportScope
    ) throws -> [FinancialReportRow] {
        let (read, index) = (scope.read, scope.index)
        guard
            try ReportSelectionValidation.matches(
                event: event, component: component, split: split, read: read, index: index)
        else { return [] }
        let contextShare = try ContextReportAllocation.factor(
            event: event, component: component, read: read, index: index)
        // A component that no selected context claims contributes nothing, so it gives no row and no rate gap.
        guard !contextShare.isZero else { return [] }
        let original = split?.amount ?? component.amount
        let converted = try read.source.context.converted(original)
        let directions = try ReportFlow.kind(component: component, movements: event.movements)
        let shares = try accountShares(event: event, component: component, read: read, index: index)
        let splitShare = try ExactRational(original.amount).divided(by: ExactRational(component.amount.amount))
        let cash = try ReportCashFlow.amounts(
            event: event, component: component, read: read, index: index,
            factor: splitShare.multiplied(by: contextShare))
        return try shares.map { account, share in
            try FinancialReportRow(
                event: .init(spaceID: event.metadata.spaceID, id: event.id),
                component: .init(spaceID: event.metadata.spaceID, id: component.id),
                split: split.map { .init(spaceID: event.metadata.spaceID, id: $0.id) }, date: date,
                category: split?.category, counterparty: component.counterparty, place: event.content.annotations.place,
                accounts: [account],
                purpose: component.purpose, original: original, share: share.multiplied(by: contextShare),
                value: converted?.scaled(by: share.multiplied(by: contextShare)),
                cashInflow: cash[account]?.inflow, cashOutflow: cash[account]?.outflow,
                income: directions.income, expense: directions.expense, refund: directions.refund)
        }
    }

    private static func accountShares(
        event: LedgerEvent, component: EventComponent, read: FinancialReportRead, index: ReportIndex
    ) throws -> [(account: ScopedReference<Account>, share: ExactRational)] {
        var amounts: [ScopedReference<Account>: ExactRational] = [:]
        var total: ExactRational = .zero
        for movement in event.movements where movement.component.id == component.id {
            guard let account = index.accountByUnit[movement.accountUnit.id] else {
                throw DomainValidationError.missingReference("report movement unit")
            }
            let amount: ExactRational
            if movement.amount.isZero {
                // A neutral movement moves no money, so no rate converts it.
                amount = .zero
            } else if movement.amount.currency == component.amount.currency {
                amount = ExactRational(movement.amount.amount)
            } else {
                guard
                    let accepted = try ExchangeSelection.select(
                        pair: .init(source: movement.amount.currency, destination: component.amount.currency),
                        asOf: event.dates.financialDate, rates: event.content.conversionRates)
                else { throw DomainValidationError.currencyMismatch }
                amount = try ExactRational(movement.amount.amount).multiplied(by: accepted.multiplier)
            }
            let magnitude = try amount.isNegative ? ExactRational.zero.subtracting(amount) : amount
            // The neutral movement of a retained deposit has no amount, so each unit it names weighs the same.
            let positive = magnitude.isZero ? ExactRational.one : magnitude
            total = try total.adding(positive)
            amounts[account] = try (amounts[account] ?? .zero).adding(positive)
        }
        guard total.isPositive else { throw DomainValidationError.invalidValue("report movement total") }
        let selected = read.query.selection.accounts
        return try amounts.filter { selected.isEmpty || selected.contains($0.key) }
            .sorted { $0.key.id.rawValue.uuidString < $1.key.id.rawValue.uuidString }
            .map { (account: $0.key, share: try $0.value.divided(by: total)) }
    }
}

public struct ReportFlow {
    public let income: Bool
    public let expense: Bool
    public let refund: Bool

    public static func kind(component: EventComponent, movements: [AccountMovement]) throws -> Self {
        switch component.purpose {
        case .income: return .init(income: true, expense: false, refund: false)
        case .expense, .fee, .retainedDeposit: return .init(income: false, expense: true, refund: false)
        case .refund: return .init(income: false, expense: false, refund: true)
        case .interest:
            let related = movements.filter { $0.component.id == component.id }
            // Without a movement there is no direction, and an empty list would satisfy both tests below.
            guard !related.isEmpty else { throw DomainValidationError.missingReference("component movement") }
            let positive = related.allSatisfy { $0.amount.isPositive }
            let negative = related.allSatisfy { $0.amount.isNegative }
            guard positive || negative else { throw DomainValidationError.invalidValue("mixed interest direction") }
            return .init(income: positive, expense: negative, refund: false)
        default: return .init(income: false, expense: false, refund: false)
        }
    }
}
