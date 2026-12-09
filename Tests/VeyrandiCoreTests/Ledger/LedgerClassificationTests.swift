import Foundation
import Testing
import VeyrandiCore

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

    @Test("Currency code and unit identity remain unique")
    func currencyCodeIdentity() throws {
        let fixture = try LedgerFixture()
        let duplicateUnit = try AccountUnit(
            metadata: fixture.metadata, account: fixture.unit.account, currency: .eur
        )
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try AccountUnit.validateUnique([fixture.unit, duplicateUnit])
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
        let firstID = EntityID<VeyrandiCore.Category>()
        let secondID = EntityID<VeyrandiCore.Category>()
        let first = try Category(
            id: firstID, metadata: fixture.metadata, name: "A",
            parent: .init(spaceID: fixture.metadata.spaceID, id: secondID), color: .housing)
        let second = try Category(
            id: secondID, metadata: fixture.metadata, name: "B",
            parent: .init(spaceID: fixture.metadata.spaceID, id: firstID), color: .housing)
        #expect(throws: DomainValidationError.invalidValue("category cycle")) {
            try Category.validateHierarchy([first, second])
        }
        #expect(throws: DomainValidationError.missingReference("category parent")) {
            try Category.validateHierarchy([first])
        }
    }

    @Test("An effective category cannot sit under a trashed parent")
    func trashedParentNeedsTrashedChild() throws {
        let fixture = try LedgerFixture()
        let space = fixture.metadata.spaceID
        let trashed = try RecordMetadata.fixture(
            spaceID: space, createdAt: fixture.metadata.createdAt,
            state: .trashed(removedAt: Date(timeIntervalSince1970: 100)))
        let archived = try RecordMetadata(spaceID: space, createdAt: fixture.metadata.createdAt, state: .archived)
        let parentID = EntityID<VeyrandiCore.Category>()
        let removedParent = try Category(id: parentID, metadata: trashed, name: "Parent", color: .housing)
        let archivedParent = try Category(id: parentID, metadata: archived, name: "Parent", color: .housing)
        let parentReference = ScopedReference<VeyrandiCore.Category>(spaceID: space, id: parentID)
        let activeChild = try Category(
            metadata: fixture.metadata, name: "Child", parent: parentReference,
            color: .housing)
        let removedChild = try Category(metadata: trashed, name: "Child", parent: parentReference, color: .housing)
        #expect(throws: DomainValidationError.invalidState("removed category parent")) {
            try Category.validateHierarchy([removedParent, activeChild])
        }
        try Category.validateHierarchy([removedParent, removedChild])
        try Category.validateHierarchy([archivedParent, activeChild])
    }

    @Test("The report exclusion flag survives a replace command")
    func exclusionSurvivesReplacement() throws {
        let fixture = try LedgerExecutionFixture()
        let original = try fixture.ledger.expense("20", date: fixture.day)
        let excluded = try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates,
            content: .init(
                components: original.components, movements: original.movements,
                annotations: .init(excludedFromReports: true)))
        #expect(excluded.content.annotations.excludedFromReports)
        let add = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "add"), operations: [.event(excluded)], authorDeviceID: UUID())
        let added = try fixture.book.applying(add, at: fixture.instant).book
        let target = LedgerEntityReference.event(.init(spaceID: added.spaceID, id: excluded.id))
        let replace = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "replace", expectedRevisions: [.init(target: target, revision: .initial)]),
            operations: [.event(excluded)], authorDeviceID: UUID())
        let replaced = try added.applying(replace, at: fixture.instant).book
        let stored = try #require(replaced.events.first { $0.id == excluded.id })
        #expect(stored.content.annotations.excludedFromReports)
    }

    @Test("Equal rank contradictory classification rules require review")
    func ruleConflict() throws {
        let fixture = try LedgerFixture()
        let first = try ClassificationRule(
            metadata: fixture.metadata, rank: 1, conditions: [.currency(.eur)],
            action: .init(category: .init(spaceID: fixture.metadata.spaceID, id: .init()))
        )
        let second = try ClassificationRule(
            metadata: fixture.metadata, rank: 1, conditions: [.currency(.eur)],
            action: .init(category: .init(spaceID: fixture.metadata.spaceID, id: .init()))
        )
        #expect(throws: DomainValidationError.conflict) { try ClassificationRule.resolveMatched([first, second]) }
        let later = try ClassificationRule(
            metadata: fixture.metadata, rank: 2, conditions: [.currency(.eur)], action: second.action
        )
        #expect(try ClassificationRule.resolveMatched([later, first]) == first.action)
    }

    @Test("Bank evidence retains known bank dates without inventing financial date")
    func evidenceDates() throws {
        let fixture = try LedgerFixture()
        let bankDate = try FinancialDate(year: 2026, month: 10, day: 3)
        let observation = try EvidenceObservation(
            status: .pending, amount: try Money("10", currency: .eur),
            dates: .init(bank: .init(booking: bankDate)), observedAt: Date(timeIntervalSince1970: 100),
            provenance: "Synthetic bank observation"
        )
        let evidence = try SourceEvidence(metadata: fixture.metadata, kind: .bank, observation: observation)
        #expect(evidence.observation.dates?.financialDate == nil)
        #expect(evidence.observation.dates?.bank.booking == bankDate)
        #expect(evidence.observation.status == .pending)
    }

    fileprivate struct ApplicabilityCase: Sendable, CustomTestStringConvertible {
        let purpose: ComponentPurpose
        let signed: String
        let applicability: CategoryApplicability
        let accepted: Bool
        var testDescription: String { "\(purpose) \(signed) \(applicability) -> \(accepted)" }
    }

    fileprivate static let applicabilityCases: [ApplicabilityCase] = [
        .init(purpose: .expense, signed: "-10", applicability: .expense, accepted: true),
        .init(purpose: .expense, signed: "-10", applicability: .both, accepted: true),
        .init(purpose: .expense, signed: "-10", applicability: .income, accepted: false),
        .init(purpose: .income, signed: "10", applicability: .income, accepted: true),
        .init(purpose: .income, signed: "10", applicability: .both, accepted: true),
        .init(purpose: .income, signed: "10", applicability: .expense, accepted: false),
        .init(purpose: .fee, signed: "-10", applicability: .expense, accepted: true),
        .init(purpose: .fee, signed: "-10", applicability: .income, accepted: false),
        .init(purpose: .refund, signed: "10", applicability: .expense, accepted: true),
        .init(purpose: .refund, signed: "10", applicability: .income, accepted: false),
        .init(purpose: .interest, signed: "10", applicability: .income, accepted: true),
        .init(purpose: .interest, signed: "10", applicability: .expense, accepted: false),
        .init(purpose: .interest, signed: "-10", applicability: .expense, accepted: true),
        .init(purpose: .interest, signed: "-10", applicability: .income, accepted: false),
        .init(purpose: .transferPrincipal, signed: "-10", applicability: .expense, accepted: false),
        .init(purpose: .transferPrincipal, signed: "-10", applicability: .income, accepted: false),
        .init(purpose: .transferPrincipal, signed: "-10", applicability: .both, accepted: false),
    ]

    @Test(
        "A category applies only to the purposes and directions its applicability names", arguments: applicabilityCases)
    fileprivate func categoryApplicabilityIsEnforced(_ scenario: ApplicabilityCase) throws {
        let fixture = try LedgerFixture()
        let category = try Category(
            metadata: fixture.metadata, name: "Synthetic", applicability: scenario.applicability, color: .housing)
        let signed = try Money(scenario.signed, currency: .eur)
        let magnitude = signed.isNegative ? signed.negated() : signed
        let component = try EventComponent(metadata: fixture.metadata, purpose: scenario.purpose, amount: magnitude)
        let reference = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: reference, unit: fixture.unit, amount: signed)
        let split = try ClassificationSplit(
            metadata: fixture.metadata, component: reference, amount: magnitude,
            category: .init(spaceID: fixture.metadata.spaceID, id: category.id))
        let annotations = LedgerEventAnnotations(
            transferTopology: scenario.purpose == .transferPrincipal
                ? .bilateralSide(correlation: .init(), direction: .outgoing) : .local)
        let event = try LedgerEvent(
            metadata: fixture.metadata,
            dates: .init(
                financialDate: FinancialDate(year: 2026, month: 10, day: 3),
                recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [component], movements: [movement], classifications: [split], annotations: annotations))
        let build = {
            try LedgerBook(
                spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
                events: [event], catalog: .init(categories: [category]))
        }
        if scenario.accepted {
            _ = try build()
        } else {
            #expect(throws: DomainValidationError.invalidValue("category applicability")) { try build() }
        }
    }

    @Test("An uncategorized split on a transfer principal is accepted")
    func uncategorizedTransferSplit() throws {
        let fixture = try LedgerFixture()
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .transferPrincipal, amount: Money("10", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: reference, unit: fixture.unit, amount: Money("-10", currency: .eur))
        let split = try ClassificationSplit(
            metadata: fixture.metadata, component: reference, amount: Money("10", currency: .eur))
        let event = try LedgerEvent(
            metadata: fixture.metadata,
            dates: .init(
                financialDate: FinancialDate(year: 2026, month: 10, day: 3),
                recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [component], movements: [movement], classifications: [split],
                annotations: .init(transferTopology: .bilateralSide(correlation: .init(), direction: .outgoing))))
        _ = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit], events: [event])
    }
}
