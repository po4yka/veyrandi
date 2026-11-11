import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Native local spaces: a second space and rename")
struct NativeLocalRegistrySpacesTests {
    @Test("A new space next to an existing space adds a fresh book, selects it and keeps the first book")
    func secondSpaceKeepsTheFirst() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let before = try await registry.read()
        let review = try await registry.prepareCreation(name: "Synthetic household")
        let accepted = try await registry.create(review, at: Date())
        #expect(accepted.registry.books == before.books + [review.book])
        #expect(accepted.registry.selectedSpaceID == review.book.spaceID)
        #expect(try await fixture.registry().read() == accepted.registry)
        #expect(try await fixture.registry().create(review, at: Date()) == accepted)
    }

    @Test("Rename changes only the name of the book, keeps its identity and survives a reopen")
    func renameKeepsIdentity() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let created = try await registry.create(try await registry.prepareCreation(name: "Synthetic home"), at: Date())
        let book = try #require(created.registry.books.last)
        let renamed = try await registry.rename(spaceID: book.spaceID, to: "  Synthetic flat  ", from: created.registry)
        let after = try #require(renamed.books.first { $0.spaceID == book.spaceID })
        #expect(after.name == "Synthetic flat")
        #expect(after.storeID == book.storeID)
        #expect(after.location == book.location)
        #expect(renamed.selectedSpaceID == created.registry.selectedSpaceID)
        #expect(renamed.basis.revision > created.registry.basis.revision)
        #expect(try await fixture.registry().read() == renamed)
    }

    @Test("Rename refuses an empty name, a stale registry, an unknown space and the Personal space")
    func renameRefusals() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let registry = try fixture.registry()
        let first = try await registry.read()
        let personal = try #require(first.books.first)
        let created = try await registry.create(try await registry.prepareCreation(name: "Synthetic home"), at: Date())
        let book = try #require(created.registry.books.last)
        await #expect(throws: DomainValidationError.self) {
            try await registry.rename(spaceID: book.spaceID, to: "   ", from: created.registry)
        }
        await #expect(throws: DomainValidationError.conflict) {
            try await registry.rename(spaceID: book.spaceID, to: "Synthetic stale", from: first)
        }
        await #expect(throws: DomainValidationError.scopeMismatch) {
            try await registry.rename(spaceID: SpaceID(), to: "Synthetic unknown", from: created.registry)
        }
        await #expect(throws: DomainValidationError.scopeMismatch) {
            try await registry.rename(spaceID: personal.spaceID, to: "Synthetic personal", from: created.registry)
        }
        #expect(try await fixture.registry().read() == created.registry)
    }
}
