import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Validated ledger archive and recovery continuity")
struct NativeLedgerArchiveTests {
    @Test("Detailed correction, trash prior effects and original receipts round-trip exactly")
    func fullRecoveryState() throws {
        let fixture = try NativeLedgerFixture()
        let empty = try LedgerBook(spaceID: fixture.space)
        let first = try empty.applying(fixture.setup(), at: fixture.instant).book
        let event = try fixture.transfer()
        let transfer = try fixture.command("transfer", [.event(event)])
        let active = try first.applying(transfer, at: fixture.instant).book
        let opening = try AccountOpening(
            id: fixture.sourceOpening.id, metadata: fixture.sourceOpening.metadata,
            unit: fixture.sourceUnit, amount: Money("600", currency: .eur), date: fixture.day)
        let openingReference = LedgerEntityReference.opening(.init(spaceID: fixture.space, id: opening.id))
        let correction = try fixture.command(
            "correct opening", [.opening(opening)],
            identity: CommandIdentity(
                payloadDigest: "correct opening",
                expectedRevisions: [.init(target: openingReference, revision: .initial)]), detailed: true)
        let corrected = try active.applying(correction, at: fixture.instant.addingTimeInterval(1)).book
        let eventReference = LedgerEntityReference.event(.init(spaceID: fixture.space, id: event.id))
        let remove = try fixture.command(
            "remove", [.trashEvents([event.id])],
            identity: CommandIdentity(
                payloadDigest: "remove", expectedRevisions: [.init(target: eventReference, revision: .initial)]))
        let trashed = try corrected.applying(remove, at: fixture.instant.addingTimeInterval(2)).book
        let encoded = try LedgerArchive.encode(trashed)
        let decoded = try LedgerArchive.decode(encoded, spaceID: fixture.space)
        #expect(decoded == trashed)
        #expect(decoded.revisions.contains { $0.detailedChange != nil })
        #expect(decoded.trash.first?.priorEvents == [event])
        let group = try #require(decoded.trash.first)
        let restore = try fixture.command(
            "restore", [.restore(group.group.id)],
            identity: CommandIdentity(
                payloadDigest: "restore", expectedRevisions: [.init(target: eventReference, revision: Revision(1))]))
        let restored = try decoded.applying(restore, at: fixture.instant.addingTimeInterval(3)).book
        #expect(
            try restored.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("498", currency: .eur)))
        #expect(
            try restored.balance(for: fixture.destinationOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("200", currency: .eur)))
        #expect(try restored.applying(transfer, at: fixture.instant.addingTimeInterval(4)).replayed)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(restored), spaceID: fixture.space) == restored)
    }

    @Test("An account out of totals and a chosen account order round-trip, with the order command in history")
    func accountTotalsAndOrder() throws {
        let fixture = try NativeLedgerFixture()
        let first = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let later = fixture.instant.addingTimeInterval(1)
        let out = try NativeAccountManagement.setInTotals(
            false, account: fixture.destination.id, book: first, deviceID: UUID(), operationID: UUID(), at: later)
        let excluded = try first.applying(out, at: later).book
        let order = try NativeAccountManagement.reorder(
            excluded.accounts.map(\.id).reversed(), book: excluded, deviceID: UUID(), operationID: UUID(), at: later)
        let ordered = try excluded.applying(order, at: later).book
        let decoded = try LedgerArchive.decode(LedgerArchive.encode(ordered), spaceID: fixture.space)
        #expect(decoded == ordered)
        #expect(decoded.accounts.first { $0.id == fixture.destination.id }?.inclusion.inTotals == false)
        #expect(decoded.accounts.map(\.id) == excluded.accounts.map(\.id).reversed())
    }

    @Test("Current-format decoding rejects corruption, duplicate units and foreign scope before mutation")
    func rejectsMalformedArchive() throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let bytes = try LedgerArchive.encode(book)
        #expect(throws: LedgerPersistenceError.invalidArchive) {
            try LedgerArchive.decode(Data("broken".utf8), spaceID: fixture.space)
        }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try LedgerArchive.decode(bytes, spaceID: SpaceID()) }
        var json = try #require(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        let units = try #require(json["units"] as? [[String: Any]])
        json["units"] = units + units
        let duplicated = try JSONSerialization.data(withJSONObject: json)
        #expect(throws: LedgerPersistenceError.invalidArchive) {
            try LedgerArchive.decode(duplicated, spaceID: fixture.space)
        }
        #expect(try LedgerArchive.decode(bytes, spaceID: fixture.space) == book)
    }

    @Test("Exact signed and maximum-width decimals remain canonical without floating-point conversion")
    func exactMoneyEncoding() throws {
        let fixture = try NativeLedgerFixture()
        let opening = try AccountOpening(
            metadata: fixture.sourceOpening.metadata, unit: fixture.sourceUnit,
            amount: Money("-123456789012345678901234567890123456.78", currency: .eur), date: fixture.day)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source], units: [fixture.sourceUnit], openings: [opening])
        let bytes = try LedgerArchive.encode(book)
        let text = try #require(String(data: bytes, encoding: .utf8))
        #expect(text.contains("-123456789012345678901234567890123456.78"))
        #expect(try LedgerArchive.decode(bytes, spaceID: fixture.space) == book)
    }
}

