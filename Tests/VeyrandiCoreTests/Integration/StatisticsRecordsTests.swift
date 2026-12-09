import Foundation
import Testing
@testable import VeyrandiCore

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

    private func snapshot(
        in space: SpaceID, id: EntityID<CalculationSnapshot> = .init(), revision: Revision = .initial
    ) throws -> CalculationSnapshot {
        let read = try CalculationReadBasis(
            spaceID: space, principal: .init(), storeID: UUID(), storeGeneration: .initial,
            accessRevision: AccessRevision(spaceID: space, generation: .initial))
        let day = try FinancialDate(year: 2026, month: 10, day: 31)
        let query = try CalculationQuery(
            kind: .cashFlow, dates: .init(cutoff: day, period: nil), reportingCurrency: .eur, selection: [])
        let basis = try CalculationBasis(query: query, readBasis: read, inputs: [])
        let program = try CalculationProgram(
            formula: "saved-fact-fixture", instructions: [],
            output: .literal(.quantity(MoneyCalculations.quantity(Money("1", currency: .eur)))))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: read, calculatedAt: Date(timeIntervalSince1970: 0))
        return CalculationSnapshot(
            id: id,
            metadata: try RecordMetadata(spaceID: space, revision: revision, createdAt: Date(timeIntervalSince1970: 0)),
            evaluation: evaluation)
    }

    @Test("A saved fact is checked against its profile, its pinned snapshot revision and the profile currency")
    func savedFactValidation() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let profile = ComparisonProfile(metadata: metadata, owner: .init(), definition: try definition(.income))
        let current = try snapshot(in: space)
        let euros = FormulaValue.money(Money(try ExactDecimal("100"), currency: .eur))
        func fact(_ value: FormulaValue? = nil) throws -> SavedFact {
            try SavedFact(
                metadata: metadata, profile: .init(spaceID: space, id: profile.id),
                snapshot: .init(spaceID: space, id: current.id), snapshotRevision: current.metadata.revision,
                result: FactResult(value: value ?? euros, precision: .point))
        }
        try fact().validate(profile: profile, snapshot: current)
        let unavailable = try SavedFact(
            metadata: metadata, profile: .init(spaceID: space, id: profile.id),
            snapshot: .init(spaceID: space, id: current.id), snapshotRevision: current.metadata.revision,
            result: FactResult(value: .unknown(reason: "not published"), precision: .unavailable))
        try unavailable.validate(profile: profile, snapshot: current)

        let revised = try snapshot(in: space, id: current.id, revision: Revision(1))
        #expect(throws: DomainValidationError.conflict) { try fact().validate(profile: profile, snapshot: revised) }

        let otherProfile = ComparisonProfile(metadata: metadata, owner: .init(), definition: profile.definition)
        #expect(throws: DomainValidationError.missingReference("saved fact profile")) {
            try fact().validate(profile: otherProfile, snapshot: current)
        }
        let otherSnapshot = try snapshot(in: space)
        #expect(throws: DomainValidationError.missingReference("saved fact snapshot")) {
            try fact().validate(profile: profile, snapshot: otherSnapshot)
        }

        let foreign = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let foreignProfile = ComparisonProfile(
            id: profile.id, metadata: foreign, owner: profile.owner, definition: profile.definition)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try fact().validate(profile: foreignProfile, snapshot: current)
        }
        let foreignSnapshot = try snapshot(in: foreign.spaceID, id: current.id)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try fact().validate(profile: profile, snapshot: foreignSnapshot)
        }

        #expect(throws: DomainValidationError.currencyMismatch) {
            try fact(.money(Money("100", currency: .usd))).validate(profile: profile, snapshot: current)
        }
        let time = ComparisonProfile(
            id: profile.id, metadata: metadata, owner: profile.owner, definition: try definition(.workTime))
        #expect(throws: DomainValidationError.self) {
            try fact().validate(profile: time, snapshot: current)
        }
    }
}
