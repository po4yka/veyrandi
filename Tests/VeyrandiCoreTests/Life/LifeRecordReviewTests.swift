import Foundation
import Testing
import VeyrandiCore

@Suite struct LifeRecordReviewTests {
    @Test(arguments: [("0", true), ("1", true), ("10", false), ("1.01", false), ("-0.1", false)])
    func manualTaxRateIsAFraction(_ rate: String, _ valid: Bool) throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let make = {
            try ManualTaxRule(
                metadata: metadata, name: "User scenario", effective: FinancialDateRange(start: day, end: day),
                method: .rate(ExactDecimal(rate)))
        }
        if valid {
            _ = try make()
        } else {
            #expect(throws: DomainValidationError.outOfRange("fraction")) { try make() }
        }
    }

    @Test(arguments: [("0", true), ("1", true), ("10", false), ("1.01", false), ("-0.1", false)])
    func shoppingTaxRateIsAFraction(_ rate: String, _ valid: Bool) throws {
        let make = {
            try ShoppingPricing(quantity: ExactDecimal("1"), unitName: "pcs", userTaxRate: ExactDecimal(rate))
        }
        if valid {
            _ = try make()
        } else {
            #expect(throws: DomainValidationError.outOfRange("fraction")) { try make() }
        }
    }

    @Test func selectionOrderDoesNotDependOnInputOrderAcrossSpaces() throws {
        let shared = EntityID<AccountUnit>()
        let first = EntityPointer(ScopedReference(spaceID: SpaceID(), id: shared))
        let second = EntityPointer(ScopedReference(spaceID: SpaceID(), id: shared))
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        func query(_ selection: [EntityPointer]) throws -> CalculationQuery {
            try CalculationQuery(
                kind: .balance, dates: .init(cutoff: day), reportingCurrency: .usd, selection: selection)
        }
        #expect(try query([first, second]).selection == query([second, first]).selection)
    }

    @Test func sourceVintagesAreSortedAndDeduplicated() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let query = try CalculationQuery(kind: .balance, dates: .init(cutoff: day), reportingCurrency: .usd)
        let definition = try CalculationDefinition(
            formula: "synthetic", formulaVersion: Revision(1), query: query,
            calculatedAt: Date(timeIntervalSince1970: 0),
            sourceVintages: ["b", "a", "b"])
        #expect(definition.sourceVintages == ["a", "b"])
        #expect(throws: DomainValidationError.invalidValue("empty name")) {
            try CalculationDefinition(
                formula: "synthetic", formulaVersion: Revision(1), query: query,
                calculatedAt: Date(timeIntervalSince1970: 0), sourceVintages: ["a", " "])
        }
    }

    @Test(arguments: ["", "other"])
    func unavailableValueNeedsTheSameCoverageReason(_ coverageReason: String) {
        #expect(throws: DomainValidationError.self) {
            try CalculationResult(
                value: .unavailable(reason: "missing rate"), coverage: .unavailable(reason: coverageReason))
        }
        #expect(throws: Never.self) {
            try CalculationResult(
                value: .unavailable(reason: "missing rate"), coverage: .unavailable(reason: "missing rate"))
        }
    }

    @Test(arguments: ["trashed", "revised"])
    func snapshotMetadataMustBeActiveAndInitial(_ change: String) throws {
        let fixture = try CalculationFixture()
        let basis = try CalculationBasis(query: fixture.query(selection: []), readBasis: fixture.readBasis, inputs: [])
        let program = try CalculationProgram(
            formula: "constant", instructions: [],
            output: .literal(.quantity(ExactQuantity(value: .one, unit: .scalar))))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis,
            calculatedAt: Date(timeIntervalSince1970: 0))
        let initial = try RecordMetadata(spaceID: fixture.space, createdAt: Date(timeIntervalSince1970: 0))
        _ = try evaluation.makeSnapshot(metadata: initial, currentReadBasis: fixture.readBasis)
        let changed =
            try change == "trashed"
            ? RecordMetadata.fixture(
                spaceID: fixture.space, createdAt: initial.createdAt, state: .trashed(removedAt: initial.createdAt))
            : RecordMetadata(spaceID: fixture.space, revision: Revision(1), createdAt: Date(timeIntervalSince1970: 0))
        #expect(throws: DomainValidationError.invalidState("snapshot metadata")) {
            try evaluation.makeSnapshot(metadata: changed, currentReadBasis: fixture.readBasis)
        }
    }

    private func apportioned(
        _ context: ScopedReference<Context>, _ amount: String, target: ContextTarget, metadata: RecordMetadata
    ) throws -> ContextLink {
        try ContextLink(
            metadata: metadata, context: context, target: target,
            attribution: .apportioned(Money(amount, currency: .eur)))
    }

    @Test func oneContextCannotHoldTwoEffectiveShares() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let target = ContextTarget.event(ScopedReference(spaceID: metadata.spaceID, id: EntityID()))
        let context = ScopedReference<Context>(spaceID: metadata.spaceID, id: EntityID())
        let first = try apportioned(context, "60", target: target, metadata: metadata)
        let second = try apportioned(context, "40", target: target, metadata: metadata)
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try ContextLink.validateFullyApportioned([first, second], available: Money("100", currency: .eur))
        }
    }

    @Test func removedDuplicateContextShareIsIgnored() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let removed = try RecordMetadata.fixture(
            spaceID: metadata.spaceID, createdAt: metadata.createdAt, state: .trashed(removedAt: metadata.createdAt))
        let target = ContextTarget.event(ScopedReference(spaceID: metadata.spaceID, id: EntityID()))
        let context = ScopedReference<Context>(spaceID: metadata.spaceID, id: EntityID())
        let effective = try apportioned(context, "100", target: target, metadata: metadata)
        let trashed = try apportioned(context, "40", target: target, metadata: removed)
        try ContextLink.validateFullyApportioned([effective, trashed], available: Money("100", currency: .eur))
    }

    @Test(arguments: [("0", true), ("100", false)])
    func emptyShareSetMatchesOnlyAZeroTotal(_ available: String, _ valid: Bool) throws {
        let money = try Money(available, currency: .eur)
        if valid {
            try ContextLink.validateFullyApportioned([], available: money)
        } else {
            #expect(throws: DomainValidationError.invalidValue("context shares total")) {
                try ContextLink.validateFullyApportioned([], available: money)
            }
        }
    }

    @Test func linksToAnotherSpaceAreRejectedOnCreation() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let foreign = SpaceID()
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ShoppingList(
                metadata: metadata, name: "List", checkout: .init(spaceID: foreign, id: EntityID()))
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try Job(metadata: metadata, name: "Job", incomeComponents: [.init(spaceID: foreign, id: EntityID())])
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try OwnedItem(
                metadata: metadata,
                definition: .init(name: "Item", purchase: .init(spaceID: foreign, id: EntityID())))
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try WorkEstimate(
                metadata: metadata, job: .init(spaceID: foreign, id: EntityID()),
                period: FinancialDateRange(start: day, end: day))
        }
    }

    @Test func linksInTheSameSpaceAreAcceptedWithoutAnExistenceCheck() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let space = metadata.spaceID
        _ = try ShoppingList(metadata: metadata, name: "List", checkout: .init(spaceID: space, id: EntityID()))
        _ = try Job(metadata: metadata, name: "Job", incomeComponents: [.init(spaceID: space, id: EntityID())])
        _ = try OwnedItem(
            metadata: metadata, definition: .init(name: "Item", purchase: .init(spaceID: space, id: EntityID())))
        _ = try WorkEstimate(
            metadata: metadata, job: .init(spaceID: space, id: EntityID()),
            period: FinancialDateRange(start: day, end: day))
    }
}
