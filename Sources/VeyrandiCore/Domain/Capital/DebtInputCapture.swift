import Foundation

/// Captures every debt input that changes a result, so two evaluations with different values never share inputs.
enum DebtInputCapture {
    static func inputs(_ input: DebtCalculationInput) throws -> [CalculationInputRevision] {
        try [debtRecord(input)] + input.terms.map(termRecord) + input.settlements.map(settlementRecord)
            + CapitalArithmetic.inputs(input.events) + input.events.flatMap(movementRecords)
    }

    private static func debtRecord(_ input: DebtCalculationInput) throws -> CalculationInputRevision {
        let definition = input.debt.definition
        var values: [CalculationInputValue] = [
            .date(name: "opened", value: input.opened),
            .label(name: "direction", value: String(describing: definition.direction)),
            .money(name: "principal", value: definition.principal),
            .label(name: "accrual", value: String(describing: input.accrualPolicy)),
            .label(name: "dayCount", value: String(describing: input.dayCount)),
            .money(name: "initialFees", value: input.initialFees),
        ]
        let charges = input.fees.sorted { ($0.date, $0.amount.amount) < ($1.date, $1.amount.amount) }
        for (index, charge) in charges.enumerated() {
            values.append(.date(name: "fee.\(index).date", value: charge.date))
            values.append(.money(name: "fee.\(index).amount", value: charge.amount))
        }
        return try FinancialInputCapture.record(
            ScopedReference(spaceID: input.debt.metadata.spaceID, id: input.debt.id),
            metadata: input.debt.metadata, values: values)
    }

    private static func termRecord(_ term: DebtTerms) throws -> CalculationInputRevision {
        try FinancialInputCapture.record(
            ScopedReference(spaceID: term.metadata.spaceID, id: term.id), metadata: term.metadata,
            values: [
                .date(name: "start", value: term.effective.start), .date(name: "end", value: term.effective.end),
                .quantity(name: "annualRate", value: term.annualRate),
            ])
    }

    private static func settlementRecord(_ dated: DatedDebtSettlement) throws -> CalculationInputRevision {
        let settlement = dated.settlement
        let amounts = settlement.amounts
        var values: [CalculationInputValue] = [
            .date(name: "date", value: dated.date),
            .label(name: "kind", value: kind(settlement.kind)),
            .money(name: "principal", value: amounts.principal),
            .money(name: "interest", value: amounts.interest),
            .money(name: "fees", value: amounts.fees),
        ]
        if let actual = amounts.actualMoney { values.append(.money(name: "actual", value: actual)) }
        if let rate = amounts.exchangeRate { values.append(.rate(name: "exchangeRate", value: rate)) }
        for part in dated.actualParts {
            let id = part.component.id.rawValue.uuidString
            values.append(.money(name: "actualPart.\(id)", value: part.actualMoney))
            if let portion = part.portion {
                values.append(.label(name: "actualPartPortion.\(id)", value: String(describing: portion)))
            }
        }
        return try FinancialInputCapture.record(
            ScopedReference(spaceID: settlement.metadata.spaceID, id: settlement.id), metadata: settlement.metadata,
            values: values)
    }

    private static func kind(_ kind: DebtSettlementKind) -> String {
        switch kind {
        case .payment(let reference): return "payment:" + reference.id.rawValue.uuidString
        case .waiver: return "waiver"
        case .writeOff: return "writeOff"
        }
    }

    /// Movements decide the actual caps, so they are captured as extra fields of their component record.
    private static func movementRecords(_ event: LedgerEvent) throws -> [CalculationInputRevision] {
        try event.components.compactMap { component in
            let movements = event.movements.filter { $0.component.id == component.id }
            guard !movements.isEmpty else { return nil }
            let values = movements.flatMap { movement -> [CalculationInputValue] in
                let id = movement.id.rawValue.uuidString
                return [
                    .money(name: "movement.\(id).amount", value: movement.amount),
                    .label(name: "movement.\(id).unit", value: movement.accountUnit.id.rawValue.uuidString),
                ]
            }
            return try FinancialInputCapture.record(
                ScopedReference(spaceID: component.metadata.spaceID, id: component.id), metadata: component.metadata,
                values: values)
        }
    }
}
