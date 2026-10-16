import VeyrandiCore

enum NativeOverviewLiabilityProjection {
    static func change(
        read: FinancialEngineRead, query: NativeOverviewQuery, current: NativeOverviewCapitalRead
    ) throws -> NativeOverviewLiabilityChange? {
        let owners = current.rows.filter(\.isLiability)
        let dates = owners.compactMap { row -> FinancialDate? in
            switch row.route {
            case .debt(let id):
                return read.ledger.capital.debts.first { $0.debt.id == id }?.opened
            case .account(let id):
                return read.ledger.openings.first {
                    $0.accountUnit.id == id && $0.metadata.state.hasFinancialEffect
                }?.date
            case .holding: return nil
            }
        }
        guard dates.count == owners.count, let basisDate = dates.max(), basisDate <= query.today,
            let currentValue = current.liabilities
        else { return nil }
        // Only the current owners form the opening side; accounts opened later or repaid since then do not count.
        let opening = try NativeOverviewCapitalSources.capture(read: read, query: query, cutoff: basisDate)
        var openingValue = ExactQuantity(value: .zero, unit: .money(query.reportingCurrency))
        var openingEstimated = false
        for owner in owners {
            guard let row = opening.rows.first(where: { $0.route == owner.route }), let signed = row.signed else {
                return nil
            }
            if row.isLiability, let magnitude = try row.magnitude() {
                openingValue = try openingValue.adding(magnitude)
            }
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
