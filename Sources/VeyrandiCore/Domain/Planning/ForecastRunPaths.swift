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
        let openings = Dictionary(
            grouping: read.records.futureOpenings.values.filter { $0.date <= read.horizon.end },
            by: { max($0.date, read.horizon.start) })
        let dates = Set(dated.keys).union(openings.keys).union([read.horizon.start, read.horizon.end]).sorted()
        let openingDays = Set(openings.keys)
        var paths: [ForecastCurrencyPath] = []
        var reportingInitial: ExactRational = .zero
        var reportingChanges: [FinancialDate: ExactRational] = [:]
        for currency in currencies {
            var changes = try dated.mapValues { entries in
                try entries.filter { $0.money.currency == currency }.reduce(ExactRational.zero) {
                    try $0.adding(ExactRational($1.money.amount))
                }
            }
            for (date, anchors) in openings {
                for opening in anchors where opening.amount.currency == currency {
                    changes[date] = try (changes[date] ?? .zero).adding(ExactRational(opening.amount.amount))
                }
            }
            let start = initial[currency] ?? .zero
            paths.append(
                try path(
                    currency: currency, initial: start, changes: changes, dates: dates, floor: .zero,
                    openingDays: openingDays, nativeCurrency: currency))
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
            openingDays: openingDays, nativeCurrency: nil)
        return (paths, reporting)
    }

    private func path(  // swiftlint:disable:this function_parameter_count
        currency: Currency, initial: ExactRational, changes: [FinancialDate: ExactRational],
        dates: [FinancialDate], floor: ExactRational, openingDays: Set<FinancialDate>, nativeCurrency: Currency?
    ) throws -> ForecastCurrencyPath {
        var balance = initial
        var minimum = initial
        let coverage = ForecastRunCoverage.at(read.horizon.start, currency: nativeCurrency, read: read, gaps: gaps)
        var pointCoverage = coverage
        let points = try dates.map { date -> ForecastPoint in
            if date != read.horizon.start, openingDays.contains(date) {
                pointCoverage = ForecastRunCoverage.at(date, currency: nativeCurrency, read: read, gaps: gaps)
            }
            balance = try balance.adding(changes[date] ?? .zero)
            minimum = try FundingArithmetic.minimum(minimum, balance)
            let deficit = try balance.isNegative ? balance.negated() : .zero
            let shortage = FundingArithmetic.positive(try floor.subtracting(balance))
            return ForecastPoint(
                coverage: pointCoverage, date: date, balance: ExactQuantity(value: balance, unit: .money(currency)),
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
