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
        _ = try Currency(code: from)
        _ = try Currency(code: destination)
        if from == destination {
            return Self(sourceCurrency: from, destinationCurrency: destination, multiplier: .one, legs: [], date: asOf)
        }
        let eligible = table.observations.filter { $0.evidence.referenceDate <= asOf && $0.evidence.kind == kind }
        for date in Set(eligible.map(\.evidence.referenceDate)).sorted(by: >) {
            let rows = eligible.filter { $0.evidence.referenceDate == date }.sorted(by: FXObservation.ordersBefore)
            let paths = try candidates(rows: rows, from: from, to: destination)
            // Candidates come in row order, so on equal leg counts the first one is the smallest by row key.
            guard let first = paths.min(by: { $0.legs.count < $1.legs.count }) else { continue }
            guard paths.allSatisfy({ $0.multiplier == first.multiplier }) else { throw FXError.conflict }
            return first
        }
        throw FXError.unavailable
    }

    private static func candidates(rows: [FXObservation], from: String, to destination: String) throws -> [Self] {
        var paths: [Self] = []
        for row in rows {
            if let rate = try direction(row, from: from, to: destination) {
                paths.append(
                    Self(
                        sourceCurrency: from, destinationCurrency: destination, multiplier: rate, legs: [row],
                        date: row.evidence.referenceDate))
            }
            if row.evidence.kind == .bankBuy || row.evidence.kind == .bankSell { continue }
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
                    paths.append(
                        Self(
                            sourceCurrency: from, destinationCurrency: destination,
                            multiplier: try first.multiplied(by: second), legs: [row, other],
                            date: row.evidence.referenceDate))
                }
            }
        }
        return paths
    }

    private static func direction(_ row: FXObservation, from: String, to destination: String) throws -> ExactRational? {
        if row.quote.base == from, row.quote.quote == destination { return try row.quote.multiplier }
        if row.quote.base == destination, row.quote.quote == from {
            return try ExactRational.one.divided(by: row.quote.multiplier)
        }
        return nil
    }
}
