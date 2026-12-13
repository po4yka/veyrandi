import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeLedgerAuthorityTests {
    @Test func wrongStorePrincipalAndAccessCannotDispatchOrReplay() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let left = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("left.sqlite"),
            spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let right = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("right.sqlite"),
            spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let source = try await left.read(spaceID: fixture.space)
        let other = try await right.read(spaceID: fixture.space)
        let command = try fixture.setup()
        let principal = try CalculationReadBasis(
            spaceID: fixture.space, principal: .init(),
            storeID: source.basis.storeID, storeGeneration: .initial, accessRevision: source.basis.accessRevision)
        let access = try CalculationReadBasis(
            spaceID: fixture.space, principal: source.basis.principal,
            storeID: source.basis.storeID, storeGeneration: .initial,
            accessRevision: .init(spaceID: fixture.space, generation: .init(1)))
        for basis in [other.basis, principal, access] {
            await #expect(throws: DomainValidationError.conflict) {
                try await left.commit(command, expectedBasis: basis, at: fixture.instant)
            }
            #expect(try await left.read(spaceID: fixture.space) == source)
        }
        let accepted = try await left.commit(command, expectedBasis: source.basis, at: fixture.instant)
        for basis in [other.basis, principal, access] {
            await #expect(throws: DomainValidationError.conflict) {
                try await left.commit(command, expectedBasis: basis, at: fixture.instant)
            }
            #expect(try await left.read(spaceID: fixture.space) == accepted.read)
        }
        let replay = try await left.commit(command, expectedBasis: source.basis, at: fixture.instant)
        #expect(replay.application.replayed)
        #expect(replay.read == accepted.read)
        #expect(try await right.read(spaceID: fixture.space) == other)
    }
}
