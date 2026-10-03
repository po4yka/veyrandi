import CostOfLifeCore
import Foundation
import Testing

struct LifeBoundaryTests {
    @Test func snapshotRetainsRevisionsValuesAndMissingCoverage() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let pointer = EntityPointer(ScopedReference<AccountUnit>(spaceID: metadata.spaceID, id: EntityID()))
        let input = CalculationInputRevision(
            reference: pointer, revision: Revision(2),
            values: [.money(name: "balance", value: try Money("100", currency: .eur))])
        let query = try CalculationQuery(
            kind: .balance, dates: CalculationDateScope(cutoff: FinancialDate(year: 2026, month: 10, day: 3)),
            reportingCurrency: .eur, selection: [pointer])
        let definition = try CalculationDefinition(
            formula: "sum-eligible", formulaVersion: Revision(1), query: query,
            calculatedAt: Date(timeIntervalSince1970: 10))
        let snapshot = try CalculationSnapshot(
            metadata: metadata, definition: definition, inputs: [input],
            result: CalculationResult(
                value: .money(Money("100", currency: .eur)), coverage: .partial(missing: ["USD rate"])))
        #expect(snapshot.inputs.first?.revision == Revision(2))
        #expect(snapshot.inputs.first?.values == input.values)
        #expect(snapshot.result.coverage == .partial(missing: ["USD rate"]))
        #expect(throws: DomainValidationError.self) {
            try CalculationResult(value: .unavailable(reason: "no quote"), coverage: .complete)
        }
        let foreign = CalculationInputRevision(
            reference: EntityPointer(ScopedReference<AccountUnit>(spaceID: SpaceID(), id: EntityID())),
            revision: Revision(1), values: [])
        #expect(throws: DomainValidationError.self) {
            try CalculationSnapshot(
                metadata: metadata, definition: definition, inputs: [foreign], result: snapshot.result)
        }
    }

    @Test func contextSharesCannotDuplicateApportionedTotals() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let event = ScopedReference<LedgerEvent>(spaceID: metadata.spaceID, id: EntityID())
        let first = try ContextLink(
            metadata: metadata, context: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            target: .event(event), attribution: .apportioned(Money("60", currency: .eur)))
        let second = try ContextLink(
            metadata: metadata, context: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            target: .event(event), attribution: .apportioned(Money("40", currency: .eur)))
        try ContextLink.validateApportionedTotal([first, second], available: Money("100", currency: .eur))
        #expect(throws: DomainValidationError.self) {
            try ContextLink.validateApportionedTotal([first, first], available: Money("100", currency: .eur))
        }
        #expect(throws: DomainValidationError.self) {
            try ContextLink.validateApportionedTotal([first], available: Money("100", currency: .eur))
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
        let metadata = try RecordMetadata(spaceID: SpaceID())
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
