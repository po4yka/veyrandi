struct ReportCashAmounts {
    var inflow: ExactQuantity?
    var outflow: ExactQuantity?
}

enum ReportCashFlow {
    static func amounts(
        event: LedgerEvent, component: EventComponent, read: FinancialReportRead, index: ReportIndex,
        factor: ExactRational
    ) throws -> [ScopedReference<Account>: ReportCashAmounts] {
        let zero = ExactQuantity(value: .zero, unit: .money(read.source.context.reportingCurrency))
        var values: [ScopedReference<Account>: ReportCashAmounts] = [:]
        for movement in event.movements where movement.component.id == component.id {
            guard let account = index.accountByUnit[movement.accountUnit.id] else {
                throw DomainValidationError.missingReference("report movement unit")
            }
            let units = read.query.selection.units
            guard units.isEmpty || units.contains(movement.accountUnit) else { continue }
            let selected = read.query.selection.accounts
            guard selected.isEmpty || selected.contains(account) else { continue }
            var current = values[account] ?? ReportCashAmounts(inflow: zero, outflow: zero)
            if movement.amount.isZero {
                values[account] = current
                continue
            }
            guard let amount = try read.source.context.converted(movement.amount)?.scaled(by: factor) else {
                values[account] = ReportCashAmounts(inflow: nil, outflow: nil)
                continue
            }
            if amount.value.isNegative {
                let magnitude = try zero.subtracting(amount)
                current.outflow = try current.outflow?.adding(magnitude)
            } else {
                current.inflow = try current.inflow?.adding(amount)
            }
            values[account] = current
        }
        return values
    }
}
