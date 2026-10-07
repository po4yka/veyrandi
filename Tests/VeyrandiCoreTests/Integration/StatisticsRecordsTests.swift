import Foundation
import Testing
import VeyrandiCore

@Suite("Statistics records")
struct StatisticsRecordsTests {
    private func definition(_ metric: ComparisonMetric, currency: Currency = .eur) throws -> ComparisonDefinition {
        try ComparisonDefinition(
            metric: metric, geography: "DE", population: .adult, referenceYear: 2026, reportingCurrency: currency)
    }

    private func provenance() throws -> StatisticalProvenance {
        try StatisticalProvenance(
            publisher: "synthetic", seriesID: "series", releaseRevision: "1",
            publishedAt: nil, observedAt: Date(timeIntervalSince1970: 100))
    }

    private func observation(_ metric: ComparisonMetric, _ value: FormulaValue) throws -> StatisticalObservation {
        try StatisticalObservation(definition: definition(metric), value: value, provenance: provenance())
    }

    @Test("An observation value must agree with the unit of its metric and the reporting currency")
    func observationValueRules() throws {
        let euro = try Money("100", currency: .eur)
        let dollar = try Money("100", currency: .usd)
        let hours = ExactQuantity(value: .one, unit: .duration(.hour))
        let euroQuantity = ExactQuantity(value: .one, unit: .money(.eur))
        let interval = try QuantityInterval(lower: euroQuantity, upper: euroQuantity)
        let date = try FinancialDate(year: 2026, month: 1, day: 1)

        #expect(throws: DomainValidationError.currencyMismatch) { try observation(.income, .money(dollar)) }
        let invalid: [(String, ComparisonMetric, FormulaValue)] = [
            ("money for work time", .workTime, .money(euro)),
            ("duration for income", .income, .exact(hours)),
            ("unknown", .income, .unknown(reason: "not published")),
            ("date", .income, .date(date)),
            ("counted quantity", .income, .quantity(try ExactDecimal("1"), unit: "persons")),
            ("scalar for income", .income, .exact(ExactQuantity(value: .one, unit: .scalar))),
        ]
        for (name, metric, value) in invalid {
            #expect("\(name)") {
                try observation(metric, value)
            } throws: { error in
                if case DomainValidationError.invalidValue = error { true } else { false }
            }
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try observation(.income, .exact(ExactQuantity(value: .one, unit: .money(.usd))))
        }
        _ = try observation(.income, .money(euro))
        _ = try observation(.netWealth, .exact(euroQuantity))
        _ = try observation(.consumption, .interval(interval))
        _ = try observation(.workTime, .exact(hours))
        _ = try observation(.savingTime, .interval(QuantityInterval(lower: hours, upper: hours)))
    }
}
