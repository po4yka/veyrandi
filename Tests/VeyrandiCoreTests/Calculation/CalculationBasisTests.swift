import Foundation
import Testing
import VeyrandiCore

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

    @Test func mixedRecordTypesSortByTypeTagThenIdentifierInEveryPermutation() throws {
        let fixture = try CalculationFixture()
        let original = try fixture.input(amount: "1")
        func pointers() -> [EntityPointer] {
            (0..<3).flatMap { _ in
                [
                    EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID())),
                    EntityPointer(ScopedReference<Asset>(spaceID: fixture.space, id: EntityID())),
                    EntityPointer(ScopedReference<VeyrandiCore.Category>(spaceID: fixture.space, id: EntityID())),
                ]
            }
        }
        func key(_ pointer: EntityPointer) -> String { pointer.stableTag + ":" + pointer.rawValue.uuidString }
        let references = pointers()
        let expected = references.map(key).sorted()
        #expect(Set(references.map(\.stableTag)).count == 3)
        let inputs = try references.map { reference in
            try ResolvedCalculationInput(
                record: CalculationInputRevision(
                    reference: reference, revision: original.record.revision,
                    values: [.money(name: "amount", value: try Money("1", currency: .eur))]),
                metadata: original.metadata, readBasis: fixture.readBasis,
                details: CalculationInputDetails(dates: original.dates, disclosure: original.disclosure))
        }
        for permutation in [inputs, inputs.reversed(), inputs.shuffled()] {
            let basis = try CalculationBasis(
                query: fixture.query(selection: references), readBasis: fixture.readBasis, inputs: permutation)
            #expect(basis.inputs.map { key($0.record.reference) } == expected)
        }
        let absent = pointers()
        let basis = try CalculationBasis(
            query: fixture.query(selection: absent), readBasis: fixture.readBasis, inputs: [])
        let operands = try absent.map {
            CalculationOperand.input(try CalculationFieldKey(reference: $0, name: "amount"))
        }
        let step = try CalculationStepID("sum")
        let program = try CalculationProgram(
            formula: "gap order",
            instructions: [
                CalculationInstruction(id: step, operation: .sum(operands, unit: .money(.eur), policy: .strict))
            ], output: .step(step))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis,
            calculatedAt: Date(timeIntervalSince1970: 0))
        guard case .unavailable(let reason) = evaluation.result.coverage else {
            Issue.record("strict sum with gaps was not unavailable")
            return
        }
        #expect(reason == absent.map { "missing record: " + key($0) }.sorted().joined(separator: "; "))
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
        let absent = EntityPointer(ScopedReference<VeyrandiCore.Category>(spaceID: fixture.space, id: EntityID()))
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
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let reference = EntityPointer(ScopedReference<LedgerEvent>(spaceID: space, id: EntityID()))
        let record = CalculationInputRevision(
            reference: reference, revision: metadata.revision,
            values: [.money(name: "amount", value: try Money(amount, currency: .eur))])
        return try ResolvedCalculationInput(
            record: record, metadata: metadata, readBasis: read ?? readBasis,
            details: CalculationInputDetails(
                dates: DateRoles(financialDate: day, recordedAt: Date(timeIntervalSince1970: 0)),
                disclosure: CalculationDisclosure(domains: [.activity])))
    }
}
