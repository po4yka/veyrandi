import Foundation
import Testing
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
