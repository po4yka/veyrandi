import VeyrandiCore

enum NativeOverviewLiabilityProjection {
    static func change(
        read: FinancialEngineRead, query: NativeOverviewQuery, current: NativeOverviewCapitalRead
    ) throws -> NativeOverviewLiabilityChange? {
        let owners = current.rows.filter { row in
            if case .holding = row.route { return false }
            return true
        }
        let dates = owners.compactMap { row -> FinancialDate? in
            switch row.route {
            case .debt(let id):
                return read.ledger.capital.debts.first { $0.debt.id == id }?.opened
            case .account(let id):
                return read.ledger.openings.first {
                    $0.accountUnit.id == id && $0.metadata.state.hasFinancialEffect
                }?.date
            case .noncash(let id):
                return read.ledger.capital.noncash.first { $0.id == id }?.firstDate
            case .holding: return nil
            }
        }
        guard dates.count == owners.count, let basisDate = dates.max(), basisDate <= query.today,
            let currentValue = current.liabilities
        else { return nil }
        // A pre-opening balance is unknown; use the first complete balance basis for the aggregate.
        let opening = try NativeOverviewCapitalSources.capture(read: read, query: query, cutoff: basisDate)
        guard opening.rows.allSatisfy(\.signKnown) else { return nil }
        var openingValue = ExactQuantity(value: .zero, unit: .money(query.reportingCurrency))
        var openingEstimated = false
        for row in opening.rows where row.isLiability {
            guard let signed = row.signed, let magnitude = try row.magnitude() else { return nil }
            openingValue = try openingValue.adding(magnitude)
            openingEstimated = try openingEstimated || row.isEstimated || NativeOverviewQualification.wasRounded(signed)
        }
        let change = try currentValue.subtracting(openingValue)
        let percent =
            try openingValue.value.isPositive
            ? change.value.divided(by: openingValue.value).multiplied(by: ExactRational(ExactDecimal("100")))
                .quantized(using: .init(scale: 0)).value : nil
        return try .init(
            amount: NativeOverviewCapitalRead.money(change), basisDate: basisDate, compactPercent: percent,
            isEstimated: current.isEstimated || openingEstimated || NativeOverviewQualification.wasRounded(change))
    }
}
