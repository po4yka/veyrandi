import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger scoped model boundaries")
struct LedgerScopedModelTests {
    @Test("An entry template keeps every reference inside its space and needs a name")
    func entryTemplateScope() throws {
        let fixture = try LedgerFixture()
        let space = fixture.metadata.spaceID
        let foreign = SpaceID()
        func template(
            name: String = "Synthetic template", unit: ScopedReference<AccountUnit>? = nil,
            category: ScopedReference<VeyrandiCore.Category>? = nil, associations: DraftAssociations = .init()
        ) throws -> EntryTemplate {
            try EntryTemplate(
                metadata: fixture.metadata, name: name, currency: .eur,
                candidate: .init(accountUnit: unit, category: category),
                details: .init(associations: associations))
        }
        _ = try template(
            unit: .init(spaceID: space, id: .init()), category: .init(spaceID: space, id: .init()),
            associations: .init(counterparty: .init(spaceID: space, id: .init())))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try template(unit: .init(spaceID: foreign, id: .init()))
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try template(category: .init(spaceID: foreign, id: .init()))
        }
        let foreignAssociations = [
            DraftAssociations(counterparty: .init(spaceID: foreign, id: .init())),
            DraftAssociations(tags: [.init(spaceID: foreign, id: .init())]),
            DraftAssociations(attachments: [.init(spaceID: foreign, id: .init())]),
            DraftAssociations(contexts: [.init(spaceID: foreign, id: .init())]),
            DraftAssociations(place: .init(spaceID: foreign, id: .init())),
        ]
        for associations in foreignAssociations {
            #expect(throws: DomainValidationError.scopeMismatch) { try template(associations: associations) }
        }
        for blank in ["", "   ", "\n"] {
            #expect(throws: DomainValidationError.invalidValue("template name")) { try template(name: blank) }
        }
    }

    @Test("Tag and attachment links reject a target from another space")
    func linksStayInOneSpace() throws {
        let space = SpaceID()
        let foreign = SpaceID()
        let tag = ScopedReference<VeyrandiCore.Tag>(spaceID: space, id: .init())
        let attachment = ScopedReference<VeyrandiCore.Attachment>(spaceID: space, id: .init())
        let foreignTargets: [ClassificationTarget] = [
            .event(.init(spaceID: foreign, id: .init())),
            .component(.init(spaceID: foreign, id: .init())),
            .split(.init(spaceID: foreign, id: .init())),
        ]
        for target in foreignTargets {
            #expect(throws: DomainValidationError.scopeMismatch) { try TagLink(target: target, tag: tag) }
            #expect(throws: DomainValidationError.scopeMismatch) {
                try AttachmentLink(attachment: attachment, target: target)
            }
        }
        _ = try TagLink(target: .event(.init(spaceID: space, id: .init())), tag: tag)
        _ = try AttachmentLink(attachment: attachment, target: .event(.init(spaceID: space, id: .init())))
    }

    @Test("A counterparty alias needs a non-blank name")
    func aliasNeedsAName() throws {
        let counterparty = ScopedReference<Counterparty>(spaceID: SpaceID(), id: .init())
        for blank in ["", "  ", "\t\n"] {
            #expect(throws: DomainValidationError.invalidValue("counterparty alias")) {
                try CounterpartyAlias(
                    counterparty: counterparty, name: blank, reviewedAt: Date(timeIntervalSince1970: 0))
            }
        }
        _ = try CounterpartyAlias(
            counterparty: counterparty, name: "Synthetic shop", reviewedAt: Date(timeIntervalSince1970: 0))
    }

    @Test("Classification splits must add up to their component in one space")
    func splitTotalValidation() throws {
        let fixture = try LedgerFixture()
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .expense, amount: Money("100", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        typealias Target = ScopedReference<EventComponent>
        func split(_ amount: String, metadata: RecordMetadata, of target: Target) throws -> ClassificationSplit {
            try ClassificationSplit(metadata: metadata, component: target, amount: Money(amount, currency: .eur))
        }
        let whole = [
            try split("60", metadata: fixture.metadata, of: reference),
            try split("40", metadata: fixture.metadata, of: reference),
        ]
        try ClassificationSplit.validateTotal(whole, component: component)
        let short = [try split("60", metadata: fixture.metadata, of: reference)]
        #expect(throws: DomainValidationError.invalidValue("classification total")) {
            try ClassificationSplit.validateTotal(short, component: component)
        }
        let otherComponent = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: .init())
        let foreignComponent = [
            try split("60", metadata: fixture.metadata, of: reference),
            try split("40", metadata: fixture.metadata, of: otherComponent),
        ]
        #expect(throws: DomainValidationError.missingReference("classification component")) {
            try ClassificationSplit.validateTotal(foreignComponent, component: component)
        }
        let foreignMetadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let foreignSpace = [
            try split("60", metadata: fixture.metadata, of: reference),
            try split(
                "40", metadata: foreignMetadata, of: .init(spaceID: foreignMetadata.spaceID, id: component.id)),
        ]
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ClassificationSplit.validateTotal(foreignSpace, component: component)
        }
    }
}
