import CostOfLifeCore
import Foundation
import Testing

@Suite("Ledger labels and evidence")
struct LedgerClassificationTests {
    @Test("One account contains multiple currency units without duplicate denomination")
    func multipleCurrencyUnits() throws {
        let fixture = try LedgerFixture()
        let dollars = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: fixture.account.id),
            currency: .usd
        )
        try AccountUnit.validateUnique([fixture.unit, dollars])
        let duplicate = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: fixture.account.id),
            currency: .eur
        )
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try AccountUnit.validateUnique([fixture.unit, duplicate])
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try AccountUnit(
                metadata: fixture.metadata, account: .init(spaceID: SpaceID(), id: fixture.account.id),
                currency: .eur)
        }
    }

    @Test("Currency code and unit identity remain unique even with conflicting precision")
    func currencyCodeIdentity() throws {
        let fixture = try LedgerFixture()
        let conflictingPrecision = try AccountUnit(
            metadata: fixture.metadata, account: fixture.unit.account, currency: Currency(code: "EUR", minorUnits: 3)
        )
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try AccountUnit.validateUnique([fixture.unit, conflictingPrecision])
        }
        let reusedID = try AccountUnit(
            id: fixture.unit.id, metadata: fixture.metadata, account: fixture.unit.account, currency: .usd
        )
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try AccountUnit.validateUnique([fixture.unit, reusedID])
        }
    }

    @Test("Category hierarchy rejects a cycle and missing parent")
    func categoryHierarchy() throws {
        let fixture = try LedgerFixture()
        let firstID = EntityID<CostOfLifeCore.Category>()
        let secondID = EntityID<CostOfLifeCore.Category>()
        let first = try Category(
            id: firstID, metadata: fixture.metadata, name: "A",
            parent: .init(spaceID: fixture.metadata.spaceID, id: secondID)
        )
        let second = try Category(
            id: secondID, metadata: fixture.metadata, name: "B",
            parent: .init(spaceID: fixture.metadata.spaceID, id: firstID)
        )
        #expect(throws: DomainValidationError.invalidValue("category cycle")) {
            try Category.validateHierarchy([first, second])
        }
        #expect(throws: DomainValidationError.missingReference("category parent")) {
            try Category.validateHierarchy([first])
        }
    }

    @Test("Equal priority contradictory classification rules require review")
    func ruleConflict() throws {
        let fixture = try LedgerFixture()
        let first = try ClassificationRule(
            metadata: fixture.metadata, priority: 1, conditions: [.currency(.eur)],
            action: .init(category: .init(spaceID: fixture.metadata.spaceID, id: .init()))
        )
        let second = try ClassificationRule(
            metadata: fixture.metadata, priority: 1, conditions: [.currency(.eur)],
            action: .init(category: .init(spaceID: fixture.metadata.spaceID, id: .init()))
        )
        #expect(throws: DomainValidationError.conflict) { try ClassificationRule.resolveMatched([first, second]) }
        let later = try ClassificationRule(
            metadata: fixture.metadata, priority: 2, conditions: [.currency(.eur)], action: second.action
        )
        #expect(try ClassificationRule.resolveMatched([later, first]) == first.action)
    }

    @Test("Bank evidence retains known bank dates without inventing financial date")
    func evidenceDates() throws {
        let fixture = try LedgerFixture()
        let bankDate = try FinancialDate(year: 2026, month: 10, day: 3)
        let observation = EvidenceObservation(
            status: .pending, amount: try Money("10", currency: .eur),
            dates: .init(bank: .init(booking: bankDate)), observedAt: Date(timeIntervalSince1970: 100),
            provenance: "Synthetic bank observation"
        )
        let evidence = SourceEvidence(metadata: fixture.metadata, kind: .bank, observation: observation)
        #expect(evidence.observation.dates?.financialDate == nil)
        #expect(evidence.observation.dates?.bank.booking == bankDate)
        #expect(evidence.observation.status == .pending)
    }
}
