import Foundation

enum ForecastRunCoverage {
    static func at(_ date: FinancialDate, currency: Currency?, read: ForecastRead, gaps: Set<ForecastGap>)
        -> CalculationCoverage
    {
        let unresolved = gaps.filter { gap in
            if case .balance(let unit) = gap, let opening = read.records.futureOpenings[unit] {
                return opening.date > date
            }
            return true
        }
        guard let currency else { return coverage(read: read, currency: nil, date: date, gaps: unresolved) }
        let selected = unresolved.filter { gap in
            switch gap {
            case .conversion: return false
            case .balance(let unit): return read.records.units.contains { $0.id == unit.id && $0.currency == currency }
            case .assumptionAmount(let reference), .assumptionDate(let reference):
                let money = read.records.assumptions.first { $0.id == reference.id }?.money
                return money == nil || money?.currency == currency
            case .replacement(let reference):
                return read.records.assumptions.contains { assumption in
                    guard assumption.metadata.state.hasFinancialEffect, assumption.replacedBy == reference else {
                        return false
                    }
                    return assumption.money == nil || assumption.money?.currency == currency
                }
            case .coveredOutsideHorizon(let reference, let actual):
                if read.records.obligations.first(where: { $0.id == reference.id })?.terms.due.currency == currency {
                    return true
                }
                return read.records.coverage.contains {
                    $0.actualComponent == actual && $0.amounts.actualMoney.currency == currency
                }
            case .coverageActual(let reference):
                let covered = read.records.coverage.filter { $0.actualComponent == reference }
                return covered.contains { $0.amounts.obligationMoney.currency == currency }
            }
        }
        return coverage(read: read, currency: currency, date: date, gaps: selected)
    }

    private static func coverage(
        read: ForecastRead, currency: Currency?, date: FinancialDate, gaps: Set<ForecastGap>
    ) -> CalculationCoverage {
        guard !gaps.isEmpty else { return .complete }
        let knownBalance = read.records.units.contains { unit in
            guard unit.metadata.state.hasFinancialEffect, currency == nil || unit.currency == currency else {
                return false
            }
            let reference = ScopedReference(spaceID: read.basis.spaceID, id: unit.id)
            guard read.records.hasBalance(reference, on: date) else { return false }
            if let currency { return unit.currency == currency }
            return unit.currency == read.reportingCurrency
                || read.records.rates.contains {
                    Set([$0.pair.source, $0.pair.destination]) == [unit.currency, read.reportingCurrency]
                }
        }
        let missingBaseline = gaps.contains {
            if case .balance = $0 { return true }; return false
        }
        let missingConversion = gaps.contains {
            if case .conversion = $0 { return true }; return false
        }
        let descriptions = gaps.map(\.description).sorted()
        if gaps.contains(where: {
            if case .coverageActual = $0 { return true }; return false
        }) {
            return .unavailable(reason: descriptions.joined(separator: "; "))
        }
        if !knownBalance && (missingBaseline || missingConversion) {
            return .unavailable(reason: descriptions.joined(separator: "; "))
        }
        return .partial(missing: descriptions)
    }
}

extension ForecastGap {
    var description: String {
        switch self {
        case .balance(let reference): return "missing balance: " + reference.id.rawValue.uuidString
        case .conversion(let pair): return "missing conversion: " + pair.source.code + "/" + pair.destination.code
        case .assumptionAmount(let reference): return "missing assumption amount: " + reference.id.rawValue.uuidString
        case .assumptionDate(let reference): return "missing assumption date: " + reference.id.rawValue.uuidString
        case .replacement(let reference): return "missing replacement: " + reference.id.rawValue.uuidString
        case .coverageActual(let reference): return "missing coverage actual: " + reference.id.rawValue.uuidString
        case .coveredOutsideHorizon(let obligation, let actual):
            return "covered outside horizon: " + obligation.id.rawValue.uuidString + ":" + actual.id.rawValue.uuidString
        }
    }
}