struct NativeStatementComparisonTests {
    @Test func matchingAndAdjustedStatementsSurviveReopeningReplayAndRestore() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        func repository() throws -> SwiftDataLedgerRepository {
            try .init(
                storeURL: folder.appendingPathComponent("ledger"), spaceID: fixture.space, localOwner: fixture.owner,
                clock: Date.init)
        }
        let first = try repository()
        let prepared = try await first.commit(
            fixture.setup(), expectedBasis: first.read(spaceID: fixture.space).basis, at: fixture.instant
        ).read
        let unit = fixture.sourceOpening.accountUnit
        func review(_ statement: Money, book: LedgerBook) throws -> LedgerCommand {
            try NativeAccountManagement.reconcile(
                unit, asOf: fixture.day, statement: statement, book: book, deviceID: fixture.device,
                operationID: UUID(), at: fixture.instant
            ).command
        }
        let equal = try review(fixture.sourceOpening.amount, book: prepared.ledger)
        let adjusted = try Money("234.56", currency: .eur)
        let stale = try review(adjusted, book: prepared.ledger)
        let matched = try await first.commit(equal, expectedBasis: prepared.basis, at: fixture.instant).read
        #expect(try matched.ledger.reconciliations.first?.difference.isZero == true)
        #expect(matched.ledger.events.isEmpty)
        #expect(throws: DomainValidationError.conflict) {
            try matched.ledger.applying(stale, at: fixture.instant)
        }
        let change = try review(adjusted, book: matched.ledger)
        let accepted = try await first.commit(change, expectedBasis: matched.basis, at: fixture.instant).read
        let reopened = try repository()
        let replay = try await reopened.commit(change, expectedBasis: matched.basis, at: fixture.instant)
        #expect(replay.application.replayed)
        #expect(replay.read == accepted)
        #expect(accepted.ledger.reconciliations.count == 2)
        let checked = try #require(accepted.ledger.reconciliations.last)
        #expect(checked.basis.ledgerGeneration == matched.basis.storeGeneration)
        #expect(checked.adjustment?.id == accepted.ledger.events.first?.id)
        #expect(checked.statement == adjusted && checked.ledger == fixture.sourceOpening.amount)
        #expect(throws: DomainValidationError.missingReference("reconciliation adjustment")) {
            try LedgerBook(
                spaceID: fixture.space, accounts: accepted.ledger.accounts, units: accepted.ledger.units,
                openings: accepted.ledger.openings, reconciliations: [checked])
        }
        try await reopened.requireRebuildable(spaceID: fixture.space)
        let restored = try LedgerRestore.rebuild(
            LedgerArchive.decode(LedgerArchive.encode(accepted.ledger), spaceID: fixture.space), destination: .init())
        let restoredRecord = try #require(restored.book.reconciliations.last)
        #expect(restoredRecord.accountUnit == (try restored.reference(for: unit)))
        #expect(restoredRecord.ledger == checked.ledger && restoredRecord.statement == checked.statement)
        #expect(restoredRecord.basis.ledgerGeneration == checked.basis.ledgerGeneration)
        #expect(restoredRecord.cutoff == checked.cutoff)
        #expect(restoredRecord.adjustment?.id == restored.book.events.first?.id)
    }
}
