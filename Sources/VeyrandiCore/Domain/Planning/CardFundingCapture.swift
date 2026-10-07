enum CardFundingCapture {
    static func context(_ read: CardFundingRead) throws -> FinancialCalculationContext {
        let records = read.funding.records
        let space = read.funding.basis.spaceID
        var context = try FinancialCalculationContext(
            basis: read.funding.basis, cutoff: read.funding.cutoff,
            reportingCurrency: read.funding.reportingCurrency, rates: records.rates)
        context = try context.capturing(
            records.accounts.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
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
                return try FinancialInputCapture.record(ref, metadata: unit.metadata, values: [value])
            })
        context = try context.capturing(
            records.targets.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            })
        context = try context.capturing(
            records.allocations.map {
                try FinancialInputCapture.record(
                    .init(spaceID: space, id: $0.id), metadata: $0.metadata,
                    values: [.money(name: "amount", value: $0.assignment.money)])
            })
        context = try context.capturing(
            records.uses.map {
                try FinancialInputCapture.record(
                    .init(spaceID: space, id: $0.id), metadata: $0.metadata,
                    values: [.money(name: "amount", value: $0.money)])
            })
        for event in records.events { context = try capture(event, context: context) }
        return try context.capturing(
            read.bindings.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
                + read.links.map {
                    try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
                })
    }

    private static func capture(
        _ event: LedgerEvent, context: FinancialCalculationContext
    ) throws -> FinancialCalculationContext {
        let space = context.basis.spaceID
        let eventRecord = try FinancialInputCapture.record(
            .init(spaceID: space, id: event.id), metadata: event.metadata,
            values: [.date(name: "financialDate", value: event.dates.financialDate)])
        let records =
            try [eventRecord]
            + event.components.map {
                try FinancialInputCapture.record(
                    .init(spaceID: space, id: $0.id), metadata: $0.metadata,
                    values: [.money(name: "amount", value: $0.amount)])
            }
            + event.movements.map {
                try FinancialInputCapture.record(
                    .init(spaceID: space, id: $0.id), metadata: $0.metadata,
                    values: [.money(name: "amount", value: $0.amount)])
            }
        return try context.capturing(records)
    }
}
