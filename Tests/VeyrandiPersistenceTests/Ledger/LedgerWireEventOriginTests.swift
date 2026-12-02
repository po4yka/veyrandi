import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiPersistence

@Suite("Origin of a ledger event in the archive")
struct LedgerWireEventOriginTests {
    @Test("An event returns from the archive with its origin, and an event of the person with none")
    func originReturnsFromTheArchive() throws {
        let fixture = try NativeLedgerFixture()
        let units = [
            fixture.sourceUnit.id.rawValue: fixture.sourceUnit,
            fixture.destinationUnit.id.rawValue: fixture.destinationUnit,
        ]
        let entered = try fixture.transfer()
        let added = try LedgerEvent(
            id: entered.id, metadata: entered.metadata, dates: entered.dates, content: entered.content,
            origin: LedgerEventOrigin(agent: "Laptop agent"))
        #expect(added != entered)
        #expect(try WireArchiveJSON.roundTrip(LedgerWireEvent(added)).value(units: units) == added)
        #expect(try WireArchiveJSON.roundTrip(LedgerWireEvent(entered)).value(units: units) == entered)
        let damaged = try WireArchiveJSON.replacing(["origin", "agent"], with: " ", in: LedgerWireEvent(added))
        #expect(throws: DomainValidationError.self) { try damaged.value(units: units) }
    }

    @Test("An imported origin returns with its source, quote, and inferred fields, and a broken one is refused")
    func importedOriginReturnsFromTheArchive() throws {
        let fixture = try NativeLedgerFixture()
        let units = [
            fixture.sourceUnit.id.rawValue: fixture.sourceUnit,
            fixture.destinationUnit.id.rawValue: fixture.destinationUnit,
        ]
        let entered = try fixture.transfer()
        let origin = try LedgerEventOrigin(
            agent: "Laptop agent",
            imported: LedgerEventImport(
                id: UUID(), sourceKind: .receipt, sourceLabel: "Receipts 2023", quote: "TOTAL 100.00",
                inferred: [.category, .counterparty]))
        let added = try LedgerEvent(
            id: entered.id, metadata: entered.metadata, dates: entered.dates, content: entered.content, origin: origin)
        let wire = LedgerWireEvent(added)
        #expect(try WireArchiveJSON.roundTrip(wire).value(units: units) == added)
        let damage: [([String], Any)] = [
            (["origin", "imported", "kind"], "fax"), (["origin", "imported", "inferred"], ["category", "category"]),
            (["origin", "imported", "inferred"], ["amount"]),
        ]
        for (path, value) in damage {
            let broken = try WireArchiveJSON.replacing(path, with: value, in: wire)
            #expect(throws: LedgerPersistenceError.invalidArchive) { try broken.value(units: units) }
        }
    }
}
