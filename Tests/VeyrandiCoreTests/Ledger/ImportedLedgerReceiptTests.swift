import Foundation
import Testing
import VeyrandiCore

@Suite("Imported ledger receipt boundary")
struct ImportedLedgerReceiptTests {
    @Test("Mapped history supports revisions without becoming an active replay journal")
    func historyAndNewExecution() throws {
        let fixture = try ImportedReceiptFixture()
        let revision = try RevisionRecord(
            target: fixture.destinationTarget, revision: .initial, command: fixture.receipt.destinationResult,
            authorDeviceID: fixture.receipt.source.command.authorDeviceID)
        let book = try LedgerBook(
            spaceID: fixture.destination.book.spaceID, accounts: fixture.destination.book.accounts,
            units: fixture.destination.book.units, openings: fixture.destination.book.openings,
            execution: .init(revisions: [revision], importedReceipts: [fixture.receipt]))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try book.applying(fixture.receipt.source.command, at: fixture.destination.instant)
        }
        #expect(book.journal.isEmpty)
        #expect(book.execution.importedReceipts == [fixture.receipt])
        #expect(
            try book.balance(for: fixture.destination.opening.accountUnit, asOf: fixture.destination.day).basis
                == .anchored(Money("100", currency: .eur)))
        let category = try Category(
            metadata: fixture.destination.ledger.metadata, name: "Restored book category",
            color: .housing)
        let command = try LedgerCommand(
            identity: CommandIdentity(
                operationID: fixture.receipt.source.command.identity.operationID,
                payloadDigest: "new destination command"),
            operations: [.category(category)], authorDeviceID: UUID())
        let result = try book.applying(command, at: fixture.destination.instant)
        #expect(!result.replayed)
        #expect(result.book.journal.count == 1)
        #expect(result.book.execution.importedReceipts == [fixture.receipt])
    }

    @Test("Imported bindings reject incomplete, cross-kind and same-space provenance")
    func malformedBindings() throws {
        let fixture = try ImportedReceiptFixture()
        #expect(throws: DomainValidationError.missingReference("imported command unit")) {
            try ImportedLedgerReceipt(
                source: fixture.receipt.source, sourceUnits: [],
                destinationResult: fixture.receipt.destinationResult, targetBindings: fixture.receipt.targetBindings)
        }
        #expect(throws: DomainValidationError.self) {
            try ImportedLedgerReceipt(
                source: fixture.receipt.source, sourceUnits: fixture.receipt.sourceUnits,
                destinationResult: fixture.receipt.destinationResult, targetBindings: [])
        }
        let wrongKind = LedgerEntityReference.account(
            .init(spaceID: fixture.destination.book.spaceID, id: fixture.destination.book.accounts[0].id))
        #expect(throws: DomainValidationError.self) {
            try ImportedLedgerReceipt(
                source: fixture.receipt.source, sourceUnits: fixture.receipt.sourceUnits,
                destinationResult: fixture.receipt.destinationResult,
                targetBindings: [.init(source: fixture.sourceTarget, destination: wrongKind)])
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ImportedLedgerReceipt(
                source: fixture.receipt.source, sourceUnits: fixture.receipt.sourceUnits,
                destinationResult: .init(spaceID: fixture.source.book.spaceID, id: .init()),
                targetBindings: [.init(source: fixture.sourceTarget, destination: fixture.sourceTarget)])
        }
    }
}

private struct ImportedReceiptFixture {
    let source: LedgerExecutionFixture
    let destination: LedgerExecutionFixture
    let sourceTarget: LedgerEntityReference
    let destinationTarget: LedgerEntityReference
    let receipt: ImportedLedgerReceipt

    init() throws {
        source = try LedgerExecutionFixture()
        destination = try LedgerExecutionFixture()
        sourceTarget = .opening(source.opening.accountUnitOpeningReference)
        destinationTarget = .opening(destination.opening.accountUnitOpeningReference)
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "original opening correction",
                expectedRevisions: [.init(target: sourceTarget, revision: .initial)]),
            operations: [.opening(source.opening)], authorDeviceID: UUID())
        let original = try source.book.applying(command, at: source.instant).book
        receipt = try ImportedLedgerReceipt(
            source: original.journal[0], sourceUnits: original.units,
            destinationResult: .init(spaceID: destination.book.spaceID, id: .init()),
            targetBindings: [.init(source: sourceTarget, destination: destinationTarget)])
    }
}
