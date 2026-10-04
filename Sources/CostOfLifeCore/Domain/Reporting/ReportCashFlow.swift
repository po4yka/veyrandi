struct ReportCashAmounts {
    var inflow: ExactQuantity?
    var outflow: ExactQuantity?
}

enum ReportCashFlow {
    static func amounts(
        event: LedgerEvent, component: EventComponent, read: FinancialReportRead, factor: ExactRational
    ) throws -> [ScopedReference<Account>: ReportCashAmounts] {
        let zero = ExactQuantity(value: .zero, unit: .money(read.source.context.reportingCurrency))
        var values: [ScopedReference<Account>: ReportCashAmounts] = [:]
        for movement in event.movements where movement.component.id == component.id {
            guard let unit = read.source.ledger.units.first(where: { $0.id == movement.accountUnit.id }) else {
                throw DomainValidationError.missingReference("report movement unit")
            }
            let selected = read.query.selection.accounts
            guard selected.isEmpty || selected.contains(unit.account) else { continue }
            var current = values[unit.account] ?? ReportCashAmounts(inflow: zero, outflow: zero)
            guard let amount = try read.source.context.converted(movement.amount)?.scaled(by: factor) else {
                values[unit.account] = ReportCashAmounts(inflow: nil, outflow: nil)
                continue
            }
            if amount.value.isNegative {
                let magnitude = try zero.subtracting(amount)
                current.outflow = try current.outflow?.adding(magnitude)
            } else {
                current.inflow = try current.inflow?.adding(amount)
            }
            values[unit.account] = current
        }
        return values
    }
}
