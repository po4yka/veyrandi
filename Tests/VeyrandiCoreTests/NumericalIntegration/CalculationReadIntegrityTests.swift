import Foundation
import Testing
import VeyrandiCore

struct CalculationReadIntegrityTests {
    @Test func recordAndReadIdentityCannotBeSubstituted() throws {
        let fixture = try ReadIntegrityFixture()
        let reads = try [
            CalculationReadBasis(
                spaceID: fixture.metadata.spaceID, principal: .init(), storeID: fixture.read.storeID,
                storeGeneration: .initial, accessRevision: fixture.read.accessRevision),
            CalculationReadBasis(
                spaceID: fixture.metadata.spaceID, principal: fixture.read.principal, storeID: UUID(),
                storeGeneration: .initial, accessRevision: fixture.read.accessRevision),
            CalculationReadBasis(
                spaceID: fixture.metadata.spaceID, principal: fixture.read.principal, storeID: fixture.read.storeID,
                storeGeneration: .initial,
                accessRevision: AccessRevision(spaceID: fixture.metadata.spaceID, generation: Revision(1))),
        ]
        for read in reads {
            #expect(throws: DomainValidationError.conflict) {
                try CalculationBasis(
                    query: fixture.query(), readBasis: fixture.read, inputs: [fixture.input(read: read)])
            }
        }
        for metadata in [
            try RecordMetadata.fixture(
                spaceID: fixture.metadata.spaceID, createdAt: fixture.metadata.createdAt,
                state: .trashed(removedAt: fixture.metadata.createdAt)),
            try RecordMetadata(
                spaceID: fixture.metadata.spaceID, revision: Revision(1), createdAt: Date(timeIntervalSince1970: 0)),
            try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0)),
        ] {
            #expect(throws: DomainValidationError.self) { try fixture.input(metadata: metadata) }
        }
    }

    @Test func everyRequestedDateRoleRemainsExplicit() throws {
        let fixture = try ReadIntegrityFixture()
        let input = try fixture.input()
        for role in [CalculationDateBasis.localEvent, .booking, .value] {
            let basis = try CalculationBasis(query: fixture.query(role: role), readBasis: fixture.read, inputs: [input])
            #expect(basis.gaps.contains(.missingDate(fixture.reference, role)))
        }
        let financial = try CalculationBasis(query: fixture.query(), readBasis: fixture.read, inputs: [input])
        #expect(financial.gaps.isEmpty)
    }

    @Test func savedResultStaysHistoricalAfterQueryInsertionsOrAuthorityChanges() throws {
        let fixture = try ReadIntegrityFixture()
        let basis = try CalculationBasis(query: fixture.query(), readBasis: fixture.read, inputs: [fixture.input()])
        let program = try CalculationProgram(
            formula: "read-integrity", instructions: [],
            output: .input(CalculationFieldKey(reference: fixture.reference, name: "amount")))
        let execution = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.read, calculatedAt: Date(timeIntervalSince1970: 0)
        )
        let snapshot = try execution.makeSnapshot(metadata: fixture.metadata, currentReadBasis: fixture.read)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try execution.makeSnapshot(
                metadata: RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0)),
                currentReadBasis: fixture.read)
        }
        let wrongCurrency = try CalculationProgram(
            formula: "wrong-currency", instructions: [],
            output: .literal(.quantity(MoneyCalculations.quantity(Money("12", currency: .usd)))))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try CalculationEvaluator.execute(
                program: wrongCurrency, basis: basis, currentReadBasis: fixture.read,
                calculatedAt: Date(timeIntervalSince1970: 0))
        }
        let laterReads = try [
            CalculationReadBasis(
                spaceID: fixture.metadata.spaceID, principal: fixture.read.principal, storeID: fixture.read.storeID,
                storeGeneration: Revision(1), accessRevision: fixture.read.accessRevision),
            CalculationReadBasis(
                spaceID: fixture.metadata.spaceID, principal: fixture.read.principal, storeID: fixture.read.storeID,
                storeGeneration: .initial,
                accessRevision: AccessRevision(spaceID: fixture.metadata.spaceID, generation: Revision(1))),
        ]
        for read in laterReads {
            #expect(throws: DomainValidationError.conflict) { try snapshot.basis.requireCurrent(read) }
            #expect(throws: DomainValidationError.conflict) {
                try execution.makeSnapshot(metadata: fixture.metadata, currentReadBasis: read)
            }
        }
        #expect(snapshot.output == .quantity(MoneyCalculations.quantity(try Money("12", currency: .eur))))
        #expect(snapshot.basis == basis)
        #expect(snapshot.inputs.first?.revision == .initial)
    }
}

struct ReadIntegrityFixture {
    let metadata: RecordMetadata
    let read: CalculationReadBasis
    let reference: EntityPointer
    let day: FinancialDate

    init() throws {
        metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        read = try CalculationReadBasis(
            spaceID: metadata.spaceID, principal: .init(), storeID: UUID(),
            storeGeneration: .initial, accessRevision: AccessRevision(spaceID: metadata.spaceID, generation: .initial))
        reference = EntityPointer(ScopedReference<LedgerEvent>(spaceID: metadata.spaceID, id: .init()))
        day = try FinancialDate(year: 2026, month: 10, day: 4)
    }

    func query(role: CalculationDateBasis = .financial) throws -> CalculationQuery {
        try CalculationQuery(
            kind: .cashFlow, dates: .init(cutoff: day, dateBasis: role),
            reportingCurrency: .eur, selection: [reference])
    }

    func input(
        metadata supplied: RecordMetadata? = nil, read suppliedRead: CalculationReadBasis? = nil
    ) throws -> ResolvedCalculationInput {
        try ResolvedCalculationInput(
            record: .init(
                reference: reference, revision: .initial,
                values: [.money(name: "amount", value: Money("12", currency: .eur))]), metadata: supplied ?? metadata,
            readBasis: suppliedRead ?? read,
            details: .init(
                dates: DateRoles(financialDate: day, recordedAt: Date(timeIntervalSince1970: 0)),
                disclosure: CalculationDisclosure(domains: [.activity])))
    }
}
