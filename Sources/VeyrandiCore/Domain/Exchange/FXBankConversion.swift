extension FXConversion {
    public static func bankResolve(
        table: FXTable, from: String, to destination: String,
        asOf: FinancialDate, pivot: String = "GEL"
    ) throws -> Self {
        if from == destination {
            return try resolveRows(table: table, from: from, to: destination, asOf: asOf, kind: .bankBuy)
        }
        let byDate = Dictionary(
            grouping: table.observations.filter { $0.evidence.referenceDate <= asOf }, by: \.evidence.referenceDate)
        for date in byDate.keys.sorted(by: >) {
            let rows = byDate[date, default: []]
            do {
                let sold = try resolveRows(rows: rows, from: from, to: pivot, asOf: date, kind: .bankBuy)
                let bought = try resolveRows(rows: rows, from: pivot, to: destination, asOf: date, kind: .bankSell)
                let legs = sold.legs + bought.legs
                guard Set(legs.map(\.evidence.provider)).count <= 1 else { throw FXError.unavailable }
                return Self(
                    sourceCurrency: from, destinationCurrency: destination,
                    multiplier: try sold.multiplier.multiplied(by: bought.multiplier), legs: legs, date: date)
            } catch FXError.unavailable { continue }
        }
        throw FXError.unavailable
    }
}
