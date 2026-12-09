import Foundation
import Testing
import VeyrandiCore

struct LifeBoundaryTests {
    @Test func billSettlementAmountNeedsEntryPrecision() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let share = ScopedReference<BillShare>(spaceID: metadata.spaceID, id: EntityID())
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        #expect(throws: DomainValidationError.precisionLoss) {
            try BillSettlement(
                metadata: metadata, share: share, date: day, amount: Money("3.333", currency: .eur), kind: .disputed)
        }
        _ = try BillSettlement(
            metadata: metadata, share: share, date: day, amount: Money("3.33", currency: .eur), kind: .disputed)
    }

    @Test func snapshotRetainsRevisionsValuesAndMissingCoverage() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let pointer = EntityPointer(ScopedReference<AccountUnit>(spaceID: metadata.spaceID, id: EntityID()))
        let input = CalculationInputRevision(
            reference: pointer, revision: Revision(2),
            values: [
                .money(name: "balance", value: try Money("100", currency: .eur)),
                .missing(name: "USD", reason: "USD rate"),
            ])
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let query = try CalculationQuery(
            kind: .balance, dates: .init(cutoff: day),
            reportingCurrency: .eur, selection: [pointer])
        let read = try CalculationReadBasis(
            spaceID: metadata.spaceID, principal: .init(), storeID: UUID(),
            storeGeneration: .initial, accessRevision: AccessRevision(spaceID: metadata.spaceID, generation: .initial))
        let resolved = try ResolvedCalculationInput(
            record: input,
            metadata: RecordMetadata(
                spaceID: metadata.spaceID, revision: input.revision, createdAt: Date(timeIntervalSince1970: 0)),
            readBasis: read,
            details: CalculationInputDetails(
                dates: DateRoles(financialDate: day, recordedAt: Date(timeIntervalSince1970: 0)),
                disclosure: CalculationDisclosure(domains: [.accounts])))
        let basis = try CalculationBasis(query: query, readBasis: read, inputs: [resolved])
        let sum = try CalculationStepID("sum")
        let instruction = try CalculationInstruction(
            id: sum,
            operation: .sum(
                [
                    .input(CalculationFieldKey(reference: pointer, name: "balance")),
                    .input(CalculationFieldKey(reference: pointer, name: "USD")),
                ], unit: .money(.eur), policy: .partial))
        let program = try CalculationProgram(
            formula: "sum-eligible", version: Revision(1),
            instructions: [instruction], output: .step(sum))
        let snapshot = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: read,
            calculatedAt: Date(timeIntervalSince1970: 10)
        ).makeSnapshot(metadata: metadata, currentReadBasis: read)
        #expect(snapshot.inputs.first?.revision == Revision(2))
        #expect(snapshot.inputs.first?.values == input.values)
        guard case .partial(let gaps) = snapshot.result.coverage else {
            Issue.record("Expected retained partial coverage")
            return
        }
        #expect(gaps.count == 1)
        #expect(gaps[0].contains("USD rate"))
        #expect(throws: DomainValidationError.self) {
            try CalculationResult(value: .unavailable(reason: "no quote"), coverage: .complete)
        }
        let foreign = CalculationInputRevision(
            reference: EntityPointer(ScopedReference<AccountUnit>(spaceID: SpaceID(), id: EntityID())),
            revision: Revision(1), values: [])
        #expect(throws: DomainValidationError.self) {
            try ResolvedCalculationInput(
                record: foreign, metadata: metadata, readBasis: read,
                details: CalculationInputDetails(disclosure: CalculationDisclosure(domains: [.accounts])))
        }
    }

    @Test func contextSharesCannotDuplicateApportionedTotals() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let event = ScopedReference<LedgerEvent>(spaceID: metadata.spaceID, id: EntityID())
        let first = try ContextLink(
            metadata: metadata, context: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            target: .event(event), attribution: .apportioned(Money("60", currency: .eur)))
        let second = try ContextLink(
            metadata: metadata, context: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            target: .event(event), attribution: .apportioned(Money("40", currency: .eur)))
        try ContextLink.validateFullyApportioned([first, second], available: Money("100", currency: .eur))
        #expect(throws: DomainValidationError.self) {
            try ContextLink.validateFullyApportioned([first, first], available: Money("100", currency: .eur))
        }
        #expect(throws: DomainValidationError.self) {
            try ContextLink.validateFullyApportioned([first], available: Money("100", currency: .eur))
        }
    }

    @Test func shoppingQuantitiesDiscountsAndLocationAreChecked() throws {
        #expect(throws: DomainValidationError.self) {
            try ShoppingPricing(quantity: ExactDecimal("-1"), unitName: "kg")
        }
        #expect(throws: DomainValidationError.self) {
            try ShoppingPricing(
                quantity: .one, unitName: "item", unitPrice: Money("10", currency: .eur),
                discount: Money("11", currency: .eur))
        }
        #expect(throws: DomainValidationError.self) { try GeoLocation(latitude: 91, longitude: 0) }
        let pricing = try ShoppingPricing(quantity: ExactDecimal("1.5"), unitName: "kg")
        #expect(pricing.unitPrice == nil)
        #expect(pricing.quantity == (try ExactDecimal("1.5")))
    }

    @Test func habitSavingsAndWarrantyDoNotCreateActualMoney() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let avoided = try HabitOccurrence(
            metadata: metadata, rule: ScopedReference(spaceID: metadata.spaceID, id: EntityID()), slot: date,
            outcome: .avoided(estimatedCost: Money("5", currency: .eur)))
        #expect(avoided.outcome == .avoided(estimatedCost: try Money("5", currency: .eur)))
        let item = try OwnedItem(metadata: metadata, definition: OwnedItemDefinition(name: "Phone", acquired: date))
        #expect(item.definition.purchase == nil)
        #expect(throws: DomainValidationError.self) {
            try WarrantyCoverage(starts: date, expires: date.adding(days: -1), conditions: "User terms")
        }
    }
}
