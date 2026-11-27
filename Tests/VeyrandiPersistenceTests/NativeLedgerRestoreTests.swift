import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@Suite("Typed native ledger restore")
struct NativeLedgerRestoreTests {
    @Test("New-space reconstruction preserves corrected transfer trash and original provenance without replay")
    func separateSpaceAndTrash() throws {
        let fixture = try NativeLedgerFixture()
        let original = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let baseEvent = try fixture.transfer()
        let event = try LedgerEvent(
            id: baseEvent.id, metadata: baseEvent.metadata, dates: baseEvent.dates,
            content: .init(
                components: baseEvent.components, movements: baseEvent.movements,
                annotations: .init(note: fixture.source.id.rawValue.uuidString)))
        let transfer = try fixture.command("source transfer", [.event(event)])
        let active = try original.applying(transfer, at: fixture.instant).book
        let opening = try AccountOpening(
            id: fixture.sourceOpening.id, metadata: fixture.sourceOpening.metadata, unit: fixture.sourceUnit,
            amount: Money("600", currency: .eur), date: fixture.day)
        let openingTarget = LedgerEntityReference.opening(.init(spaceID: fixture.space, id: opening.id))
        let correction = try fixture.command(
            "correct before backup", [.opening(opening)],
            identity: CommandIdentity(
                payloadDigest: "correct before backup",
                expectedRevisions: [.init(target: openingTarget, revision: .initial)]), detailed: true)
        let corrected = try active.applying(correction, at: fixture.instant).book
        let eventTarget = LedgerEntityReference.event(.init(spaceID: fixture.space, id: event.id))
        let removal = try fixture.command(
            "remove before backup", [.trashEvents([event.id])],
            identity: CommandIdentity(
                payloadDigest: "remove before backup",
                expectedRevisions: [.init(target: eventTarget, revision: .initial)]))
        let source = try corrected.applying(removal, at: fixture.instant.addingTimeInterval(1)).book
        let targetSpace = SpaceID()
        let restored = try LedgerRestore.rebuild(source, destination: targetSpace)
        #expect(restored.book.spaceID == targetSpace)
        #expect(restored.book.journal.isEmpty)
        #expect(restored.book.execution.importedReceipts.map(\.source) == source.journal)
        #expect(restored.book.events.first?.id != event.id)
        #expect(restored.book.trash.count == 1)
        #expect(restored.book.events.first?.metadata.state == source.events.first?.metadata.state)
        #expect(restored.book.openings.map(\.amount) == source.openings.map(\.amount))
        let encoded = try LedgerArchive.encode(restored.book)
        let decoded = try LedgerArchive.decode(encoded, spaceID: targetSpace)
        #expect(decoded == restored.book)
        let group = try #require(decoded.trash.first)
        let current = try #require(decoded.events.first)
        let target = LedgerEntityReference.event(.init(spaceID: targetSpace, id: current.id))
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "restore imported trash",
                expectedRevisions: [.init(target: target, revision: Revision(1))]),
            operations: [.restore(group.group.id)], authorDeviceID: UUID())
        let untrashed = try decoded.applying(command, at: fixture.instant.addingTimeInterval(2)).book
        let sourceUnit = try restored.reference(for: fixture.sourceOpening.accountUnit)
        let destinationUnit = try restored.reference(for: fixture.destinationOpening.accountUnit)
        #expect(
            try untrashed.balance(for: sourceUnit, asOf: fixture.day).basis == .anchored(Money("498", currency: .eur)))
        #expect(
            try untrashed.balance(for: destinationUnit, asOf: fixture.day).basis
                == .anchored(Money("200", currency: .eur)))
        #expect(untrashed.revisions.contains { $0.detailedChange != nil })
        #expect(untrashed.trash.isEmpty)
        #expect(untrashed.execution.importedReceipts == decoded.execution.importedReceipts)
        #expect(untrashed.events.first?.content.note == event.content.note)
        #expect(throws: DomainValidationError.scopeMismatch) { try decoded.applying(transfer, at: fixture.instant) }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try LedgerRestore.rebuild(source, destination: fixture.space)
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try LedgerRestore.rebuild(decoded, destination: fixture.space)
        }
        let repeated = try LedgerRestore.rebuild(decoded, destination: SpaceID())
        #expect(repeated.book.execution.importedReceipts.map(\.source) == source.journal)
        #expect(
            repeated.book.execution.importedReceipts.map { Set($0.sourceUnits.map(\.id)) }
                == source.journal.map { Self.units(in: $0.command) })
        #expect(repeated.book.journal.isEmpty)
    }

    private static func units(in command: LedgerCommand) -> Set<EntityID<AccountUnit>> {
        Set(
            command.operations.flatMap { operation -> [EntityID<AccountUnit>] in
                switch operation {
                case .opening(let value): [value.accountUnit.id]
                case .reconciliation(let value): [value.accountUnit.id]
                case .event(let value): value.movements.map(\.accountUnit.id)
                default: []
                }
            })
    }
}
