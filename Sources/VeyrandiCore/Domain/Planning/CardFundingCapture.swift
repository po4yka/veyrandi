enum CardFundingCapture {
    static func context(_ read: CardFundingRead) throws -> FinancialCalculationContext {
        let records = read.funding.records
        let space = read.funding.basis.spaceID
        var context = try FinancialCalculationContext(
            basis: read.funding.basis, cutoff: read.funding.cutoff,
            reportingCurrency: read.funding.reportingCurrency, rates: records.rates)
        context = try context.capturing(
            records.accounts.map {
                FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            })
        context = try context.capturing(
            records.units.map { unit in
                let ref = ScopedReference(spaceID: space, id: unit.id)
                let value: CalculationInputValue
                if case .anchored(let balance) = records.balances[ref] {
                    value = .money(name: "balance", value: balance)
                } else {
                    value = .missing(name: "balance", reason: "No anchored balance")
                }
                return FinancialInputCapture.record(ref, metadata: unit.metadata, values: [value])
            })
        context = try context.capturing(
            records.targets.map {
                FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            })
        context = try context.capturing(
            records.allocations.map {
                FinancialInputCapture.record(
                    .init(spaceID: space, id: $0.id), metadata: $0.metadata, values: allocationValues($0))
            })
        context = try context.capturing(
            records.uses.map {
                FinancialInputCapture.record(
                    .init(spaceID: space, id: $0.id), metadata: $0.metadata,
                    values: useValues($0, rate: records.consumptionRates[$0.id]))
            })
        for event in records.events { context = try capture(event, context: context) }
        return try context.capturing(
            read.bindings.map {
                FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
                + read.links.map {
                    FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
                })
    }

    private static func capture(
        _ event: LedgerEvent, context: FinancialCalculationContext
    ) throws -> FinancialCalculationContext {
        let space = context.basis.spaceID
        let eventRecord = FinancialInputCapture.record(
            .init(spaceID: space, id: event.id), metadata: event.metadata,
            values: [.date(name: "financialDate", value: event.dates.financialDate)])
        let records =
            [eventRecord]
            + event.components.map {
                FinancialInputCapture.record(
                    .init(spaceID: space, id: $0.id), metadata: $0.metadata,
                    values: [.money(name: "amount", value: $0.amount)])
            }
            + event.movements.map {
                FinancialInputCapture.record(
                    .init(spaceID: space, id: $0.id), metadata: $0.metadata,
                    values: [.money(name: "amount", value: $0.amount)])
            }
        return try context.capturing(records)
    }

    private static func allocationValues(_ allocation: FundingAllocation) -> [CalculationInputValue] {
        var values: [CalculationInputValue] = [
            .money(name: "amount", value: allocation.assignment.money),
            .label(name: "target", value: allocation.target.id.rawValue.uuidString),
        ]
        if let period = allocation.period {
            values += [.date(name: "periodStart", value: period.start), .date(name: "periodEnd", value: period.end)]
        } else {
            values.append(.missing(name: "period", reason: "No allocation period"))
        }
        return values
    }

    private static func useValues(_ use: FundingUse, rate: ExchangeRateBasis?) -> [CalculationInputValue] {
        let kind: String
        switch use.kind {
        case .consumed(let component):
            kind = "consumed \(component.id.rawValue.uuidString)"
        case .released(let confirmed):
            kind = "released confirmed=\(confirmed)"
        case .reassigned(let target, let confirmed):
            kind = "reassigned \(target.id.rawValue.uuidString) confirmed=\(confirmed)"
        }
        var values: [CalculationInputValue] = [
            .money(name: "amount", value: use.money),
            .label(name: "allocation", value: use.allocation.id.rawValue.uuidString),
            .label(name: "kind", value: kind),
        ]
        if let rate { values.append(.rate(name: "consumptionRate", value: rate)) }
        return values
    }
}
