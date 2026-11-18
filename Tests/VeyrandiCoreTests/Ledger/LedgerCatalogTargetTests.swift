import Foundation
import Testing
import VeyrandiCore

/// The book refuses a rule or a template that names a record the catalog does not hold.
struct LedgerCatalogTargetTests {
    private let fixture: LedgerFixture
    private let book: LedgerBook
    private let missing: ScopedReference<VeyrandiCore.Category>

    init() throws {
        fixture = try LedgerFixture()
        book = try LedgerBook(spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit])
        missing = .init(spaceID: fixture.metadata.spaceID, id: .init())
    }

    private func apply(_ operation: LedgerCommandOperation) throws -> LedgerBook {
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "catalog"), operations: [operation], authorDeviceID: UUID())
        return try book.applying(command, at: Date(timeIntervalSince1970: 100)).book
    }

    @Test func aRuleWithAMissingActionTargetIsRefused() throws {
        let space = fixture.metadata.spaceID
        let actions = [
            (RuleAction(category: missing), "rule category"),
            (RuleAction(tags: [.init(spaceID: space, id: .init())]), "rule tag"),
            (RuleAction(accountUnit: .init(spaceID: space, id: .init())), "rule account unit"),
        ]
        for (action, name) in actions {
            let rule = try ClassificationRule(metadata: fixture.metadata, rank: 0, conditions: [], action: action)
            #expect(throws: DomainValidationError.missingReference(name)) { try apply(.rule(rule)) }
        }
    }

    @Test func aTemplateWithAMissingCategoryIsRefused() throws {
        let template = try EntryTemplate(
            metadata: fixture.metadata, name: "Synthetic", currency: .eur,
            candidate: .init(purpose: .expense, category: missing))
        #expect(throws: DomainValidationError.missingReference("template category")) {
            try apply(.template(template))
        }
    }
}
