import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeRecordMetadataRepositoryTests {
    @Test func realStoreAtomicallyRetainsPayeeAndContextWithoutChangingCash() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let url = folder.appendingPathComponent("metadata.store")
        let repository = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let setup = try await repository.commit(fixture.setup(), expectedGeneration: .initial, at: fixture.instant)
        let entry = try await repository.commit(
            fixture.command("transfer", [.event(fixture.transfer())]), expectedGeneration: setup.read.ledger.generation,
            at: fixture.instant)
        let event = try #require(entry.read.ledger.events.first)
        let component = try #require(event.components.first)
        var input = NativeRecordMetadataInput(
            original: event, component: .init(spaceID: fixture.space, id: component.id))
        input.payee = .new("Reviewed payee", .recipient)
        input.note = "Reviewed context"
        input.excludedFromReports = true
        let instant = fixture.instant.addingTimeInterval(1)
        let command = try NativeRecordMetadataPreparation.prepare(
            input, book: entry.read.ledger, deviceID: fixture.device, at: instant)
        let denied = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, storageAllowsSave: false)
        await #expect(throws: (any Error).self) {
            try await denied.commit(command, expectedGeneration: entry.read.ledger.generation, at: instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == entry.read)
        let accepted = try await repository.commit(
            command, expectedGeneration: entry.read.ledger.generation, at: instant)
        let reopened = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let actual = try await reopened.read(spaceID: fixture.space)
        #expect(actual == accepted.read)
        #expect(actual.ledger.catalog.counterparties.first?.name == "Reviewed payee")
        #expect(actual.ledger.events.first?.content.note == "Reviewed context")
        #expect(actual.ledger.events.first?.content.annotations.excludedFromReports == true)
        #expect(try actual.ledger.balances(asOf: fixture.day) == entry.read.ledger.balances(asOf: fixture.day))
        let replay = try await reopened.commit(command, expectedGeneration: entry.read.ledger.generation, at: instant)
        #expect(replay.read == actual)
    }
}
