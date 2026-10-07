public struct FXConversion: Hashable, Sendable {
    public let sourceCurrency: String
    public let destinationCurrency: String
    public let multiplier: ExactRational
    public let legs: [FXObservation]
    public let date: FinancialDate

    /// The date used to judge how old the conversion is: the oldest freshness date of its legs.
    public var freshnessDate: FinancialDate { legs.map(\.evidence.freshnessDate).min() ?? date }

    public static func resolve(
        table: FXTable, from: String, to destination: String,
        asOf: FinancialDate, kind: FXRateKind
    ) throws -> Self {
        // A bank buy or sell rate is one-sided: inverting it is wrong, so only `bankResolve` may use these kinds.
        guard kind != .bankBuy, kind != .bankSell else { throw FXError.invalidRequest }
        return try resolveRows(table: table, from: from, to: destination, asOf: asOf, kind: kind)
    }

    static func resolveRows(
        table: FXTable, from: String, to destination: String,
        asOf: FinancialDate, kind: FXRateKind
    ) throws -> Self {
        try resolveRows(rows: table.observations, from: from, to: destination, asOf: asOf, kind: kind)
    }

    /// Resolves over the rows of one kind, grouped by reference date once; the newest date with a path wins.
    static func resolveRows(
        rows: [FXObservation], from: String, to destination: String,
        asOf: FinancialDate, kind: FXRateKind
    ) throws -> Self {
        _ = try Currency(code: from)
        _ = try Currency(code: destination)
        if from == destination {
            return Self(sourceCurrency: from, destinationCurrency: destination, multiplier: .one, legs: [], date: asOf)
        }
        let eligible = rows.filter { $0.evidence.referenceDate <= asOf && $0.evidence.kind == kind }
        let byDate = Dictionary(grouping: eligible, by: \.evidence.referenceDate)
        for date in byDate.keys.sorted(by: >) {
            let dayRows = byDate[date, default: []].sorted(by: FXObservation.ordersBefore)
            let paths = try candidates(rows: dayRows, from: from, to: destination)
            // Candidates come in row order and share one leg count, so the first is the smallest by row key.
            guard let first = paths.first else { continue }
            guard paths.allSatisfy({ $0.multiplier == first.multiplier }) else { throw FXError.conflict }
            return first
        }
        throw FXError.unavailable
    }

    /// The direct and inverse observations of the pair; only when there are none, the paths through a common pivot.
    private static func candidates(rows: [FXObservation], from: String, to destination: String) throws -> [Self] {
        var direct: [Self] = []
        for row in rows {
            if let rate = try direction(row, from: from, to: destination) {
                direct.append(
                    Self(
                        sourceCurrency: from, destinationCurrency: destination, multiplier: rate, legs: [row],
                        date: row.evidence.referenceDate))
            }
        }
        if !direct.isEmpty { return direct }
        var triangulated: [Self] = []
        for row in rows where row.evidence.kind != .bankBuy && row.evidence.kind != .bankSell {
            let pivot: String
            if row.quote.base == from {
                pivot = row.quote.quote
            } else if row.quote.quote == from {
                pivot = row.quote.base
            } else {
                continue
            }
            guard pivot != destination, let first = try direction(row, from: from, to: pivot) else { continue }
            for other in rows where other.evidence.provider == row.evidence.provider {
                if let second = try direction(other, from: pivot, to: destination) {
                    triangulated.append(
                        Self(
                            sourceCurrency: from, destinationCurrency: destination,
                            multiplier: try first.multiplied(by: second), legs: [row, other],
                            date: row.evidence.referenceDate))
                }
            }
        }
        return triangulated
    }

    private static func direction(_ row: FXObservation, from: String, to destination: String) throws -> ExactRational? {
        if row.quote.base == from, row.quote.quote == destination { return try row.quote.multiplier }
        if row.quote.base == destination, row.quote.quote == from {
            return try ExactRational.one.divided(by: row.quote.multiplier)
        }
        return nil
    }
}
