import CostOfLifeCore
import Foundation
import Testing

struct CalculationBasisTests {
    @Test func commonReadRejectsMixedGeneration() throws {
        let fixture = try CalculationFixture()
        let first = try fixture.input(amount: "12")
        let laterRead = try fixture.read(storeGeneration: Revision(1))
        let second = try fixture.input(amount: "8", read: laterRead)
        let query = try fixture.query(selection: [first.record.reference, second.record.reference])
        #expect(throws: DomainValidationError.conflict) {
            try CalculationBasis(query: query, readBasis: fixture.readBasis, inputs: [first, second])
        }
        let basis = try CalculationBasis(
            query: fixture.query(selection: [first.record.reference]),
            readBasis: fixture.readBasis, inputs: [first])
        try basis.requireCurrent(fixture.readBasis)
    }

    @Test func duplicateFieldNamesCannotChooseAnArbitraryValue() throws {
        let fixture = try CalculationFixture()
        let original = try fixture.input(amount: "12")
        let record = CalculationInputRevision(
            reference: original.record.reference,
            revision: original.record.revision,
            values: [
                .money(name: "amount", value: try Money("12", currency: .eur)),
                .money(name: "amount", value: try Money("8", currency: .eur)),
            ])
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try ResolvedCalculationInput(
                record: record, metadata: original.metadata, readBasis: fixture.readBasis,
                details: CalculationInputDetails(dates: original.dates, disclosure: original.disclosure))
        }
    }

    @Test func missingBankDateAndMissingSelectionRemainVisible() throws {
        let fixture = try CalculationFixture()
        let input = try fixture.input(amount: "12")
        let missing = EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [input.record.reference, missing], dateBasis: .booking),
            readBasis: fixture.readBasis, inputs: [input])
        #expect(basis.gaps.contains(.missingDate(input.record.reference, .booking)))
        #expect(basis.gaps.contains(.missingRecord(missing)))
    }

    @Test func unresolvedDependencyCannotBeDeclaredComplete() throws {
        let fixture = try CalculationFixture()
        let original = try fixture.input(amount: "12")
        let absent = EntityPointer(ScopedReference<CostOfLifeCore.Category>(spaceID: fixture.space, id: EntityID()))
        let input = try ResolvedCalculationInput(
            record: original.record, metadata: original.metadata,
            readBasis: fixture.readBasis,
            details: CalculationInputDetails(
                dates: original.dates, dependencies: [absent],
                disclosure: original.disclosure))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [input.record.reference]),
            readBasis: fixture.readBasis, inputs: [input])
        #expect(basis.gaps.contains(.missingDependency(owner: input.record.reference, dependency: absent)))
    }
    @Test func explicitMissingFieldRemainsInBasisCoverage() throws {
        let fixture = try CalculationFixture()
        let original = try fixture.input(amount: "12")
        let record = CalculationInputRevision(
            reference: original.record.reference, revision: original.record.revision,
            values: [.missing(name: "amount", reason: "not supplied")])
        let input = try ResolvedCalculationInput(
            record: record, metadata: original.metadata, readBasis: fixture.readBasis,
            details: CalculationInputDetails(dates: original.dates, disclosure: original.disclosure))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [input.record.reference]),
            readBasis: fixture.readBasis, inputs: [input])
        let key = try CalculationFieldKey(reference: input.record.reference, name: "amount")
        #expect(basis.gaps.contains(.missingField(key, reason: "not supplied")))
    }

}

struct CalculationFixture {
    let space = SpaceID()
    let principal = EntityID<LocalIdentity>()
    let storeID = UUID()
    let day: FinancialDate
    let readBasis: CalculationReadBasis

    init() throws {
        day = try FinancialDate(year: 2026, month: 10, day: 4)
        readBasis = try CalculationReadBasis(
            spaceID: space, principal: principal, storeID: storeID,
            storeGeneration: .initial, accessRevision: AccessRevision(spaceID: space, generation: .initial))
    }

    func read(storeGeneration: Revision) throws -> CalculationReadBasis {
        try CalculationReadBasis(
            spaceID: space, principal: principal, storeID: storeID,
            storeGeneration: storeGeneration, accessRevision: readBasis.accessRevision)
    }

    func query(selection: [EntityPointer], dateBasis: CalculationDateBasis = .financial) throws -> CalculationQuery {
        try CalculationQuery(
            kind: .cashFlow,
            dates: CalculationDateScope(cutoff: day, dateBasis: dateBasis), reportingCurrency: .eur,
            selection: selection)
    }

    func input(amount: String, read: CalculationReadBasis? = nil) throws -> ResolvedCalculationInput {
        let metadata = try RecordMetadata(spaceID: space)
        let reference = EntityPointer(ScopedReference<LedgerEvent>(spaceID: space, id: EntityID()))
        let record = CalculationInputRevision(
            reference: reference, revision: metadata.revision,
            values: [.money(name: "amount", value: try Money(amount, currency: .eur))])
        return try ResolvedCalculationInput(
            record: record, metadata: metadata, readBasis: read ?? readBasis,
            details: CalculationInputDetails(
                dates: DateRoles(financialDate: day),
                disclosure: CalculationDisclosure(domains: [.activity])))
    }
}
