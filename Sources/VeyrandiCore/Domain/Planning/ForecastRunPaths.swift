import Foundation

struct ForecastRunPaths {
    let read: ForecastRead
    var gaps: Set<ForecastGap> = []

    mutating func build(
        initial: [Currency: ExactRational], flows: [ForecastFlow]
    ) throws -> (currencies: [ForecastCurrencyPath], reporting: ForecastCurrencyPath) {
        let currencies = Set(initial.keys).union(flows.map { $0.money.currency })
            .union(read.records.units.filter { $0.metadata.state.hasFinancialEffect }.map(\.currency))
            .sorted { $0.code < $1.code }
        let dated = Dictionary(grouping: flows, by: \.date)
        let dates = Set(dated.keys).union([read.horizon.start, read.horizon.end]).sorted()
        var paths: [ForecastCurrencyPath] = []
        var reportingInitial: ExactRational = .zero
        var reportingChanges: [FinancialDate: ExactRational] = [:]
        for currency in currencies {
            let changes = try dated.mapValues { entries in
                try entries.filter { $0.money.currency == currency }.reduce(ExactRational.zero) {
                    try $0.adding(ExactRational($1.money.amount))
                }
            }
            let start = initial[currency] ?? .zero
            paths.append(
                try path(
                    currency: currency, initial: start, changes: changes, dates: dates, floor: .zero,
                    coverage: ForecastRunCoverage.native(currency: currency, read: read, gaps: gaps)))
            guard
                let factor = try FundingArithmetic.converted(
                    Money(.one, currency: currency), to: read.reportingCurrency, rates: read.records.rates,
                    asOf: read.cutoff)
            else {
                if !start.isZero || changes.values.contains(where: { !$0.isZero }) {
                    gaps.insert(.conversion(CurrencyPair(source: currency, destination: read.reportingCurrency)))
                }
                continue
            }
            reportingInitial = try reportingInitial.adding(start.multiplied(by: factor))
            for (date, change) in changes {
                reportingChanges[date] = try (reportingChanges[date] ?? .zero).adding(change.multiplied(by: factor))
            }
        }
        let reporting = try path(
            currency: read.reportingCurrency, initial: reportingInitial, changes: reportingChanges,
            dates: dates, floor: ExactRational(read.balanceFloor.amount),
            coverage: ForecastRunCoverage.reporting(read: read, gaps: gaps))
        return (paths, reporting)
    }

    /// The balance floor is one reporting amount for all money, so only the reporting path has a floor. A native
    /// path holds part of the money, so its floor is zero.
    private func path(  // swiftlint:disable:this function_parameter_count
        currency: Currency, initial: ExactRational, changes: [FinancialDate: ExactRational],
        dates: [FinancialDate], floor: ExactRational, coverage: CalculationCoverage
    ) throws -> ForecastCurrencyPath {
        var balance = initial
        var minimum = initial
        let points = try dates.map { date -> ForecastPoint in
            balance = try balance.adding(changes[date] ?? .zero)
            minimum = try FundingArithmetic.minimum(minimum, balance)
            let deficit = try balance.isNegative ? balance.negated() : .zero
            let shortage = FundingArithmetic.positive(try floor.subtracting(balance))
            return ForecastPoint(
                date: date, balance: ExactQuantity(value: balance, unit: .money(currency)),
                deficit: ExactQuantity(value: deficit, unit: .money(currency)),
                floorShortage: ExactQuantity(value: shortage, unit: .money(currency)))
        }
        return ForecastCurrencyPath(
            currency: currency, initial: ExactQuantity(value: initial, unit: .money(currency)),
            points: points, minimum: ExactQuantity(value: minimum, unit: .money(currency)), coverage: coverage)
    }
}

extension ForecastSource {
    var order: String {
        switch self {
        case .movement(let reference): return "movement:" + reference.id.rawValue.uuidString
        case .obligation(let reference): return "obligation:" + reference.id.rawValue.uuidString
        case .assumption(let reference): return "assumption:" + reference.id.rawValue.uuidString
        }
    }
}
